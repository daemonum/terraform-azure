provider "azurerm" {
  features {
    key_vault {
      # Dev has purge protection off, so destroy purges the vault; prod purge protection blocks purge until retention ends.
      purge_soft_delete_on_destroy = true
    }
  }

  # Authenticate with ARM_* environment variables; CI adds ARM_USE_OIDC.
  storage_use_azuread = true
}
