output "cluster_name" {
  description = "AKS cluster name."
  value       = module.aks.cluster_name
}

output "resource_group_name" {
  description = "Resource group name."
  value       = module.aks.resource_group_name
}

output "oidc_issuer_url" {
  description = "AKS OIDC issuer URL."
  value       = module.aks.oidc_issuer_url
}

output "workload_identity_client_id" {
  description = "Client ID to annotate on the reference-api service account."
  value       = module.aks.workload_identity_client_id
}

output "private_fqdn" {
  description = "Private API server FQDN."
  value       = module.aks.private_fqdn
}
