terraform {
  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.47.0"
    }
  }
}

provider "azuread" {}

resource "azuread_user" "internal_user" {
  display_name         = "az104-user1"
  mail_nickname        = "az104-user1"
  user_principal_name  = "az104-user1@Sachovskiy139outlook.onmicrosoft.com"

  password             = "Pwd2334@a!" 
  force_password_change = false

  account_enabled      = true
  job_title            = "IT Lab Administrator"
  department           = "IT"
  usage_location       = "US"
}


resource "azuread_invitation" "external_user_invite" {
  user_email_address = "oleksandr.sachovskyi.22@pnu.edu.ua"
  redirect_url       = "https://portal.azure.com"

  message {
    body = "Welcome to Azure and our group project"
  }
}



data "azuread_client_config" "current" {}

resource "azuread_group" "it_lab_admins" {
  display_name     = "IT Lab Administrators"
  description      = "Administrators that manage the IT lab"
  security_enabled = true
  mail_enabled     = false
  owners           = [data.azuread_client_config.current.object_id]
}

resource "azuread_group_member" "internal_member" {
  group_object_id  = azuread_group.it_lab_admins.object_id
  member_object_id = azuread_user.internal_user.object_id
}

resource "azuread_group_member" "guest_member" {
  group_object_id  = azuread_group.it_lab_admins.object_id
  member_object_id = azuread_invitation.external_user_invite.user_id
}