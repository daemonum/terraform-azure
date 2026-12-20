# Monitoring module

Creates a Log Analytics workspace, an email action group, diagnostic settings for the given resources and an optional AKS node CPU alert. Keys in `diagnostic_targets` must be static because resource IDs may be unknown until apply.

```hcl
module "monitoring" {
  source = "./modules/monitoring"

  name_prefix         = "daemonum-dev-wus"
  location            = "westus"
  resource_group_name = "rg-daemonum-dev-wus"
  alert_email         = "ops@daemonum.dev"
  diagnostic_targets  = { aks = module.aks.cluster_id }
  tags                = { environment = "dev" }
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
| [azurerm_monitor_metric_alert.aks_cpu](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_metric_alert) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_alert_email"></a> [alert\_email](#input\_alert\_email) | Email address for action group alerts. | `string` | n/a | yes |
| <a name="input_location"></a> [location](#input\_location) | Azure region for monitoring resources. | `string` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Prefix for resource names. | `string` | n/a | yes |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Resource group for monitoring resources. | `string` | n/a | yes |
| <a name="input_aks_cluster_id"></a> [aks\_cluster\_id](#input\_aks\_cluster\_id) | AKS cluster ID for the CPU alert; required when enable\_aks\_cpu\_alert is true. | `string` | `null` | no |
| <a name="input_aks_cpu_alert_threshold"></a> [aks\_cpu\_alert\_threshold](#input\_aks\_cpu\_alert\_threshold) | Average AKS node CPU percentage that triggers the alert. | `number` | `80` | no |
| <a name="input_daily_quota_gb"></a> [daily\_quota\_gb](#input\_daily\_quota\_gb) | Daily ingestion quota in GB; set -1 for unlimited. | `number` | `1` | no |
| <a name="input_diagnostic_targets"></a> [diagnostic\_targets](#input\_diagnostic\_targets) | Map of static keys to resource IDs that send diagnostics here; keys must be static because resource IDs may be unknown until apply. | `map(string)` | `{}` | no |
| <a name="input_enable_aks_cpu_alert"></a> [enable\_aks\_cpu\_alert](#input\_enable\_aks\_cpu\_alert) | Create the AKS node CPU alert; requires aks\_cluster\_id. | `bool` | `false` | no |
| <a name="input_retention_in_days"></a> [retention\_in\_days](#input\_retention\_in\_days) | Workspace retention in days (30-730). | `number` | `30` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to supported resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_action_group_id"></a> [action\_group\_id](#output\_action\_group\_id) | Monitor action group ID. |
| <a name="output_aks_cpu_alert_id"></a> [aks\_cpu\_alert\_id](#output\_aks\_cpu\_alert\_id) | AKS CPU alert ID, or null when disabled. |
| <a name="output_diagnostic_setting_ids"></a> [diagnostic\_setting\_ids](#output\_diagnostic\_setting\_ids) | Map of diagnostic target keys to setting IDs. |
| <a name="output_log_analytics_workspace_id"></a> [log\_analytics\_workspace\_id](#output\_log\_analytics\_workspace\_id) | Log Analytics workspace ID. |
| <a name="output_log_analytics_workspace_name"></a> [log\_analytics\_workspace\_name](#output\_log\_analytics\_workspace\_name) | Log Analytics workspace name. |
<!-- END_TF_DOCS -->
