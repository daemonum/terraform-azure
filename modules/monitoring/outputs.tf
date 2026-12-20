# Identifiers and names exposed for callers and other modules.
output "log_analytics_workspace_id" {
  description = "Resource ID of the Log Analytics workspace."
  value       = azurerm_log_analytics_workspace.this.id
}

output "log_analytics_workspace_name" {
  description = "Name of the Log Analytics workspace."
  value       = azurerm_log_analytics_workspace.this.name
}

output "action_group_id" {
  description = "Resource ID of the monitor action group."
  value       = azurerm_monitor_action_group.this.id
}

output "diagnostic_setting_ids" {
  description = "Map of diagnostic target keys to the created diagnostic setting IDs."
  value       = { for key, setting in azurerm_monitor_diagnostic_setting.this : key => setting.id }
}

output "aks_cpu_alert_id" {
  description = "Resource ID of the AKS node CPU metric alert, or null when disabled."
  value       = one(azurerm_monitor_metric_alert.aks_cpu[*].id)
}
