# Monitoring module

Creates a Log Analytics workspace, an email action group, caller-defined diagnostic settings and caller-defined metric alerts. Every metric alert sends to the module's action group, and map keys must be static because resource IDs may be unknown until apply.

```hcl
module "monitoring" {
  source = "./modules/monitoring"

  location            = "westus"
  resource_group_name = "rg-daemonum-dev-wus"
  tags                = { environment = "dev" }

  log_analytics = {
    name = "law-daemonum-dev-wus"
  }

  action_group = {
    name       = "ag-daemonum-dev-wus"
    short_name = "daemonum-dev"
    email_receivers = [
      {
        name          = "ops"
        email_address = "ops@daemonum.dev"
      },
    ]
  }

  diagnostic_settings = {
    aks = {
      name               = "diag-daemonum-dev-wus-aks"
      target_resource_id = module.aks.cluster_id
    }
  }

  metric_alerts = {
    aks_cpu = {
      name        = "alert-daemonum-dev-wus-aks-cpu"
      description = "AKS node CPU usage is above 80%."
      scopes      = [module.aks.cluster_id]
      criteria = {
        metric_namespace = "Microsoft.ContainerService/managedClusters"
        metric_name      = "node_cpu_usage_percentage"
        aggregation      = "Average"
        operator         = "GreaterThan"
        threshold        = 80
      }
    }
  }
}
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.17.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 5.16.0, < 6.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | >= 5.16.0, < 6.0.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_log_analytics_workspace.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/log_analytics_workspace) | resource |
| [azurerm_monitor_action_group.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_action_group) | resource |
| [azurerm_monitor_diagnostic_setting.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_monitor_metric_alert.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_metric_alert) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_action_group"></a> [action\_group](#input\_action\_group) | Monitor action group settings. | <pre>object({<br/>    name       = string<br/>    short_name = string<br/>    email_receivers = list(object({<br/>      name          = string<br/>      email_address = string<br/>    }))<br/>  })</pre> | n/a | yes |
| <a name="input_location"></a> [location](#input\_location) | Azure region for monitoring resources. | `string` | n/a | yes |
| <a name="input_log_analytics"></a> [log\_analytics](#input\_log\_analytics) | Log Analytics workspace settings. | <pre>object({<br/>    name              = string<br/>    sku               = optional(string, "PerGB2018")<br/>    retention_in_days = optional(number, 30)<br/>    daily_quota_gb    = optional(number, 1)<br/>  })</pre> | n/a | yes |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Resource group for monitoring resources. | `string` | n/a | yes |
| <a name="input_diagnostic_settings"></a> [diagnostic\_settings](#input\_diagnostic\_settings) | Map of static keys to diagnostic settings; keys must be static because resource IDs may be unknown until apply. | <pre>map(object({<br/>    name                = string<br/>    target_resource_id  = string<br/>    log_category_groups = optional(list(string), ["allLogs"])<br/>    metric_categories   = optional(list(string), ["AllMetrics"])<br/>  }))</pre> | `{}` | no |
| <a name="input_metric_alerts"></a> [metric\_alerts](#input\_metric\_alerts) | Map of static keys to metric alerts; every alert sends to the action group. | <pre>map(object({<br/>    name        = string<br/>    description = optional(string, "")<br/>    scopes      = list(string)<br/>    severity    = optional(number, 2)<br/>    frequency   = optional(string, "PT5M")<br/>    window_size = optional(string, "PT15M")<br/>    criteria = object({<br/>      metric_namespace = string<br/>      metric_name      = string<br/>      aggregation      = string<br/>      operator         = string<br/>      threshold        = number<br/>    })<br/>  }))</pre> | `{}` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to supported resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_action_group_id"></a> [action\_group\_id](#output\_action\_group\_id) | Monitor action group ID. |
| <a name="output_diagnostic_setting_ids"></a> [diagnostic\_setting\_ids](#output\_diagnostic\_setting\_ids) | Map of diagnostic setting keys to setting IDs. |
| <a name="output_log_analytics_workspace_id"></a> [log\_analytics\_workspace\_id](#output\_log\_analytics\_workspace\_id) | Log Analytics workspace ID. |
| <a name="output_log_analytics_workspace_name"></a> [log\_analytics\_workspace\_name](#output\_log\_analytics\_workspace\_name) | Log Analytics workspace name. |
| <a name="output_metric_alert_ids"></a> [metric\_alert\_ids](#output\_metric\_alert\_ids) | Map of metric alert keys to alert IDs. |
<!-- END_TF_DOCS -->
