variable "subscription_id" {
  description = "Azure subscription ID. Use a sandbox subscription; never commit real IDs with secrets."
  type        = string
  default     = "00000000-0000-0000-0000-000000000000"
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "eastus"
}

variable "name_prefix" {
  description = "Resource name prefix for this environment."
  type        = string
  default     = "platdev"
}
