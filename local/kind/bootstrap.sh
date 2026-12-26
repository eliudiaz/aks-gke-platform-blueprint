#!/usr/bin/env bash
# Zero-cost local profile: kind cluster + reference service + SLO rules.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CLUSTER_NAME="${KIND_CLUSTER_NAME:-platform-blueprint}"
KIND_CONFIG="${ROOT_DIR}/local/kind/kind-config.yaml"

need() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "missing required command: $1" >&2
    exit 1
  fi
}

need kind
need kubectl
need docker

if ! docker info >/dev/null 2>&1; then
  echo "docker is installed but the daemon is not reachable" >&2
  exit 1
fi

if kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"; then
  echo "kind cluster '${CLUSTER_NAME}' already exists"
else
  echo "creating kind cluster '${CLUSTER_NAME}'"
  kind create cluster --name "${CLUSTER_NAME}" --config "${KIND_CONFIG}"
fi

kubectl cluster-info --context "kind-${CLUSTER_NAME}" >/dev/null

echo "installing metrics-server (kind-friendly kubelet TLS)"
kubectl --context "kind-${CLUSTER_NAME}" apply -f \
  https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
kubectl --context "kind-${CLUSTER_NAME}" -n kube-system patch deployment metrics-server --type=json \
  -p='[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
kubectl --context "kind-${CLUSTER_NAME}" -n kube-system rollout status deployment/metrics-server --timeout=180s

echo "applying GitOps reference service manifests"
kubectl --context "kind-${CLUSTER_NAME}" apply -k "${ROOT_DIR}/gitops/argocd/manifests/reference-service"

echo "applying SLO recording and burn-rate rules"
kubectl --context "kind-${CLUSTER_NAME}" apply -f "${ROOT_DIR}/observability/prometheus/slo-burn-rate.yaml"

echo
echo "cluster ready: kind-${CLUSTER_NAME}"
kubectl --context "kind-${CLUSTER_NAME}" get pods -A
echo
echo "reference service:"
kubectl --context "kind-${CLUSTER_NAME}" -n reference get deploy,svc,hpa,pdb,networkpolicy
