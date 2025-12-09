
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

resource "azurerm_resource_group" "lab" {
  name     = "rg-lab5-demo"
  location = var.location
}

# ----------------------
# Task 1 – Core VNet
# ----------------------
resource "azurerm_virtual_network" "core" {
  name                = "CoreNetDemo"
  address_space       = ["10.20.0.0/16"]
  location            = var.location
  resource_group_name = azurerm_resource_group.lab.name
}

resource "azurerm_subnet" "core_subnet" {
  name                 = "CoreSubnet"
  resource_group_name  = azurerm_resource_group.lab.name
  virtual_network_name = azurerm_virtual_network.core.name
  address_prefixes     = ["10.20.1.0/24"]
}

resource "azurerm_network_interface" "core_nic" {
  name                = "corevm-nic"
  location            = var.location
  resource_group_name = azurerm_resource_group.lab.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.core_subnet.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_windows_virtual_machine" "core_vm" {
  name                = "CoreVMdemo"
  resource_group_name = azurerm_resource_group.lab.name
  location            = var.location
  size                = "Standard_D2s_v3"
  admin_username      = "localadmin"
  admin_password      = var.admin_password

  network_interface_ids = [
    azurerm_network_interface.core_nic.id
  ]

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2019-Datacenter"
    version   = "latest"
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }
}

# ----------------------
# Task 2 – Manufacturing VNet
# ----------------------
resource "azurerm_virtual_network" "mfg" {
  name                = "FactoryNetDemo"
  address_space       = ["172.31.0.0/16"]
  location            = var.location
  resource_group_name = azurerm_resource_group.lab.name
}

resource "azurerm_subnet" "mfg_subnet" {
  name                 = "FactorySubnet"
  resource_group_name  = azurerm_resource_group.lab.name
  virtual_network_name = azurerm_virtual_network.mfg.name
  address_prefixes     = ["172.31.1.0/24"]
}

resource "azurerm_network_interface" "mfg_nic" {
  name                = "factoryvm-nic"
  location            = var.location
  resource_group_name = azurerm_resource_group.lab.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.mfg_subnet.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_windows_virtual_machine" "factory_vm" {
  name                = "FactoryVMdemo"
  resource_group_name = azurerm_resource_group.lab.name
  location            = var.location
  size                = "Standard_D2s_v3"
  admin_username      = "localadmin"
  admin_password      = var.admin_password

  network_interface_ids = [
    azurerm_network_interface.mfg_nic.id
  ]

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2019-Datacenter"
    version   = "latest"
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }
}

# ----------------------
# Task 3 – ASG + NSG
# ----------------------
resource "azurerm_application_security_group" "asg" {
  name                = "AppSecGroupDemo"
  location            = var.location
  resource_group_name = azurerm_resource_group.lab.name
}

resource "azurerm_network_security_group" "nsg" {
  name                = "DemoNSG"
  location            = var.location
  resource_group_name = azurerm_resource_group.lab.name
}

resource "azurerm_network_security_rule" "rule_http" {
  name                        = "AllowHTTP"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "80"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  network_security_group_name = azurerm_network_security_group.nsg.name
  resource_group_name         = azurerm_resource_group.lab.name
}
