variable "resource_group_name" {
  description = "Name of the resource group for the lab."
  type        = string
  default     = "ct-lab7-storage-rg"
}

variable "location" {
  description = "Azure region for all resources."
  type        = string
  default     = "West Europe"
}

variable "storage_account_prefix" {
  description = "Prefix for the globally unique storage account name."
  type        = string
  default     = "ctlab7sa"
}
