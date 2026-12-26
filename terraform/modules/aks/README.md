# AKS module

Reusable Azure Kubernetes Service building block for the platform blueprint.

## What it creates

- Resource group, VNet, AKS subnet, and NSG
- Private AKS cluster (`private_cluster_enabled`) with Cilium overlay networking
- OIDC issuer and Microsoft Entra Workload ID
- Cluster autoscaler on a cost-conscious system pool
- User-assigned identity federated to `reference/reference-api`
- Log Analytics workspace and Container Insights

## Usage

```hcl
module "aks" {
  source      = "../../modules/aks"
  name_prefix = "platdev"
  location    = "eastus"
  tags = {
    environment = "dev"
    managed_by  = "terraform"
  }
}
```

Apply from a host that can reach the private API server (jump box, Azure Bastion, or a peered runner). The `kind` profile in `local/kind/` is the zero-cost path for laptop testing.
