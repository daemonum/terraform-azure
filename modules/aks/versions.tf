# Pin Terraform and provider versions for this reusable module.
# Modules must not configure providers; the root module owns provider settings.
terraform {
  required_version = ">= 1.17.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.16.0, < 6.0.0"
    }
  }
}
