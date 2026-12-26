output "cluster_name" {
  description = "GKE cluster name."
  value       = module.gke.cluster_name
}

output "location" {
  description = "GKE cluster location."
  value       = module.gke.location
}

output "workload_identity_email" {
  description = "GCP service account email for the reference-api Kubernetes service account."
  value       = module.gke.workload_identity_email
}

output "network_name" {
  description = "VPC name."
  value       = module.gke.network_name
}
