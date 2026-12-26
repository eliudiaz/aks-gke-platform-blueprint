variable "project_id" {
  description = "GCP project ID."
  type        = string
}

variable "name_prefix" {
  description = "Short prefix used for GCP resource names."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,16}$", var.name_prefix))
    error_message = "name_prefix must be 2-17 lowercase alphanumeric or hyphen characters and start with a letter."
  }
}

variable "region" {
  description = "GCP region for the VPC and zonal cluster."
  type        = string
}

variable "zone" {
  description = "Zone for the cost-conscious zonal GKE cluster."
  type        = string
}

variable "network_cidr" {
  description = "Primary subnet CIDR for GKE nodes."
  type        = string
  default     = "10.20.0.0/20"
}

variable "pods_cidr" {
  description = "Secondary range for Pod IPs."
  type        = string
  default     = "10.24.0.0/14"
}

variable "services_cidr" {
  description = "Secondary range for ClusterIP services."
  type        = string
  default     = "10.28.0.0/20"
}

variable "master_ipv4_cidr_block" {
  description = "RFC1918 /28 for the private GKE control plane."
  type        = string
  default     = "172.16.0.0/28"
}

variable "machine_type" {
  description = "Node machine type."
  type        = string
  default     = "e2-medium"
}

variable "disk_size_gb" {
  description = "Boot disk size for each node."
  type        = number
  default     = 50
}

variable "node_min_count" {
  description = "Minimum nodes in the pool (zonal)."
  type        = number
  default     = 1
}

variable "node_max_count" {
  description = "Maximum nodes in the pool (zonal)."
  type        = number
  default     = 3
}

variable "release_channel" {
  description = "GKE release channel."
  type        = string
  default     = "REGULAR"
}

variable "deletion_protection" {
  description = "Prevent accidental terraform destroy of the cluster. Keep false in disposable dev."
  type        = bool
  default     = false
}

variable "workload_namespace" {
  description = "Kubernetes namespace of the reference workload identity subject."
  type        = string
  default     = "reference"
}

variable "workload_service_account" {
  description = "Kubernetes service account bound to the GCP workload identity."
  type        = string
  default     = "reference-api"
}

variable "labels" {
  description = "Labels applied to GCP resources that support them."
  type        = map(string)
  default     = {}
}
