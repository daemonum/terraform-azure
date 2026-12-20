# AKS module

Creates an AKS cluster with system-assigned identity, Microsoft Entra Azure RBAC, local accounts disabled, Cilium overlay networking and monitoring. The system node pool runs on a caller-supplied subnet, and the cluster identity gets Network Contributor on that subnet only.

```hcl
module "aks" {
  source = "./modules/aks"

  name                       = "daemonum-dev-wus-aks"
  location                   = "westus"
  resource_group_name        = "rg-daemonum-dev-wus"
  dns_prefix                 = "daemonum-dev-wus-aks"
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  node_subnet_id             = module.network.aks_nodes_subnet_id
  log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  tags                       = { environment = "dev" }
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
| [azurerm_role_assignment.cluster_admin](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.cluster_network_contributor](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_dns_prefix"></a> [dns\_prefix](#input\_dns\_prefix) | DNS prefix for the API server FQDN. | `string` | n/a | yes |
| <a name="input_location"></a> [location](#input\_location) | Azure region for the cluster. | `string` | n/a | yes |
| <a name="input_log_analytics_workspace_id"></a> [log\_analytics\_workspace\_id](#input\_log\_analytics\_workspace\_id) | Log Analytics workspace ID for monitoring. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | AKS cluster name (1-63 letters, digits or hyphens). | `string` | n/a | yes |
| <a name="input_node_subnet_id"></a> [node\_subnet\_id](#input\_node\_subnet\_id) | Existing subnet ID for the system node pool. | `string` | n/a | yes |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Resource group for the cluster. | `string` | n/a | yes |
| <a name="input_tenant_id"></a> [tenant\_id](#input\_tenant\_id) | Microsoft Entra tenant ID. | `string` | n/a | yes |
| <a name="input_admin_group_object_ids"></a> [admin\_group\_object\_ids](#input\_admin\_group\_object\_ids) | Microsoft Entra group IDs with cluster admin via Azure RBAC. | `list(string)` | `[]` | no |
| <a name="input_api_server_authorized_ip_ranges"></a> [api\_server\_authorized\_ip\_ranges](#input\_api\_server\_authorized\_ip\_ranges) | Allowed API server CIDR ranges; empty allows all. | `list(string)` | `[]` | no |
| <a name="input_cluster_admin_principal_ids"></a> [cluster\_admin\_principal\_ids](#input\_cluster\_admin\_principal\_ids) | Principal IDs granted AKS RBAC Cluster Admin. | `list(string)` | `[]` | no |
| <a name="input_dns_service_ip"></a> [dns\_service\_ip](#input\_dns\_service\_ip) | Kubernetes DNS service IP inside service\_cidr. | `string` | `"172.16.0.10"` | no |
| <a name="input_kubernetes_version"></a> [kubernetes\_version](#input\_kubernetes\_version) | Kubernetes version; null uses the AKS default. | `string` | `null` | no |
| <a name="input_pod_cidr"></a> [pod\_cidr](#input\_pod\_cidr) | Pod CIDR for overlay networking. | `string` | `"192.168.0.0/16"` | no |
| <a name="input_service_cidr"></a> [service\_cidr](#input\_service\_cidr) | Kubernetes service CIDR. | `string` | `"172.16.0.0/16"` | no |
| <a name="input_sku_tier"></a> [sku\_tier](#input\_sku\_tier) | Cluster SKU tier: Free or Standard. | `string` | `"Free"` | no |
| <a name="input_system_node_count"></a> [system\_node\_count](#input\_system\_node\_count) | System node pool node count (1-10). | `number` | `1` | no |
| <a name="input_system_node_os_disk_size_gb"></a> [system\_node\_os\_disk\_size\_gb](#input\_system\_node\_os\_disk\_size\_gb) | OS disk size in GB for system nodes. | `number` | `30` | no |
| <a name="input_system_node_vm_size"></a> [system\_node\_vm\_size](#input\_system\_node\_vm\_size) | VM size for the system node pool. | `string` | `"Standard_D2as_v5"` | no |
| <a name="input_system_node_zones"></a> [system\_node\_zones](#input\_system\_node\_zones) | Availability zones for the system node pool; empty lets AKS choose. | `list(string)` | `[]` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to supported resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_cluster_id"></a> [cluster\_id](#output\_cluster\_id) | AKS cluster ID. |
| <a name="output_cluster_name"></a> [cluster\_name](#output\_cluster\_name) | AKS cluster name. |
| <a name="output_key_vault_secrets_provider_identity_object_id"></a> [key\_vault\_secrets\_provider\_identity\_object\_id](#output\_key\_vault\_secrets\_provider\_identity\_object\_id) | Key Vault secrets provider identity object ID. |
| <a name="output_kubelet_identity_object_id"></a> [kubelet\_identity\_object\_id](#output\_kubelet\_identity\_object\_id) | Kubelet managed identity object ID. |
| <a name="output_node_resource_group"></a> [node\_resource\_group](#output\_node\_resource\_group) | Resource group holding the cluster nodes. |
| <a name="output_oidc_issuer_url"></a> [oidc\_issuer\_url](#output\_oidc\_issuer\_url) | OIDC issuer URL for workload identity federation. |
<!-- END_TF_DOCS -->
