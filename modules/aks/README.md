# AKS module

Creates a cost-aware AKS cluster with a system-assigned managed identity, Microsoft Entra Azure RBAC, local accounts disabled, Azure CNI overlay networking powered by Cilium, monitoring to an existing Log Analytics workspace, Key Vault secrets provider secret rotation, and the role assignments the cluster needs.

## Resources

- `azurerm_kubernetes_cluster` (Free or Standard tier, system-assigned identity, Microsoft Entra RBAC, local accounts disabled, OIDC and workload identity, Azure Policy, patch automatic upgrades and `NodeImage` node OS upgrades)
- `azurerm_role_assignment` (Network Contributor on the node subnet for the cluster identity; Azure Kubernetes Service RBAC Cluster Admin on the cluster for each configured principal)

The system node pool is named `system`, uses `vnet_subnet_id` on the caller's subnet, has a configurable VM size, node count, zones and OS disk size, `max_pods = 110`, and an upgrade `max_surge` of `10%`.

Networking uses `network_plugin = "azure"`, `network_plugin_mode = "overlay"`, `network_data_plane = "cilium"`, `network_policy = "cilium"`, a Standard load balancer, and the configured pod CIDR, service CIDR and DNS service IP. `api_server_access_profile` is only created when `api_server_authorized_ip_ranges` is non-empty.

## Inputs

- `name` (string, 1-63 letters, numbers and hyphens, starts and ends with a letter or number)
- `location` (string)
- `resource_group_name` (string)
- `dns_prefix` (string, 1-54 lowercase letters, digits and hyphens, starts and ends with a letter or digit)
- `kubernetes_version` (string, default `null` for the AKS default version)
- `sku_tier` (string, `Free` or `Standard`, default `Free`)
- `tenant_id` (string, GUID)
- `node_subnet_id` (string, existing subnet resource ID)
- `system_node_vm_size` (string, default `Standard_D2as_v5`)
- `system_node_count` (number, 1-10, default `1`)
- `system_node_zones` (list of unique strings from `1`, `2`, `3`, default `[]`)
- `system_node_os_disk_size_gb` (number, 30-2048, default `30`)
- `pod_cidr` (valid CIDR block, default `192.168.0.0/16`)
- `service_cidr` (valid CIDR block, default `172.16.0.0/16`)
- `dns_service_ip` (valid IPv4 address inside `service_cidr`, default `172.16.0.10`)
- `api_server_authorized_ip_ranges` (list of valid CIDR blocks, default `[]`)
- `log_analytics_workspace_id` (string, non-empty workspace resource ID)
- `admin_group_object_ids` (list of GUIDs, default `[]`)
- `cluster_admin_principal_ids` (list of GUIDs, default `[]`)
- `tags` (map of string, default `{}`)

## Outputs

- `cluster_id`
- `cluster_name`
- `oidc_issuer_url`
- `kubelet_identity_object_id`
- `key_vault_secrets_provider_identity_object_id`
- `node_resource_group`

## Example usage

```hcl
module "aks" {
  source = "./modules/aks"

  name                           = "aks-prod"
  location                       = "eastus"
  resource_group_name            = "rg-aks-prod"
  dns_prefix                     = "aks-prod"
  tenant_id                      = data.azurerm_client_config.current.tenant_id
  node_subnet_id                 = module.network.aks_nodes_subnet_id
  log_analytics_workspace_id     = module.monitoring.log_analytics_workspace_id
  admin_group_object_ids         = ["00000000-0000-0000-0000-000000000001"]
  cluster_admin_principal_ids    = ["00000000-0000-0000-0000-000000000002"]
  api_server_authorized_ip_ranges = ["203.0.113.0/24"]
  tags                           = { environment = "prod" }
}
```
