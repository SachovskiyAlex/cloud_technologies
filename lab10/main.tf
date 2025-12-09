terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~>3.1"
    }
  }
}

provider "azurerm" {
  features {}
}

resource "random_password" "vm_pass" {
  length           = 18
  special          = true
  override_special = "!@#$%&"
}

output "vm_admin_password" {
  value     = random_password.vm_pass.result
  sensitive = true
}

# ---------------------------
# RESOURCE GROUP
# ---------------------------
resource "azurerm_resource_group" "rg" {
  name     = "lab10-rg-san"
  location = "South Africa North"
}

# ---------------------------
# NETWORK
# ---------------------------
resource "azurerm_virtual_network" "vnet" {
  name                = "lab10-vnet"
  address_space       = ["10.50.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_subnet" "subnet" {
  name                 = "lab10-subnet"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.50.1.0/24"]
}

resource "azurerm_network_interface" "nic" {
  name                = "lab10-nic"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "ipconfig"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
  }
}

# ---------------------------
# VIRTUAL MACHINE
# ---------------------------
resource "azurerm_linux_virtual_machine" "vm" {
  name                = "lab10vm"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  size                = "Standard_D2s_v3"
  zone                = "1"

  admin_username                  = "localadmin"
  admin_password                  = random_password.vm_pass.result
  disable_password_authentication = false

  network_interface_ids = [
    azurerm_network_interface.nic.id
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

# ---------------------------
# RECOVERY SERVICES VAULT
# ---------------------------
resource "azurerm_recovery_services_vault" "vault" {
  name                = "lab10vaultsan"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "Standard"
  soft_delete_enabled = true
  storage_mode_type   = "GeoRedundant"
}

# ---------------------------
# BACKUP POLICY
# ---------------------------
resource "azurerm_backup_policy_vm" "policy" {
  name                = "lab10-policy"
  resource_group_name = azurerm_resource_group.rg.name
  recovery_vault_name = azurerm_recovery_services_vault.vault.name
  timezone            = "UTC"

  backup {
    frequency = "Daily"
    time      = "21:00"
  }

  retention_daily {
    count = 10
  }

  instant_restore_retention_days = 2
}

# ---------------------------
# ENABLE BACKUP FOR THE VM
# ---------------------------
resource "azurerm_backup_protected_vm" "backup" {
  resource_group_name = azurerm_resource_group.rg.name
  recovery_vault_name = azurerm_recovery_services_vault.vault.name
  source_vm_id        = azurerm_linux_virtual_machine.vm.id
  backup_policy_id    = azurerm_backup_policy_vm.policy.id
}

# ---------------------------
# STORAGE FOR DIAGNOSTICS
# ---------------------------
resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

resource "azurerm_storage_account" "diag" {
  name                     = "diagsan${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = azurerm_resource_group.rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
}

resource "azurerm_monitor_diagnostic_setting" "diag_settings" {
  name               = "vaultdiag"
  target_resource_id = azurerm_recovery_services_vault.vault.id
  storage_account_id = azurerm_storage_account.diag.id

  enabled_log {
    category = "AzureBackupReport"
  }

  enabled_log {
    category = "AddonAzureBackupJobs"
  }

  enabled_log {
    category = "AddonAzureBackupAlerts"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
