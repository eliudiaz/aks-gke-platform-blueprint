# AKS and GKE Platform Blueprint

![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)
![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.9-844FBA.svg)
![Kubernetes](https://img.shields.io/badge/Kubernetes-AKS%20%7C%20GKE%20%7C%20kind-326CE5.svg)
![GitOps](https://img.shields.io/badge/GitOps-Argo%20CD-EF7B4D.svg)
![SLO](https://img.shields.io/badge/SLO-OpenSLO%20%2B%20burn--rate-047857.svg)

Reference architecture for a private, multi-cloud Kubernetes platform. Azure AKS and Google GKE are provisioned with the same operational contract: private control planes, private nodes, workload identity, bounded autoscaling, GitOps delivery, and SLO burn-rate alerting. A local `kind` profile exercises the same workload manifests at zero cloud cost.

This is a public portfolio repository. Names, incidents, and cloud identifiers are synthetic. It contains no employer or client secrets.

<p align="center">
  <img src="docs/diagrams/multicloud-architecture.svg" alt="Side-by-side private AKS and private GKE landing zones with shared GitOps and observability" width="100%"/>
</p>

## Executive summary

The repository is an infrastructure-as-code and GitOps blueprint, not a hosted control plane. Terraform modules under `terraform/modules/aks` and `terraform/modules/gke` create the cloud landing zones. Environment roots `terraform/envs/azure-dev` and `terraform/envs/gcp-dev` pin cost-conscious sizing. `local/kind/bootstrap.sh` creates a three-node local cluster and applies the reference workload. Argo CD desired state lives in `gitops/argocd/`. Reliability contracts live in `observability/`. Human response lives in `docs/runbooks/` and `docs/postmortems/001-sample-incident.md`.

Implemented cloud stages in this revision are **kind**, **azure-dev**, and **gcp-dev**. Staging and production are a promotion model that reuses the same modules with stricter SKUs; those environment roots are not checked in.

## Architectural drivers and multi-cloud parity

| Driver | Decision | Where it is encoded |
| --- | --- | --- |
| Private control planes | AKS `private_cluster_enabled` with system private DNS; GKE private nodes and private endpoint | `terraform/modules/aks/main.tf`, `terraform/modules/gke/main.tf` |
| No node public IPs | AKS nodes stay on the VNet subnet; GKE nodes are private and egress through Cloud NAT | AKS subnet + GKE `google_compute_router_nat` |
| Workload identity, not node keys | AKS OIDC issuer + federated credential; GKE Workload Identity + IAM binding | AKS `azurerm_federated_identity_credential`; GKE `google_service_account_iam_member` |
| Same workload contract | One Kustomize package for `reference-api` | `gitops/argocd/manifests/reference-service/` |
| Cost-bounded nonprod | AKS Free SKU, 1–3 `Standard_D2s_v5`; GKE zonal, 1–3 `e2-medium` | `terraform/envs/azure-dev/main.tf`, `terraform/envs/gcp-dev/main.tf` |
| Local fidelity | kind applies the same Kustomize package | `local/kind/bootstrap.sh` |
| Keyless CI to cloud | GitHub OIDC to Azure and Google; plan only | `.github/workflows/oidc-azure.yml`, `.github/workflows/oidc-gcp.yml` |
| Error budgets over host metrics | 99.9% availability and 95% of requests ≤ 300 ms | `observability/slos/` |

Parity is operational, not identical SKUs. Azure uses Cilium overlay on a `/16` VNet. GKE uses VPC-native alias ranges and Dataplane V2. Both federate the Kubernetes subject `system:serviceaccount:reference:reference-api`.

## Architecture walkthrough

Callout numbers match `docs/diagrams/multicloud-architecture.svg`.

### Delivery plane

1. **GitHub source of truth.** The repository holds Terraform, GitOps manifests, SLO definitions, and runbooks. `CODEOWNERS` assigns `* @eliudiaz`.
2. **GitHub Actions CI.** `.github/workflows/ci.yml` runs on pull requests and `main`. It checks `terraform fmt` / `validate`, tflint, `scripts/policy_check.py`, YAML, Grafana JSON, SVG well-formedness, kubeconform, and shellcheck.
3. **Keyless OIDC federation.** Azure login uses repository variables `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, and `AZURE_SUBSCRIPTION_ID`. GCP auth uses `GCP_WORKLOAD_IDENTITY_PROVIDER`, `GCP_SERVICE_ACCOUNT`, and `GCP_PROJECT_ID`. Both jobs run `terraform plan` only, and only when those variables are set. No client secrets or JSON keys are stored in Git.
4. **Argo CD GitOps.** `gitops/argocd/apps/project.yaml` defines AppProject `platform`. `gitops/argocd/apps/reference-service.yaml` syncs `gitops/argocd/manifests/reference-service` from `main` with automated prune and self-heal. kind bootstrap applies that Kustomize package with `kubectl`; it does not install Argo CD.
5. **Local kind profile.** `local/kind/kind-config.yaml` defines cluster `platform-blueprint` with one control-plane node and two workers, plus host port `8080` mapped to container port `30080`. The bootstrap script requires Docker, kind, and kubectl; installs metrics-server with `--kubelet-insecure-tls`; applies the reference service; then applies `observability/prometheus/slo-burn-rate.yaml`. That last object is a Prometheus Operator `PrometheusRule` and needs the `monitoring.coreos.com` CRD.

### Azure landing zone

6. **Azure module and env root.** `terraform/envs/azure-dev` calls `terraform/modules/aks` with prefix `platdev`, region `eastus`, Free SKU, and tags for environment, project, managed-by, and owner.
7. **Private AKS control plane.** Cluster `platdev-aks` sets `private_cluster_enabled = true`, `private_dns_zone_id = "System"`, `dns_prefix_private_cluster`, RBAC, and Azure Policy. The API is reachable only from a path into the VNet.
8. **System node pool.** Pool `system` uses `Standard_D2s_v5`, Azure Linux, 64 GiB OS disk, zones `1/2/3`, and cluster autoscaler min 1 / max 3. `node_provisioning_profile.mode` is `Manual`. Node count drift and Kubernetes version drift are ignored so the autoscaler and upgrade channel can move.
9. **Cilium overlay network.** Azure CNI overlay, Cilium dataplane and network policy, pod CIDR `10.244.0.0/16`, service CIDR `10.0.0.0/16`, DNS service IP `10.0.0.10`. VNet is `10.10.0.0/16`; AKS subnet is `10.10.0.0/20` with NSG `nsg-platdev-aks`. The NSG is associated; this module does not add custom NSG rules.
10. **Egress and operations.** `outbound_type = loadBalancer` and Standard LB SKU. Log Analytics workspace retention is 30 days. The OMS agent sends Container Insights with managed-identity auth.
11. **Entra Workload ID.** Cluster OIDC issuer and workload identity are enabled. User-assigned identity `id-platdev-workload` is federated to `reference/reference-api` with audience `api://AzureADTokenExchange`. The Kubernetes ServiceAccount carries `azure.workload.identity/use: "true"`. The client-id annotation is an output of the module (`workload_identity_client_id`) and is not patched into the Git manifest.
12. **Operator access path.** Private API access requires a jump host, Bastion, or peered runner. Laptop `kubectl` against the private FQDN is expected to fail. Use kind for local debugging.

### GCP landing zone

13. **GCP module and env root.** `terraform/envs/gcp-dev` calls `terraform/modules/gke` with project default `demo-platform-dev`, region `us-central1`, zone `us-central1-a`, and the same ownership labels.
14. **Private GKE control plane.** Cluster `platdev-gke` is zonal, VPC-native, with private nodes, private endpoint, master CIDR `172.16.0.0/28`, and master global access. Client certificates are not issued.
15. **Primary node pool.** Pool `primary` uses `e2-medium`, COS_CONTAINERD, 50 GiB `pd-balanced`, shielded nodes, secure boot, integrity monitoring, auto-repair, and auto-upgrade. Autoscaler min 1 / max 3. Surge 1, unavailable 0.
16. **Dataplane V2 and node identity.** `datapath_provider = ADVANCED_DATAPATH`. Nodes use a dedicated service account with log writer, metric writer, monitoring viewer, and resource metadata writer. Workload Identity metadata mode is `GKE_METADATA`.
17. **Egress via Cloud NAT.** Private nodes have no public IPs. Router `rt-platdev` and NAT `nat-platdev` provide egress. NAT logs errors only. Private Google Access is enabled on the subnet.
18. **Workload Identity binding.** GCP service account `platdev-ref-api` grants `roles/iam.workloadIdentityUser` to `demo-platform-dev.svc.id.goog[reference/reference-api]` when the default project ID is used. The Git ServiceAccount does **not** currently carry `iam.gke.io/gcp-service-account`; that annotation is an apply-time binding, not a committed manifest field.
19. **Operator access path.** The public control-plane endpoint is disabled. Apply and `kubectl` must originate on the VPC, through IAP, or from a private runner. `gcp-dev` sets `deletion_protection = false` so a sandbox can be destroyed. Release channel is `REGULAR`.

### Shared workload and observability plane

20. **Shared plane.** The same `reference-api` package is the workload contract on kind, AKS, and GKE. Collector, Grafana, and OpenSLO files are in-repo. kind bootstrap applies the workload and the PrometheusRule only; it does not install the OpenTelemetry Collector, Prometheus, or Grafana.
21. **reference-api.** Namespace `reference` enforces Pod Security `restricted`. Deployment runs `nginxinc/nginx-unprivileged:1.27-alpine` as UID 101, read-only root, dropped capabilities, RuntimeDefault seccomp, requests 50m/64Mi, limits 250m/128Mi, HTTP probes on `/readyz` and `/healthz`. Service is ClusterIP port 80 to container port 8080. HPA scales 2–6 at 70% CPU. PDB requires `minAvailable: 1`. NetworkPolicy default-denies the namespace, then allows ingress from `ingress`, `monitoring`, and sibling pods on 8080, plus DNS egress to `kube-system` using `kubernetes.io/metadata.name`. The `ingress` and `monitoring` namespaces are policy peers; this package does not create them.
22. **OpenTelemetry Collector.** `observability/otel/collector-config.yaml` receives OTLP on 4317/4318, applies memory limiter, resource attribute `platform.blueprint`, and batching. Metrics export to Prometheus on `:9464`. Traces and logs export to the debug exporter. Health check listens on `:13133`.
23. **Prometheus and Grafana.** `observability/prometheus/slo-burn-rate.yaml` records error ratios at 5m, 30m, 1h, and 6h. `observability/grafana/platform-slo.json` dashboards availability SLI, latency SLI, 1h burn rate, and p95/p99 latency. The sample nginx image does not emit `http_server_request_duration_seconds_*`; those series are the SLI contract for an instrumented service or the collector pipeline.
24. **OpenSLO and Sloth.** `observability/slos/availability.yaml` targets 99.9% non-5xx over 30 days. `observability/slos/latency-p95.yaml` targets 95% of requests in the `le="0.3"` bucket. `observability/slos/sloth-availability.yaml` is the equivalent Sloth availability spec.
25. **Burn-rate alerts and runbooks.** Page alerts fire on 14.4x burn (1h and 5m) or 6x burn (6h and 30m). Ticket alerts fire on 1x burn over 6h and 30m. Runbooks: `docs/runbooks/slo-burn.md`, `cluster-unreachable.md`, `node-pressure.md`, `gitops-sync-failure.md`. Training postmortem: `docs/postmortems/001-sample-incident.md`.

## Delivery and reliability feedback loop

<p align="center">
  <img src="docs/diagrams/gitops-observability-flow.svg" alt="GitOps delivery loop from GitHub Actions through Terraform, Argo CD, telemetry, burn-rate alerts, and runbooks" width="100%"/>
</p>

Callout numbers match `docs/diagrams/gitops-observability-flow.svg`.

1. CI validates Terraform, policy, and manifests before merge.
2. Optional OIDC jobs plan `azure-dev` and `gcp-dev`.
3. Terraform modules create private clusters and identity bindings.
4. Argo CD reconciles the reference service from Git.
5. `reference-api` serves ClusterIP traffic under restricted Pod Security.
6. The collector receives OTLP and exports Prometheus metrics.
7. Prometheus records SLIs; Grafana displays the SLO dashboard.
8. OpenSLO / Sloth definitions and PrometheusRule alerts evaluate burn rate.
9. Runbooks direct the first response.
10. Fixes return through Git. The sample postmortem documents a NetworkPolicy DNS-selector failure and the policy check that now requires `kubernetes.io/metadata.name: kube-system`.

## Keyless OIDC trust and promotion flow

```mermaid
flowchart LR
  PR["Pull request"] --> CI["ci.yml<br/>fmt / validate / tflint / policy / kubeconform"]
  CI --> KIND["local kind soak<br/>local/kind/bootstrap.sh"]
  KIND --> MAIN["merge to main"]
  MAIN --> OIDC{"GitHub OIDC<br/>id-token: write"}
  OIDC --> AZ["oidc-azure.yml<br/>terraform plan azure-dev"]
  OIDC --> GCP["oidc-gcp.yml<br/>terraform plan gcp-dev"]
  AZ --> STG["Staging profile<br/>same modules, AKS Standard SKU"]
  GCP --> STG
  STG --> PROD["Production profile<br/>AKS Standard + regional GKE"]
```

Implemented today: kind, CI, and optional OIDC **plan** against `azure-dev` and `gcp-dev`. Staging and production are the intended next roots of the same modules. They are not present as Terraform directories in this revision. Remote state is commented in each env `backend.tf`; the MVP uses local state.

## AWS Well-Architected Framework alignment

The platform is multi-cloud, and the review lens is the six Well-Architected pillars.

| Pillar | How this blueprint addresses it | Residual gap in this revision |
| --- | --- | --- |
| Operational Excellence | Git as source of truth, CI validation, Argo CD self-heal, runbooks, blameless postmortem | Argo CD, Prometheus Operator, and Grafana are not installed by kind bootstrap |
| Security | Private APIs, private nodes, workload identity, restricted PSS, default-deny NetworkPolicy, no long-lived CI cloud keys | AKS NSG has no custom rules; GKE KSA annotation is not in Git; NetworkPolicy peers `ingress` / `monitoring` are external |
| Reliability | HPA, PDB, probes, multi-AZ AKS node pool, GKE auto-repair, multi-window burn-rate pages | GKE dev is zonal; AKS Free SKU has no financially backed control-plane SLA |
| Performance Efficiency | HPA on CPU, cluster autoscaler 1–3, Cilium / Dataplane V2, resource requests and limits | Reference image is a static nginx demo, not a latency-critical service |
| Cost Optimization | Free AKS SKU, zonal GKE, small node shapes, 30-day logs, kind for daily work, documented monthly table | Cloud NAT and GKE management fee dominate idle GCP cost |
| Sustainability | Small default footprints, scale-to-low autoscaling, destroyable sandbox clusters | Always-on Cloud NAT and a 1-node floor keep a non-zero idle draw |

**Operational Excellence.** Changes flow through pull requests. `scripts/validate.sh` is the local equivalent of CI. GitOps self-heal rejects live drift. Runbooks name the first commands and the escalation bar.

**Security.** Control planes are private. Workloads run non-root with a read-only root filesystem. CI to Azure and GCP is designed around OIDC. Policy checks fail the build if private-cluster, identity, or DNS-egress invariants disappear.

**Reliability.** Two replicas, a PDB, and readiness probes keep a single pod eviction from emptying the Service. Burn-rate alerts use paired windows so a brief spike does not page and a sustained burn does.

**Performance Efficiency.** CPU HPA and cluster autoscaler absorb load inside the documented caps. Overlay / Dataplane V2 keep NetworkPolicy enforcement on the dataplane.

**Cost Optimization.** See [docs/cost-estimate.md](docs/cost-estimate.md). Dev defaults stay at one node. kind is the daily path.

**Sustainability.** The same cost caps limit idle compute. Destroy sandbox clusters when they are not under test.

## SLO, error-budget, cost, and failure modes

### SLO and error budget

| SLO | SLI | Target | Window | Error budget |
| --- | --- | --- | --- | --- |
| Availability | Non-5xx / total requests | 99.9% | 30d rolling | 0.1% of requests |
| Latency | Requests ≤ 300 ms / total | 95% | 30d rolling | 5% of requests |

| Alert | Windows | Burn | Action |
| --- | --- | --- | --- |
| `ReferenceApiAvailabilityBurnRatePage` | 1h+5m or 6h+30m | 14.4x or 6x of 0.001 | Page; [slo-burn.md](docs/runbooks/slo-burn.md) |
| `ReferenceApiAvailabilityBurnRateTicket` | 6h+30m | 1x of 0.001 | Ticket |
| `ReferenceApiLatencyBurnRatePage` | 1h+5m or 6h+30m | 14.4x or 6x of 0.05 | Page |
| `ReferenceApiLatencyBurnRateTicket` | 6h+30m | 1x of 0.05 | Ticket |

Page alerts use `for: 2m`. Ticket alerts use `for: 15m`.

### Cost profile

List-price sketch for the checked-in dev sizing, USD, 730 hours, before discounts. Full table: [docs/cost-estimate.md](docs/cost-estimate.md).

| Profile | Steady state, 1 node | Burst, 3 nodes compute only |
| --- | --- | --- |
| kind | $0 cloud | $0 cloud |
| azure-dev | ~$80–95 / month | ~$210 compute |
| gcp-dev | ~$60–135 / month, depending on GKE credit and Cloud NAT | ~$73 compute |

Production deltas called out in the cost note, and not enabled here: AKS Standard SKU (+~$73), regional GKE node multiplication, longer log retention.

### Failure modes

| Failure | Detection | First response | Encoded mitigation |
| --- | --- | --- | --- |
| Error-budget burn | Page / ticket alerts | [slo-burn.md](docs/runbooks/slo-burn.md) | Multi-window rules; Git rollback |
| Private API unreachable | `kubectl` timeout | [cluster-unreachable.md](docs/runbooks/cluster-unreachable.md) | Do not open the API to `0.0.0.0/0` |
| Pending pods / node pressure | HPA at max, Pending pods | [node-pressure.md](docs/runbooks/node-pressure.md) | Autoscaler cap 3 in dev |
| GitOps sync or admission failure | Argo CD Degraded / OutOfSync | [gitops-sync-failure.md](docs/runbooks/gitops-sync-failure.md) | Restricted PSS; self-heal |
| DNS egress selector mistake | Ready replicas drop to 0 | Postmortem 001 | Policy check for `kubernetes.io/metadata.name` |
| OIDC variables unset | Plan jobs skipped | Set repository variables | Jobs are `if:` gated; CI still runs |
| PrometheusRule CRD missing on kind | `kubectl apply` error | Install the operator CRD or skip the rule | Bootstrap applies the rule after the workload |

## Quickstart and validation

Local cluster, zero cloud spend. Requires Docker, kind, and kubectl:

```bash
git clone https://github.com/eliudiaz/aks-gke-platform-blueprint.git
cd aks-gke-platform-blueprint
./local/kind/bootstrap.sh
```

Equivalent Make targets: `make kind-up`, `make kind-down`, `make validate`, `make fmt`.

Validate Terraform, policy, YAML, JSON, SVG, Kubernetes schemas, and shell:

```bash
./scripts/validate.sh
```

Cloud plan, from a host that can reach the private API after identity is configured:

```bash
cd terraform/envs/azure-dev
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform plan
```

```bash
cd terraform/envs/gcp-dev
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform plan
```

Tear down the local cluster:

```bash
kind delete cluster --name platform-blueprint
```

## Repository layout

| Path | Purpose |
| --- | --- |
| `terraform/modules/aks` | Private AKS, Cilium overlay, Workload ID, autoscaling, Log Analytics |
| `terraform/modules/gke` | Private GKE, Dataplane V2, Workload Identity, Cloud NAT |
| `terraform/envs/azure-dev` | Cost-conscious AKS wrapper; local backend; commented AzureRM OIDC backend |
| `terraform/envs/gcp-dev` | Cost-conscious zonal GKE wrapper; local backend; commented GCS backend |
| `local/kind` | kind config and bootstrap script |
| `gitops/argocd` | AppProject, Application, and reference-service Kustomize package |
| `observability/otel` | OpenTelemetry Collector config |
| `observability/prometheus` | SLO recording rules and burn-rate alerts |
| `observability/grafana` | `platform-slo.json` dashboard |
| `observability/slos` | OpenSLO availability and latency specs; Sloth availability spec |
| `docs/diagrams` | Multi-cloud topology and GitOps / SLO feedback-loop SVGs |
| `docs/runbooks` | SLO burn, private API, node pressure, GitOps sync |
| `docs/cost-estimate.md` | Monthly list-price table for the dev profiles |
| `docs/postmortems/001-sample-incident.md` | Synthetic blameless postmortem |
| `.github/workflows` | CI plus Azure and GCP OIDC plan workflows |
| `scripts/validate.sh` | Local validation entrypoint |
| `scripts/policy_check.py` | Private-cluster, identity, and workload policy checks |

## License

MIT. See [LICENSE](LICENSE).

## Maintainer

**Eliú Díaz** ([@eliudiaz](https://github.com/eliudiaz))  
Founder & CTO at [D&DD Tech](https://www.dyddtech.com)
