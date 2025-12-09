output "resource_group_name" {
  description = "Deployed resource group name."
  value       = azurerm_resource_group.storage_rg.name
}

output "storage_account_name" {
  description = "Storage account name."
  value       = azurerm_storage_account.primary_storage.name
}

output "storage_account_primary_blob_endpoint" {
  description = "Primary blob endpoint URL."
  value       = azurerm_storage_account.primary_storage.primary_blob_endpoint
}

output "virtual_network_name" {
  description = "Virtual network name."
  value       = azurerm_virtual_network.storage_vnet.name
}

output "storage_file_share_name" {
  description = "Azure Files share name."
  value       = azurerm_storage_share.file_share.name
}
