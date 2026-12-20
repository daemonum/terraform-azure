output "vnet_id" {
  description = "Virtual network ID."
  value       = azurerm_virtual_network.this.id
}

output "vnet_name" {
  description = "Virtual network name."
  value       = azurerm_virtual_network.this.name
}

output "subnet_ids" {
  description = "Map of subnet keys to subnet IDs."
  value       = { for key, subnet in azurerm_subnet.this : key => subnet.id }
}

output "nsg_ids" {
  description = "Map of subnet keys to NSG IDs for subnets with an NSG."
  value       = { for key, nsg in azurerm_network_security_group.this : key => nsg.id }
}
