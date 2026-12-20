# Identifiers and names exposed for callers and other modules.
output "vnet_id" {
  description = "Resource ID of the virtual network."
  value       = azurerm_virtual_network.this.id
}

output "vnet_name" {
  description = "Name of the virtual network."
  value       = azurerm_virtual_network.this.name
}

output "aks_nodes_subnet_id" {
  description = "Resource ID of the AKS nodes subnet."
  value       = azurerm_subnet.aks_nodes.id
}

output "private_endpoints_subnet_id" {
  description = "Resource ID of the private endpoints subnet."
  value       = azurerm_subnet.private_endpoints.id
}

output "aks_nodes_nsg_id" {
  description = "Resource ID of the AKS nodes network security group."
  value       = azurerm_network_security_group.aks_nodes.id
}

output "private_endpoints_nsg_id" {
  description = "Resource ID of the private endpoints network security group."
  value       = azurerm_network_security_group.private_endpoints.id
}
