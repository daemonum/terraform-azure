output "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID."
  value       = azurerm_log_analytics_workspace.this.id
}

output "log_analytics_workspace_name" {
  description = "Log Analytics workspace name."
  value       = azurerm_log_analytics_workspace.this.name
}

output "action_group_id" {
  description = "Monitor action group ID."
  value       = azurerm_monitor_action_group.this.id
}

output "diagnostic_setting_ids" {
  description = "Map of diagnostic setting keys to setting IDs."
  value       = { for key, setting in azurerm_monitor_diagnostic_setting.this : key => setting.id }
}

output "metric_alert_ids" {
  description = "Map of metric alert keys to alert IDs."
  value       = { for key, alert in azurerm_monitor_metric_alert.this : key => alert.id }
}
