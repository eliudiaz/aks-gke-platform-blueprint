# GKE module

Reusable Google Kubernetes Engine building block for the platform blueprint.

## What it creates

- Custom VPC, VPC-native subnet with Pod/Service secondary ranges, Cloud Router, and Cloud NAT
- Private zonal GKE cluster with Dataplane V2 and Workload Identity
- Autoscaled node pool on a dedicated least-privilege node service account
- GCP service account bound to `reference/reference-api`

## Usage

```hcl
module "gke" {
  source      = "../../modules/gke"
  project_id  = "demo-platform-dev"
  name_prefix = "platdev"
  region      = "us-central1"
  zone        = "us-central1-a"
}
```

The control plane uses a private endpoint. Apply from a host on the VPC (IAP bastion, Cloud Shell with VPC access, or a private runner). Use `local/kind/` when you only need a laptop cluster.
