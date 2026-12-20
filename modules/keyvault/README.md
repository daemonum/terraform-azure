# Key Vault module

Creates an Azure Key Vault in RBAC authorization mode with a deny-by-default firewall and an optional private endpoint, private DNS zone and virtual network link.

Data-plane access is granted with Azure role assignments (for example `Key Vault Secrets User`) created by the caller, not with access policies. Diagnostics are wired by passing the vault ID to the monitoring module through `diagnostic_targets`.

## Resources

- `azurerm_key_vault` (RBAC authorization, soft-delete retention, purge protection, public network access and firewall ACLs)
- `azurerm_private_dns_zone` (optional, `privatelink.vaultcore.azure.net`)
- `azurerm_private_dns_zone_virtual_network_link` (optional, registration disabled)
- `azurerm_private_endpoint` (optional, `vault` subresource with a `private_dns_zone_group`)

## Inputs

- `name` (string, 3-24 letters, digits and hyphens, starts with a letter, no consecutive hyphens, does not end with a hyphen; must be globally unique)
- `location` (string)
- `resource_group_name` (string)
- `tenant_id` (string, GUID; no default)
- `sku_name` (string, `standard` or `premium`, default `standard`)
- `soft_delete_retention_days` (number, 7-90, default `7`)
- `purge_protection_enabled` (bool, default `true`; development environments may set `false` so destroy and recreate is not blocked)
- `public_network_access_enabled` (bool, default `false`)
- `allowed_ip_ranges` (list of CIDR blocks, default `[]`)
- `enable_private_endpoint` (bool, default `false`)
- `private_endpoint_subnet_id` (string, default `null`; required when `enable_private_endpoint` is `true`)
- `virtual_network_id` (string, default `null`; required when `enable_private_endpoint` is `true`)
- `tags` (map of string, default `{}`)

## Outputs

- `key_vault_id`
- `key_vault_name`
- `key_vault_uri`
- `private_endpoint_id` (null when the private endpoint is disabled)
- `private_dns_zone_id` (null when the private endpoint is disabled)

## Example usage

```hcl
module "keyvault" {
  source = "./modules/keyvault"

  name                        = "kv-aks-prod-001"
  location                    = "eastus"
  resource_group_name         = "rg-aks-prod"
  tenant_id                   = data.azurerm_client_config.current.tenant_id
  enable_private_endpoint     = true
  private_endpoint_subnet_id  = module.network.private_endpoints_subnet_id
  virtual_network_id          = module.network.vnet_id
  allowed_ip_ranges           = ["203.0.113.10/32"]
  tags                        = { environment = "prod" }
}

module "monitoring" {
  source = "./modules/monitoring"
  # ...
  diagnostic_targets = {
    keyvault = module.keyvault.key_vault_id
  }
}

resource "azurerm_role_assignment" "secrets_user" {
  scope                = module.keyvault.key_vault_id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = var.workload_principal_id
}
```
