output "resource_group_name" {
  description = "Environment resource group name."
  value       = azurerm_resource_group.this.name
}

output "vnet_id" {
  description = "Virtual network ID."
  value       = module.network.vnet_id
}

output "key_vault_id" {
  description = "Key Vault ID."
  value       = module.keyvault.key_vault_id
}

output "key_vault_uri" {
  description = "Key Vault URI."
  value       = module.keyvault.key_vault_uri
}

output "aks_cluster_id" {
  description = "AKS cluster ID."
  value       = module.aks.cluster_id
}

output "aks_oidc_issuer_url" {
  description = "AKS OIDC issuer URL for workload identity federation."
  value       = module.aks.oidc_issuer_url
}

output "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID."
  value       = module.monitoring.log_analytics_workspace_id
}
