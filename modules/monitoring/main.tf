# Log Analytics workspace that receives platform diagnostics and alert telemetry.
resource "azurerm_log_analytics_workspace" "this" {
  name                = "law-${var.name_prefix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = var.retention_in_days
  daily_quota_gb      = var.daily_quota_gb
  tags                = var.tags
}

# Action group with one email receiver for alert notifications.
resource "azurerm_monitor_action_group" "this" {
  name                = "ag-${var.name_prefix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  short_name          = substr(var.name_prefix, 0, 12)
  tags                = var.tags

  email_receiver {
    name          = "default"
    email_address = var.alert_email
  }
}

# Diagnostic settings send logs and all metrics from each target resource to the workspace.
resource "azurerm_monitor_diagnostic_setting" "this" {
  for_each = var.diagnostic_targets

  name                       = "diag-${var.name_prefix}-${each.key}"
  target_resource_id         = each.value
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this.id

  enabled_log {
    category_group = "allLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}

# AKS node CPU alert; the metric name comes from the AKS supported metrics list.
resource "azurerm_monitor_metric_alert" "aks_cpu" {
  count = var.enable_aks_cpu_alert ? 1 : 0

  name                = "alert-${var.name_prefix}-aks-cpu"
  resource_group_name = var.resource_group_name
  description         = "AKS node CPU usage is above ${var.aks_cpu_alert_threshold}%."
  scopes              = [var.aks_cluster_id]
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"
  tags                = var.tags

  criteria {
    metric_namespace = "Microsoft.ContainerService/managedClusters"
    metric_name      = "node_cpu_usage_percentage"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = var.aks_cpu_alert_threshold
  }

  action {
    action_group_id = azurerm_monitor_action_group.this.id
  }
}
