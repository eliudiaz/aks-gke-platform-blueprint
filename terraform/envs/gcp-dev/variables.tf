variable "project_id" {
  description = "GCP project ID for the sandbox environment."
  type        = string
  default     = "demo-platform-dev"
}

variable "region" {
  description = "GCP region."
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "Zone for the cost-conscious zonal cluster."
  type        = string
  default     = "us-central1-a"
}

variable "name_prefix" {
  description = "Resource name prefix for this environment."
  type        = string
  default     = "platdev"
}
