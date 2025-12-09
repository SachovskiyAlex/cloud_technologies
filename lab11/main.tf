terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>3.0"
    }
  }
}

provider "azurerm" {
  features {}
}

data "azurerm_subscription" "current" {}

# === Resource Group ===
resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location
}

# === Virtual Network & Subnet ===
resource "azurerm_virtual_network" "vnet" {
  name                = "net-monitoring-lab11"
  address_space       = ["10.11.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_subnet" "subnet" {
  name                 = "subnet-main"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.11.0.0/24"]
}

# === Public IP for VM ===
resource "azurerm_public_ip" "vm_pip" {
  name                = "pip-monitoring-vm01"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# === NIC for VM ===
resource "azurerm_network_interface" "vm_nic" {
  name                = "nic-monitoring-vm01"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "ipconfig-main"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vm_pip.id
  }
}

# === Linux VM ===
resource "azurerm_linux_virtual_machine" "vm" {
  name                = "vm-monitoring-01"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  size                = "Standard_D2s_v3"

  admin_username                   = "localadmin"
  admin_password                   = var.admin_password
  disable_password_authentication  = false

  network_interface_ids = [
    azurerm_network_interface.vm_nic.id
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }
}

# === Log Analytics Workspace ===
resource "azurerm_log_analytics_workspace" "workspace" {
  name                = "la-monitoring-lab11"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
}
# === Action Group
resource "azurerm_monitor_action_group" "ops_group" {
  name                = "ag-operations-monitoring"
  resource_group_name = azurerm_resource_group.rg.name
  short_name          = "OpsMon"

  email_receiver {
    name          = "vm-delete-recipient"
    email_address = var.admin_email
  }
}

# === Activity Log Alert ===  
resource "azurerm_monitor_activity_log_alert" "vm_delete_alert" {
  name                = "alert-vm-deleted"
  resource_group_name = azurerm_resource_group.rg.name
  scopes              = [data.azurerm_subscription.current.id]
  description         = "Alert when any virtual machine is deleted in the subscription."

  criteria {
    operation_name = "Microsoft.Compute/virtualMachines/delete"
    category       = "Administrative"
  }

  action {
    action_group_id = azurerm_monitor_action_group.ops_group.id
  }
}

# === Alert Processing Rule ===
resource "azurerm_monitor_alert_processing_rule_suppression" "maintenance_suppression" {
  name                = "apr-planned-maintenance"
  resource_group_name = azurerm_resource_group.rg.name
  scopes              = [azurerm_resource_group.rg.id]
  description         = "Suppress alerts during planned maintenance window."

  schedule {
    effective_from = formatdate("YYYY-MM-DD'T'22:00:00", timestamp())
    effective_until = formatdate("YYYY-MM-DD'T'07:00:00", timeadd(timestamp(), "24h"))
    time_zone       = var.local_timezone
  }
}
