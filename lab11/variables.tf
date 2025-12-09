variable "admin_email" {
  description = "Email address to receive alert notifications."
  type        = string
  sensitive   = true
}

variable "admin_password" {
  description = "Complex password for the virtual machine local admin."
  type        = string
  sensitive   = true
}

variable "local_timezone" {
  description = "Windows timezone ID (e.g. 'FLE Standard Time' for Ukraine)."
  type        = string
  default     = "FLE Standard Time"
}

variable "location" {
  description = "Azure region for all resources."
  type        = string
  default     = "West Europe"
}

variable "resource_group_name" {
  description = "Resource group name for the lab."
  type        = string
  default     = "rg-monitoring-lab11"
}
