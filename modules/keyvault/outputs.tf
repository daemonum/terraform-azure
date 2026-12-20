# Identifiers, names and URIs exposed for callers and other modules.
output "key_vault_id" {
  description = "Resource ID of the Key Vault."
  value       = azurerm_key_vault.this.id
}

output "key_vault_name" {
  description = "Name of the Key Vault."
  value       = azurerm_key_vault.this.name
}

output "key_vault_uri" {
  description = "Vault URI of the Key Vault."
  value       = azurerm_key_vault.this.vault_uri
}

output "private_endpoint_id" {
  description = "Resource ID of the Key Vault private endpoint, or null when disabled."
  value       = one(azurerm_private_endpoint.this[*].id)
}

output "private_dns_zone_id" {
  description = "Resource ID of the Key Vault private DNS zone, or null when disabled."
  value       = one(azurerm_private_dns_zone.this[*].id)
}
