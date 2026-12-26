output "cluster_name" {
  description = "GKE cluster name."
  value       = google_container_cluster.this.name
}

output "cluster_id" {
  description = "GKE cluster ID."
  value       = google_container_cluster.this.id
}

output "endpoint" {
  description = "Private control-plane endpoint."
  value       = google_container_cluster.this.private_cluster_config[0].private_endpoint
  sensitive   = true
}

output "workload_identity_email" {
  description = "GCP service account email bound to the reference Kubernetes service account."
  value       = google_service_account.workload.email
}

output "node_service_account_email" {
  description = "Least-privilege node service account email."
  value       = google_service_account.nodes.email
}

output "network_name" {
  description = "VPC name."
  value       = google_compute_network.this.name
}

output "subnet_name" {
  description = "GKE subnet name."
  value       = google_compute_subnetwork.gke.name
}

output "location" {
  description = "Cluster location (zone for the dev profile)."
  value       = google_container_cluster.this.location
}
