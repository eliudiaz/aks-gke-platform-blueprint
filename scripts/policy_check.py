#!/usr/bin/env python3
"""Lightweight policy checks for the platform blueprint.

These rules encode the operational bar: private clusters, workload identity,
resource requests, non-root pods, and DNS egress that actually matches
kube-system labels.
"""

from __future__ import annotations

import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
FAILURES: list[str] = []


def read(path: pathlib.Path) -> str:
    return path.read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        FAILURES.append(message)


def check_aks() -> None:
    main = read(ROOT / "terraform/modules/aks/main.tf")
    require("private_cluster_enabled" in main and "true" in main, "AKS must enable private_cluster_enabled")
    require("workload_identity_enabled" in main, "AKS must enable workload identity")
    require("oidc_issuer_enabled" in main, "AKS must enable the OIDC issuer")
    require("auto_scaling_enabled" in main, "AKS node pool must enable autoscaling")
    require("node_public_ip_enabled" not in main or "node_public_ip_enabled        = false" in main,
            "AKS nodes must not request public IPs")


def check_gke() -> None:
    main = read(ROOT / "terraform/modules/gke/main.tf")
    require("enable_private_nodes    = true" in main, "GKE must enable private nodes")
    require("enable_private_endpoint = true" in main, "GKE must enable the private endpoint")
    require("workload_identity_config" in main, "GKE must enable Workload Identity")
    require("GKE_METADATA" in main, "GKE nodes must use GKE_METADATA for Workload Identity")
    require("google_compute_router_nat" in main, "GKE private nodes need Cloud NAT")


def check_manifests() -> None:
    deploy = read(ROOT / "gitops/argocd/manifests/reference-service/deployment.yaml")
    netpol = read(ROOT / "gitops/argocd/manifests/reference-service/networkpolicy.yaml")
    require("runAsNonRoot: true" in deploy, "reference-api must run as non-root")
    require("readOnlyRootFilesystem: true" in deploy, "reference-api must use a read-only root filesystem")
    require("allowPrivilegeEscalation: false" in deploy, "reference-api must forbid privilege escalation")
    require("resources:" in deploy and "requests:" in deploy, "reference-api must set resource requests")
    require((ROOT / "gitops/argocd/manifests/reference-service/pdb.yaml").exists(), "PDB is required")
    require((ROOT / "gitops/argocd/manifests/reference-service/hpa.yaml").exists(), "HPA is required")
    require("kind: NetworkPolicy" in netpol, "NetworkPolicy is required")
    require(
        "kubernetes.io/metadata.name: kube-system" in netpol,
        "DNS egress must select kube-system via kubernetes.io/metadata.name",
    )


def check_slo() -> None:
    avail = read(ROOT / "observability/slos/availability.yaml")
    latency = read(ROOT / "observability/slos/latency-p95.yaml")
    rules = read(ROOT / "observability/prometheus/slo-burn-rate.yaml")
    require("target: 0.999" in avail, "availability SLO target must be 0.999")
    require("target: 0.95" in latency, "latency SLO target must be 0.95")
    require("14.4" in rules and "BurnRatePage" in rules, "multi-window burn-rate page alerts are required")


def main() -> int:
    check_aks()
    check_gke()
    check_manifests()
    check_slo()
    if FAILURES:
        print("policy check failed:")
        for item in FAILURES:
            print(f"  - {item}")
        return 1
    print("policy check passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
