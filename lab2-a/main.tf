terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>3.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~>2.0"
    }
  }
}

provider "azurerm" {
  features {}
}

provider "azuread" {}

resource "azurerm_management_group" "mg_lab" {
  display_name = "lab-mg01"
  name         = "lab-mg01"
}

data "azuread_group" "support_team" {
  display_name = "IT Lab Administrators"
}

resource "azurerm_role_assignment" "assign_vm_role" {
  scope                = azurerm_management_group.mg_lab.id
  role_definition_name = "Virtual Machine Contributor"
  principal_id         = data.azuread_group.support_team.object_id
}

data "azurerm_role_definition" "sr_base" {
  name = "Support Request Contributor"
}

resource "azurerm_role_definition" "sr_custom" {
  name        = "Custom-SR-Lab"
  scope       = azurerm_management_group.mg_lab.id
  description = "Custom support request contributor role."

  permissions {
    actions     = data.azurerm_role_definition.sr_base.permissions[0].actions
    not_actions = ["Microsoft.Support/register/action"]
  }

  assignable_scopes = [azurerm_management_group.mg_lab.id]
}
