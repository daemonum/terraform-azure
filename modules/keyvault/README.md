# Key Vault module

Creates a Key Vault with RBAC authorization, a deny-by-default firewall and an optional private endpoint. The caller creates the private DNS zone and its VNet link and grants data-plane access with role assignments. Purge protection defaults to true, so development environments may set it false to allow destroy and recreate.

```hcl
module "keyvault" {
  source = "./modules/keyvault"

  name                = "kv-daemonum-dev-wus"
  location            = "westus"
  resource_group_name = "rg-daemonum-dev-wus"
  tenant_id           = data.azurerm_client_config.current.tenant_id
  tags                = { environment = "dev" }

  settings = {
    purge_protection_enabled = false
  }

  private_endpoint = {
    name                            = "pe-daemonum-dev-wus"
    subnet_id                       = module.network.subnet_ids["private_endpoints"]
    private_service_connection_name = "psc-daemonum-dev-wus"
    private_dns_zone_ids            = [azurerm_private_dns_zone.vaultcore.id]
  }

  role_assignments = {
    admin = {
      role_definition_name = "Key Vault Administrator"
      principal_id         = data.azurerm_client_config.current.object_id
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
| [azurerm_key_vault.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/key_vault) | resource |
| [azurerm_private_endpoint.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_endpoint) | resource |
| [azurerm_role_assignment.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_location"></a> [location](#input\_location) | Azure region for the vault and private endpoint. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Key Vault name (3-24 characters, globally unique). | `string` | n/a | yes |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Resource group for the vault and private endpoint. | `string` | n/a | yes |
| <a name="input_tenant_id"></a> [tenant\_id](#input\_tenant\_id) | Microsoft Entra tenant ID. | `string` | n/a | yes |
| <a name="input_private_endpoint"></a> [private\_endpoint](#input\_private\_endpoint) | Optional private endpoint settings; the caller creates the private DNS zone and its VNet link. | <pre>object({<br/>    name                            = string<br/>    subnet_id                       = string<br/>    private_service_connection_name = string<br/>    private_dns_zone_ids            = list(string)<br/>  })</pre> | `null` | no |
| <a name="input_role_assignments"></a> [role\_assignments](#input\_role\_assignments) | Map of static keys to Azure role assignments scoped to the Key Vault. | <pre>map(object({<br/>    role_definition_name = string<br/>    principal_id         = string<br/>  }))</pre> | `{}` | no |
| <a name="input_settings"></a> [settings](#input\_settings) | Key Vault settings; defaults are secure. | <pre>object({<br/>    sku_name                      = optional(string, "standard")<br/>    soft_delete_retention_days    = optional(number, 7)<br/>    purge_protection_enabled      = optional(bool, true)<br/>    public_network_access_enabled = optional(bool, false)<br/>    network_acls = optional(object({<br/>      default_action = optional(string, "Deny")<br/>      bypass         = optional(string, "AzureServices")<br/>      ip_rules       = optional(list(string), [])<br/>    }), {})<br/>  })</pre> | <pre>{<br/>  "network_acls": {<br/>    "bypass": "AzureServices",<br/>    "default_action": "Deny",<br/>    "ip_rules": []<br/>  },<br/>  "public_network_access_enabled": false,<br/>  "purge_protection_enabled": true,<br/>  "sku_name": "standard",<br/>  "soft_delete_retention_days": 7<br/>}</pre> | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to supported resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_key_vault_id"></a> [key\_vault\_id](#output\_key\_vault\_id) | Key Vault ID. |
| <a name="output_key_vault_name"></a> [key\_vault\_name](#output\_key\_vault\_name) | Key Vault name. |
| <a name="output_key_vault_uri"></a> [key\_vault\_uri](#output\_key\_vault\_uri) | Key Vault URI. |
| <a name="output_private_endpoint_id"></a> [private\_endpoint\_id](#output\_private\_endpoint\_id) | Private endpoint ID, or null when not configured. |
<!-- END_TF_DOCS -->
