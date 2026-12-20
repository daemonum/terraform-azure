# Network module

Creates an Azure virtual network, separate AKS nodes and private endpoints subnets, and an NSG per subnet.

## Resources

- `azurerm_virtual_network`
- `azurerm_subnet` (AKS nodes and private endpoints)
- `azurerm_network_security_group` and `azurerm_network_security_rule` (one rule set per NSG; rules are separate resources so each rule has its own lifecycle and diff)
- `azurerm_subnet_network_security_group_association`

## Inputs

- `name_prefix` (string, 3-24 lowercase letters, digits, hyphens)
- `location` (string)
- `resource_group_name` (string)
- `address_space` (list of valid CIDR blocks)
- `aks_nodes_subnet_prefix` (valid CIDR block)
- `private_endpoints_subnet_prefix` (valid CIDR block)
- `tags` (map of string, default `{}`)

## Outputs

- `vnet_id`
- `vnet_name`
- `aks_nodes_subnet_id`
- `private_endpoints_subnet_id`
- `aks_nodes_nsg_id`
- `private_endpoints_nsg_id`

## Example usage

```hcl
module "network" {
  source = "./modules/network"

  name_prefix                    = "aks-prod"
  location                       = "eastus"
  resource_group_name            = "rg-aks-prod"
  address_space                  = ["10.0.0.0/16"]
  aks_nodes_subnet_prefix        = "10.0.1.0/24"
  private_endpoints_subnet_prefix = "10.0.2.0/24"
  tags                           = { environment = "prod" }
}
```
