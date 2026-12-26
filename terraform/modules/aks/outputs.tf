output "resource_group_name" {
  description = "Resource group that holds the AKS cluster."
  value       = azurerm_resource_group.this.name
}

output "cluster_name" {
  description = "AKS cluster name."
  value       = azurerm_kubernetes_cluster.this.name
}

output "cluster_id" {
  description = "AKS cluster resource ID."
  value       = azurerm_kubernetes_cluster.this.id
}

output "oidc_issuer_url" {
  description = "OIDC issuer URL used for workload identity federation."
  value       = azurerm_kubernetes_cluster.this.oidc_issuer_url
}

output "kubelet_identity_object_id" {
  description = "Object ID of the kubelet managed identity."
  value       = azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id
}

output "workload_identity_client_id" {
  description = "Client ID of the user-assigned identity federated to the reference service account."
  value       = azurerm_user_assigned_identity.workload.client_id
}

output "workload_identity_principal_id" {
  description = "Principal ID of the workload identity."
  value       = azurerm_user_assigned_identity.workload.principal_id
}

output "vnet_id" {
  description = "Virtual network ID."
  value       = azurerm_virtual_network.this.id
}

output "aks_subnet_id" {
  description = "AKS node subnet ID."
  value       = azurerm_subnet.aks.id
}

output "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID used by Container Insights."
  value       = azurerm_log_analytics_workspace.this.id
}

output "private_fqdn" {
  description = "Private FQDN of the AKS API server."
  value       = azurerm_kubernetes_cluster.this.private_fqdn
}
