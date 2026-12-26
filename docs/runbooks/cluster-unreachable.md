# Runbook: cluster API unreachable

## Symptoms

- `kubectl` times out against AKS private FQDN or GKE private endpoint
- Argo CD shows `Unknown` / `ComparisonError`
- CI plan jobs fail after OIDC login with API dial errors

## Checks

1. Confirm you are on a path that can reach the private API (jump box, Bastion, IAP, peered runner). Laptop `kubectl` against a private cluster is expected to fail.
2. Azure: `az aks show -g rg-platdev -n platdev-aks --query privateFqdn`. Verify Private DNS resolves inside the VNet.
3. GCP: confirm the client is in the VPC or uses master global access from an authorized path. Check Cloud NAT if nodes cannot pull images.
4. Control-plane health: AKS resource health, GKE cluster status `RUNNING`.

## Mitigations

- Restore DNS or the operator path; do not open the API server to `0.0.0.0/0` as a shortcut.
- If a recent Terraform change flipped private endpoint settings, revert that change.
- Use the `kind` profile to keep application debugging moving while the cloud API path is repaired.

## Escalate

If the control plane is down in the cloud provider status page, open a provider ticket and fail over read traffic only if a second cluster is already serving.
