resource "azurerm_log_analytics_workspace" "this" {
  name                = var.log_analytics.name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = var.log_analytics.sku
  retention_in_days   = var.log_analytics.retention_in_days
  daily_quota_gb      = var.log_analytics.daily_quota_gb
  tags                = var.tags
}

resource "azurerm_monitor_action_group" "this" {
  name                = var.action_group.name
  location            = var.location
  resource_group_name = var.resource_group_name
  short_name          = var.action_group.short_name
  tags                = var.tags

  dynamic "email_receiver" {
    for_each = var.action_group.email_receivers

    content {
      name          = email_receiver.value.name
      email_address = email_receiver.value.email_address
    }
  }
}

# Keys must be static because resource IDs may be unknown until apply.
resource "azurerm_monitor_diagnostic_setting" "this" {
  for_each = var.diagnostic_settings

  name                       = each.value.name
  target_resource_id         = each.value.target_resource_id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this.id

  dynamic "enabled_log" {
    for_each = toset(each.value.log_category_groups)

    content {
      category_group = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = toset(each.value.metric_categories)

    content {
      category = enabled_metric.value
    }
  }
}

resource "azurerm_monitor_metric_alert" "this" {
  for_each = var.metric_alerts

  name                = each.value.name
  resource_group_name = var.resource_group_name
  description         = each.value.description
  scopes              = each.value.scopes
  severity            = each.value.severity
  frequency           = each.value.frequency
  window_size         = each.value.window_size
  tags                = var.tags

  criteria {
    metric_namespace = each.value.criteria.metric_namespace
    metric_name      = each.value.criteria.metric_name
    aggregation      = each.value.criteria.aggregation
    operator         = each.value.criteria.operator
    threshold        = each.value.criteria.threshold
  }

  action {
    action_group_id = azurerm_monitor_action_group.this.id
  }
}
