# Monitoring module

Creates a Log Analytics workspace, a monitor action group with one email receiver, diagnostic settings for existing Azure resources, and an optional AKS node CPU metric alert.

## Resources

- `azurerm_log_analytics_workspace` (SKU `PerGB2018`, retention and daily ingestion quota)
- `azurerm_monitor_action_group` (one email receiver)
- `azurerm_monitor_diagnostic_setting` (one per entry in `diagnostic_targets`; sends the `allLogs` category group and `AllMetrics` to the workspace)
- `azurerm_monitor_metric_alert` (optional AKS node CPU alert, `Microsoft.ContainerService/managedClusters` metric `node_cpu_usage_percentage`)

## Inputs

- `name_prefix` (string, 3-24 lowercase letters, digits, hyphens)
- `location` (string)
- `resource_group_name` (string)
- `retention_in_days` (number, 30-730, default `30`)
- `daily_quota_gb` (number, greater than 0 or -1 for unlimited, default `1`)
- `alert_email` (string, valid email address; no default)
- `diagnostic_targets` (map of static friendly name to Azure resource ID, default `{}`; keys must be static strings because the resource ID values may be unknown until apply)
- `enable_aks_cpu_alert` (bool, default `false`)
- `aks_cluster_id` (string, default `null`; required when `enable_aks_cpu_alert` is `true`)
- `aks_cpu_alert_threshold` (number, 1-100, default `80`)
- `tags` (map of string, default `{}`)

## Outputs

- `log_analytics_workspace_id`
- `log_analytics_workspace_name`
- `action_group_id`
- `diagnostic_setting_ids` (map of diagnostic target key to diagnostic setting ID)
- `aks_cpu_alert_id` (null when the alert is disabled)

## Example usage

```hcl
module "monitoring" {
  source = "./modules/monitoring"

  name_prefix          = "aks-prod"
  location             = "eastus"
  resource_group_name  = "rg-aks-prod"
  alert_email          = "ops@example.com"
  enable_aks_cpu_alert = true
  aks_cluster_id       = module.aks.cluster_id
  diagnostic_targets = {
    aks = module.aks.cluster_id
  }
  tags = { environment = "prod" }
}
```
