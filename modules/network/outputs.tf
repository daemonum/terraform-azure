output "vnet_id" {
  description = "Virtual network ID."
  value       = azurerm_virtual_network.this.id
}

output "vnet_name" {
  description = "Virtual network name."
  value       = azurerm_virtual_network.this.name
}

output "aks_nodes_subnet_id" {
  description = "AKS nodes subnet ID."
  value       = azurerm_subnet.aks_nodes.id
}

output "private_endpoints_subnet_id" {
  description = "Private endpoints subnet ID."
  value       = azurerm_subnet.private_endpoints.id
}

output "aks_nodes_nsg_id" {
  description = "AKS nodes NSG ID."
  value       = azurerm_network_security_group.aks_nodes.id
}

output "private_endpoints_nsg_id" {
  description = "Private endpoints NSG ID."
  value       = azurerm_network_security_group.private_endpoints.id
}
