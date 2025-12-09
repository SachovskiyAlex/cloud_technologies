output "public_dns_name_servers" {
  value = azurerm_dns_zone.public.name_servers
}
