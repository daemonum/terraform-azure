# Network module

Creates a virtual network with separate AKS nodes and private endpoints subnets, each with its own NSG. Private endpoints accept only TCP 443 from the AKS nodes subnet; AKS nodes are not restricted outbound because they need egress.

```hcl
module "network" {
  source = "./modules/network"

  name_prefix                     = "daemonum-dev-wus"
  location                        = "westus"
  resource_group_name             = "rg-daemonum-dev-wus"
  address_space                   = ["10.20.0.0/16"]
  aks_nodes_subnet_prefix         = "10.20.1.0/24"
  private_endpoints_subnet_prefix = "10.20.2.0/24"
  tags                            = { environment = "dev" }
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
| [azurerm_network_security_group.aks_nodes](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_group) | resource |
| [azurerm_network_security_group.private_endpoints](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_group) | resource |
| [azurerm_network_security_rule.aks_nodes_allow_azure_lb](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_rule) | resource |
| [azurerm_network_security_rule.aks_nodes_allow_vnet](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_rule) | resource |
| [azurerm_network_security_rule.aks_nodes_deny_all](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_rule) | resource |
| [azurerm_network_security_rule.private_endpoints_allow_aks_https](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_rule) | resource |
| [azurerm_network_security_rule.private_endpoints_deny_all](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_rule) | resource |
| [azurerm_subnet.aks_nodes](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet) | resource |
| [azurerm_subnet.private_endpoints](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet) | resource |
| [azurerm_subnet_network_security_group_association.aks_nodes](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet_network_security_group_association) | resource |
| [azurerm_subnet_network_security_group_association.private_endpoints](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet_network_security_group_association) | resource |
| [azurerm_virtual_network.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/virtual_network) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_address_space"></a> [address\_space](#input\_address\_space) | Virtual network CIDR blocks. | `list(string)` | n/a | yes |
| <a name="input_aks_nodes_subnet_prefix"></a> [aks\_nodes\_subnet\_prefix](#input\_aks\_nodes\_subnet\_prefix) | AKS nodes subnet CIDR. | `string` | n/a | yes |
| <a name="input_location"></a> [location](#input\_location) | Azure region for network resources. | `string` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Prefix for network resource names. | `string` | n/a | yes |
| <a name="input_private_endpoints_subnet_prefix"></a> [private\_endpoints\_subnet\_prefix](#input\_private\_endpoints\_subnet\_prefix) | Private endpoints subnet CIDR. | `string` | n/a | yes |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Resource group for network resources. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to supported resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_aks_nodes_nsg_id"></a> [aks\_nodes\_nsg\_id](#output\_aks\_nodes\_nsg\_id) | AKS nodes NSG ID. |
| <a name="output_aks_nodes_subnet_id"></a> [aks\_nodes\_subnet\_id](#output\_aks\_nodes\_subnet\_id) | AKS nodes subnet ID. |
| <a name="output_private_endpoints_nsg_id"></a> [private\_endpoints\_nsg\_id](#output\_private\_endpoints\_nsg\_id) | Private endpoints NSG ID. |
| <a name="output_private_endpoints_subnet_id"></a> [private\_endpoints\_subnet\_id](#output\_private\_endpoints\_subnet\_id) | Private endpoints subnet ID. |
| <a name="output_vnet_id"></a> [vnet\_id](#output\_vnet\_id) | Virtual network ID. |
| <a name="output_vnet_name"></a> [vnet\_name](#output\_vnet\_name) | Virtual network name. |
<!-- END_TF_DOCS -->
