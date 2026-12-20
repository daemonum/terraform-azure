# Network module

Creates a virtual network with caller-defined subnets. Each subnet can attach an NSG built from caller-defined rules; subnets without an NSG block get none.

```hcl
module "network" {
  source = "./modules/network"

  name                = "vnet-daemonum-dev-wus"
  location            = "westus"
  resource_group_name = "rg-daemonum-dev-wus"
  address_space       = ["10.20.0.0/16"]
  tags                = { environment = "dev" }

  subnets = {
    aks_nodes = {
      name             = "snet-daemonum-dev-wus-aks-nodes"
      address_prefixes = ["10.20.1.0/24"]
      nsg = {
        name = "nsg-daemonum-dev-wus-aks-nodes"
        rules = [
          {
            name                      = "AllowAzureLoadBalancerInbound"
            priority                  = 1000
            direction                 = "Inbound"
            access                    = "Allow"
            protocol                  = "*"
            source_address_prefix     = "AzureLoadBalancer"
            destination_address_prefix = "*"
          },
          {
            name                      = "DenyAllInbound"
            priority                  = 4096
            direction                 = "Inbound"
            access                    = "Deny"
            protocol                  = "*"
            source_address_prefix     = "*"
            destination_address_prefix = "*"
          },
        ]
      }
    }

    private_endpoints = {
      name                              = "snet-daemonum-dev-wus-private-endpoints"
      address_prefixes                  = ["10.20.2.0/24"]
      private_endpoint_network_policies = "NetworkSecurityGroupEnabled"
      nsg = {
        name = "nsg-daemonum-dev-wus-private-endpoints"
        rules = [
          {
            name                      = "AllowAksNodesHttpsInbound"
            priority                  = 1000
            direction                 = "Inbound"
            access                    = "Allow"
            protocol                  = "Tcp"
            destination_port_range    = "443"
            source_address_prefix     = "10.20.1.0/24"
            destination_address_prefix = "*"
          },
        ]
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
| [azurerm_network_security_group.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_group) | resource |
| [azurerm_network_security_rule.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_rule) | resource |
| [azurerm_subnet.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet) | resource |
| [azurerm_subnet_network_security_group_association.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet_network_security_group_association) | resource |
| [azurerm_virtual_network.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/virtual_network) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_address_space"></a> [address\_space](#input\_address\_space) | Virtual network CIDR blocks. | `list(string)` | n/a | yes |
| <a name="input_location"></a> [location](#input\_location) | Azure region for network resources. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Virtual network name. | `string` | n/a | yes |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Resource group for network resources. | `string` | n/a | yes |
| <a name="input_subnets"></a> [subnets](#input\_subnets) | Map of static subnet keys to subnet definitions and optional NSGs. | <pre>map(object({<br/>    name                              = string<br/>    address_prefixes                  = list(string)<br/>    private_endpoint_network_policies = optional(string, "Disabled")<br/>    nsg = optional(object({<br/>      name = string<br/>      rules = optional(list(object({<br/>        name                       = string<br/>        priority                   = number<br/>        direction                  = string<br/>        access                     = string<br/>        protocol                   = string<br/>        source_port_range          = optional(string, "*")<br/>        destination_port_range     = optional(string, "*")<br/>        source_address_prefix      = string<br/>        destination_address_prefix = optional(string, "*")<br/>      })), [])<br/>    }), null)<br/>  }))</pre> | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to supported resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_nsg_ids"></a> [nsg\_ids](#output\_nsg\_ids) | Map of subnet keys to NSG IDs for subnets with an NSG. |
| <a name="output_subnet_ids"></a> [subnet\_ids](#output\_subnet\_ids) | Map of subnet keys to subnet IDs. |
| <a name="output_vnet_id"></a> [vnet\_id](#output\_vnet\_id) | Virtual network ID. |
| <a name="output_vnet_name"></a> [vnet\_name](#output\_vnet\_name) | Virtual network name. |
<!-- END_TF_DOCS -->
