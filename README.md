# AKS & GKE Platform Blueprint

Production-minded SRE and multi-cloud Kubernetes platform blueprint. Azure AKS and Google GKE share the same operational discipline: private networking, workload identity, autoscaling, GitOps, SLOs as code, and a zero-cost local `kind` profile.

This repository is a public portfolio project. It uses demo names, synthetic incidents, and placeholder cloud IDs. It does not contain employer or client secrets.

## Architecture

```mermaid
flowchart TB
  subgraph git["GitHub"]
    SRC["aks-gke-platform-blueprint"]
    CI["Actions CI: fmt, validate, tflint, policy, kubeconform"]
    OIDC["OIDC federation to Azure and GCP"]
  end

  subgraph gitops["GitOps"]
    ARGO["Argo CD Application: reference-service"]
  end

  subgraph azure["Azure AKS dev"]
    AKS["Private AKS + Cilium overlay"]
    AWI["Entra Workload ID"]
  end

  subgraph gcp["GCP GKE dev"]
    GKE["Private GKE + Dataplane V2"]
    GWI["GKE Workload Identity"]
    NAT["Cloud NAT"]
  end

  subgraph local["Laptop"]
    KIND["kind: platform-blueprint"]
  end

  subgraph obs["Observability"]
    OTEL["OpenTelemetry Collector"]
    PROM["Prometheus burn-rate rules"]
    GRAF["Grafana SLO dashboard"]
    SLO["OpenSLO: availability and p95 latency"]
  end

  SRC --> CI
  SRC --> OIDC
  SRC --> ARGO
  ARGO --> AKS
  ARGO --> GKE
  ARGO --> KIND
  AKS --- AWI
  GKE --- GWI
  GKE --- NAT
  AKS --> OTEL
  GKE --> OTEL
  KIND --> OTEL
  OTEL --> PROM
  PROM --> GRAF
  SLO --> PROM
```

## Quick Start

Three commands, zero cloud spend:

```bash
git clone https://github.com/eliudiaz/aks-gke-platform-blueprint.git
cd aks-gke-platform-blueprint
./local/kind/bootstrap.sh
```

Requires Docker, kind, and kubectl. The script creates a local cluster, installs metrics-server, and applies the reference service plus SLO rules.

## Repository layout

| Path | Purpose |
| --- | --- |
| `terraform/modules/aks` | Private AKS, Cilium, Workload ID, autoscaling |
| `terraform/modules/gke` | Private GKE, Dataplane V2, Workload Identity, Cloud NAT |
| `terraform/envs/azure-dev` | Cost-conscious AKS environment wrapper |
| `terraform/envs/gcp-dev` | Cost-conscious zonal GKE environment wrapper |
| `local/kind` | Instant local cluster |
| `gitops/argocd` | Argo CD app and hardened reference service |
| `observability` | OpenTelemetry, Grafana, OpenSLO/Sloth, burn-rate alerts |
| `docs` | Runbooks, cost estimate, sample postmortem |
| `.github/workflows` | CI plus OIDC plan workflows (no long-lived cloud keys) |

## Cloud profiles

Copy the example tfvars, authenticate with your sandbox identity, then plan from a host that can reach the private API:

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

Dev sizing stays small: AKS Free SKU with 1–3 `Standard_D2s_v5` nodes, GKE zonal 1–3 `e2-medium` nodes. See [docs/cost-estimate.md](docs/cost-estimate.md).

## GitOps and SLOs

The reference service ships with restricted Pod Security, NetworkPolicies, a PodDisruptionBudget, HPA, and non-root defaults. Two OpenSLO documents define 99.9% availability and 95% of requests under 300ms. Prometheus rules page on multi-window burn rates (14.4x and 6x) and ticket on 1x erosion.

## Validation

```bash
./scripts/validate.sh
```

CI runs `terraform fmt` / `validate`, tflint, policy checks, YAML/JSON lint, kubeconform, and shellcheck. Azure and GCP plan workflows use GitHub OIDC and stay skipped until repository variables are set.

## Operations

- [SLO burn](docs/runbooks/slo-burn.md)
- [Cluster API unreachable](docs/runbooks/cluster-unreachable.md)
- [Node pressure](docs/runbooks/node-pressure.md)
- [GitOps sync failure](docs/runbooks/gitops-sync-failure.md)
- [Sample postmortem](docs/postmortems/001-sample-incident.md)

## License

MIT. See [LICENSE](LICENSE).

## Author & Maintainer

**Eliú Díaz** ([@eliudiaz](https://github.com/eliudiaz))  
Founder & CTO at [D&DD Tech](https://www.dyddtech.com)
