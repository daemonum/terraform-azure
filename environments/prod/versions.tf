terraform {
  required_version = ">= 1.17.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.16.0, < 6.0.0"
    }
  }

  backend "azurerm" {
    resource_group_name  = "rg-daemonum-tfstate-wus"
    storage_account_name = "stdaemonumtfstate"
    container_name       = "tfstate"
    key                  = "prod.terraform.tfstate"
    use_azuread_auth     = true
  }
}
