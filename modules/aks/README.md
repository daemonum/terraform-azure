# AKS module

Creates an AKS cluster with Microsoft Entra Azure RBAC, local accounts disabled, OIDC issuer, workload identity and Cilium overlay networking. The cluster identity, default node pool, network ranges, cluster settings and optional Log Analytics monitoring are supplied by the caller. The caller assigns the node subnet and cluster admin role assignments.

```hcl
module "aks" {
  source = "./modules/aks"

  name                = "aks-daemonum-dev-wus"
  location            = "westus"
  resource_group_name = "rg-daemonum-dev-wus"
  dns_prefix          = "daemonum-dev-wus-aks"
  tenant_id           = data.azurerm_client_config.current.tenant_id
  tags                = { environment = "dev" }

  identity = {}

  default_node_pool = {
    name           = "system"
    vnet_subnet_id = module.network.subnet_ids["aks_nodes"]
  }

  network = {}

  settings = {
    kubernetes_version              = "1.33"
    admin_group_object_ids          = [data.azuread_group.aks_admins.object_id]
    api_server_authorized_ip_ranges = ["203.0.113.0/24"]
  }

  monitoring = {
    enabled                    = true
    log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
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
| [azurerm_kubernetes_cluster.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/kubernetes_cluster) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_dns_prefix"></a> [dns\_prefix](#input\_dns\_prefix) | DNS prefix for the API server FQDN. | `string` | n/a | yes |
| <a name="input_identity"></a> [identity](#input\_identity) | Cluster managed identity settings; SystemAssigned or UserAssigned. | <pre>object({<br/>    type         = optional(string, "SystemAssigned")<br/>    identity_ids = optional(list(string), [])<br/>  })</pre> | n/a | yes |
| <a name="input_location"></a> [location](#input\_location) | Azure region for the cluster. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | AKS cluster name (1-63 letters, digits or hyphens). | `string` | n/a | yes |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Resource group for the cluster. | `string` | n/a | yes |
| <a name="input_tenant_id"></a> [tenant\_id](#input\_tenant\_id) | Microsoft Entra tenant ID. | `string` | n/a | yes |
| <a name="input_default_node_pool"></a> [default\_node\_pool](#input\_default\_node\_pool) | Settings for the system node pool. | <pre>object({<br/>    name            = optional(string, "system")<br/>    vm_size         = optional(string, "Standard_D2as_v5")<br/>    node_count      = optional(number, 1)<br/>    zones           = optional(list(string), [])<br/>    os_disk_size_gb = optional(number, 30)<br/>    max_pods        = optional(number, 110)<br/>    vnet_subnet_id  = string<br/>    max_surge       = optional(string, "10%")<br/>  })</pre> | <pre>{<br/>  "max_pods": 110,<br/>  "max_surge": "10%",<br/>  "name": "system",<br/>  "node_count": 1,<br/>  "os_disk_size_gb": 30,<br/>  "vm_size": "Standard_D2as_v5",<br/>  "vnet_subnet_id": "",<br/>  "zones": []<br/>}</pre> | no |
| <a name="input_monitoring"></a> [monitoring](#input\_monitoring) | Optional Azure Monitor integration for the cluster. | <pre>object({<br/>    enabled                    = optional(bool, false)<br/>    log_analytics_workspace_id = optional(string, null)<br/>  })</pre> | <pre>{<br/>  "enabled": false,<br/>  "log_analytics_workspace_id": null<br/>}</pre> | no |
| <a name="input_network"></a> [network](#input\_network) | Overlay network settings for the cluster. | <pre>object({<br/>    pod_cidr       = optional(string, "192.168.0.0/16")<br/>    service_cidr   = optional(string, "172.16.0.0/16")<br/>    dns_service_ip = optional(string, "172.16.0.10")<br/>  })</pre> | <pre>{<br/>  "dns_service_ip": "172.16.0.10",<br/>  "pod_cidr": "192.168.0.0/16",<br/>  "service_cidr": "172.16.0.0/16"<br/>}</pre> | no |
| <a name="input_settings"></a> [settings](#input\_settings) | Cluster behaviour settings. | <pre>object({<br/>    kubernetes_version              = optional(string, null)<br/>    sku_tier                        = optional(string, "Free")<br/>    automatic_upgrade_channel       = optional(string, "patch")<br/>    node_os_upgrade_channel         = optional(string, "NodeImage")<br/>    azure_policy_enabled            = optional(bool, true)<br/>    admin_group_object_ids          = optional(list(string), [])<br/>    api_server_authorized_ip_ranges = optional(list(string), [])<br/>    secret_rotation_enabled         = optional(bool, true)<br/>  })</pre> | <pre>{<br/>  "admin_group_object_ids": [],<br/>  "api_server_authorized_ip_ranges": [],<br/>  "automatic_upgrade_channel": "patch",<br/>  "azure_policy_enabled": true,<br/>  "kubernetes_version": null,<br/>  "node_os_upgrade_channel": "NodeImage",<br/>  "secret_rotation_enabled": true,<br/>  "sku_tier": "Free"<br/>}</pre> | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to supported resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_cluster_id"></a> [cluster\_id](#output\_cluster\_id) | AKS cluster ID. |
| <a name="output_cluster_identity_principal_id"></a> [cluster\_identity\_principal\_id](#output\_cluster\_identity\_principal\_id) | Cluster system-assigned identity principal ID, or null for a user-assigned identity. |
| <a name="output_cluster_name"></a> [cluster\_name](#output\_cluster\_name) | AKS cluster name. |
| <a name="output_key_vault_secrets_provider_identity_object_id"></a> [key\_vault\_secrets\_provider\_identity\_object\_id](#output\_key\_vault\_secrets\_provider\_identity\_object\_id) | Key Vault secrets provider identity object ID. |
| <a name="output_kubelet_identity_object_id"></a> [kubelet\_identity\_object\_id](#output\_kubelet\_identity\_object\_id) | Kubelet managed identity object ID. |
| <a name="output_node_resource_group"></a> [node\_resource\_group](#output\_node\_resource\_group) | Resource group holding the cluster nodes. |
| <a name="output_oidc_issuer_url"></a> [oidc\_issuer\_url](#output\_oidc\_issuer\_url) | OIDC issuer URL for workload identity federation. |
<!-- END_TF_DOCS -->
