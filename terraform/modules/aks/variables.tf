variable "name_prefix" {
  description = "Short prefix used for Azure resource names."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,16}$", var.name_prefix))
    error_message = "name_prefix must be 2-17 lowercase alphanumeric or hyphen characters and start with a letter."
  }
}

variable "location" {
  description = "Azure region for the resource group and cluster."
  type        = string
}

variable "kubernetes_version" {
  description = "AKS Kubernetes minor version. Leave null to use the platform default."
  type        = string
  default     = null
}

variable "sku_tier" {
  description = "AKS control-plane SKU. Free is cost-conscious for non-production; Standard adds the uptime SLA."
  type        = string
  default     = "Free"

  validation {
    condition     = contains(["Free", "Standard", "Premium"], var.sku_tier)
    error_message = "sku_tier must be Free, Standard, or Premium."
  }
}

variable "vnet_cidr" {
  description = "Address space for the cluster virtual network."
  type        = string
  default     = "10.10.0.0/16"
}

variable "aks_subnet_cidr" {
  description = "Subnet used by AKS nodes."
  type        = string
  default     = "10.10.0.0/20"
}

variable "pod_cidr" {
  description = "Overlay CIDR for pod IPs. Must not overlap the VNet or service CIDR."
  type        = string
  default     = "10.244.0.0/16"
}

variable "service_cidr" {
  description = "CIDR for Kubernetes ClusterIP services."
  type        = string
  default     = "10.0.0.0/16"
}

variable "dns_service_ip" {
  description = "kube-dns IP inside service_cidr."
  type        = string
  default     = "10.0.0.10"
}

variable "node_vm_size" {
  description = "VM size for the system node pool."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "node_min_count" {
  description = "Minimum node count for the cluster autoscaler."
  type        = number
  default     = 1
}

variable "node_max_count" {
  description = "Maximum node count for the cluster autoscaler."
  type        = number
  default     = 3
}

variable "node_count" {
  description = "Initial node count. Must sit between min and max."
  type        = number
  default     = 1
}

variable "availability_zones" {
  description = "Availability zones for the system node pool."
  type        = list(string)
  default     = ["1", "2", "3"]
}

variable "workload_namespace" {
  description = "Kubernetes namespace of the reference workload identity subject."
  type        = string
  default     = "reference"
}

variable "workload_service_account" {
  description = "Kubernetes service account name federated to the Azure workload identity."
  type        = string
  default     = "reference-api"
}

variable "tags" {
  description = "Tags applied to every Azure resource."
  type        = map(string)
  default     = {}
}
