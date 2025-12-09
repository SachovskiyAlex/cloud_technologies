terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~>3.0"
    }
    http = {
      source  = "hashicorp/http"
      version = "~>3.0"
    }
  }
}

provider "azurerm" {
  features {}
}

data "http" "client_ip" {
  url = "https://api.ipify.org"
}

resource "random_string" "storage_suffix" {
  length  = 6
  lower   = true
  upper   = false
  numeric = true
  special = false
}

resource "azurerm_resource_group" "storage_rg" {
  name     = var.resource_group_name
  location = var.location
}

resource "azurerm_virtual_network" "storage_vnet" {
  name                = "ct-vnet-storage-main"
  location            = azurerm_resource_group.storage_rg.location
  resource_group_name = azurerm_resource_group.storage_rg.name
  address_space       = ["10.50.0.0/16"]
}

resource "azurerm_subnet" "storage_subnet" {
  name                 = "ct-subnet-storage"
  resource_group_name  = azurerm_resource_group.storage_rg.name
  virtual_network_name = azurerm_virtual_network.storage_vnet.name
  address_prefixes     = ["10.50.1.0/24"]
  service_endpoints    = ["Microsoft.Storage"]
}

resource "azurerm_storage_account" "primary_storage" {
  name                     = "${var.storage_account_prefix}${random_string.storage_suffix.result}"
  resource_group_name      = azurerm_resource_group.storage_rg.name
  location                 = azurerm_resource_group.storage_rg.location
  account_kind             = "StorageV2"
  account_tier             = "Standard"
  account_replication_type = "LRS"

  min_tls_version            = "TLS1_2"
  https_traffic_only_enabled = true

  network_rules {
    default_action             = "Deny"
    bypass                     = ["AzureServices"]
    ip_rules                   = [data.http.client_ip.response_body]
    virtual_network_subnet_ids = [azurerm_subnet.storage_subnet.id]
  }
}

resource "azurerm_storage_management_policy" "storage_lifecycle" {
  storage_account_id = azurerm_storage_account.primary_storage.id

  rule {
    name    = "ct-lifecycle-cold-archive"
    enabled = true

    filters {
      blob_types   = ["blockBlob"]
      prefix_match = ["logs/"]
    }

    actions {
      base_blob {
        tier_to_cool_after_days_since_modification_greater_than    = 30
        tier_to_archive_after_days_since_modification_greater_than = 90
        delete_after_days_since_modification_greater_than          = 365
      }
    }
  }
}

resource "azurerm_storage_container" "blob_container" {
  name                  = "ct-app-data"
  storage_account_name  = azurerm_storage_account.primary_storage.name
  container_access_type = "private"
}

resource "azurerm_storage_share" "file_share" {
  name                 = "ct-main-share"
  storage_account_name = azurerm_storage_account.primary_storage.name
  quota                = 10
  access_tier          = "TransactionOptimized"
}
