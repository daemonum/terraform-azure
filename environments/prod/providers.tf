provider "azurerm" {
  features {}

  # Authenticate with ARM_* environment variables; CI adds ARM_USE_OIDC.
  storage_use_azuread = true
}
