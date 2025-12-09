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
  }
}

provider "azurerm" {
  features {}
}

provider "random" {}

resource "azurerm_resource_group" "rg_lab" {
  name     = "lab2-rg-demo"
  location = "East US"

  tags = {
    "Cost Center" = "000"
  }
}

data "azurerm_policy_definition" "tag_inherit" {
  display_name = "Inherit a tag from the resource group if missing"
}

resource "azurerm_resource_group_policy_assignment" "tag_policy" {
  name                 = "inherit-costcenter"
  resource_group_id    = azurerm_resource_group.rg_lab.id
  policy_definition_id = data.azurerm_policy_definition.tag_inherit.id
  location             = azurerm_resource_group.rg_lab.location
  enforce              = true
  description          = "Inherit Cost Center tag."

  identity {
    type = "SystemAssigned"
  }

  parameters = jsonencode({
    "tagName" : {
      "value" : "Cost Center"
    }
  })
}

resource "random_string" "sa_suffix" {
  length  = 12
  special = false
  upper   = false
}

resource "azurerm_storage_account" "sa_lab" {
  name                     = "labsa${random_string.sa_suffix.result}"
  resource_group_name      = azurerm_resource_group.rg_lab.name
  location                 = azurerm_resource_group.rg_lab.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
}

resource "azurerm_management_lock" "rg_block" {
  name       = "lab2-lock"
  scope      = azurerm_resource_group.rg_lab.id
  lock_level = "CanNotDelete"
  notes      = "Resource group deletion disabled."
}
