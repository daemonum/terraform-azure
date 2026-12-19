# Inputs for the network module: naming, placement, address space and subnet ranges.
variable "name_prefix" {
  type        = string
  description = "Prefix used to name the virtual network, subnets and network security groups."

  validation {
    condition     = can(regex("^[a-z0-9-]{3,24}$", var.name_prefix))
    error_message = "name_prefix must be 3 to 24 characters of lowercase letters, digits and hyphens."
  }
}

variable "location" {
  type        = string
  description = "Azure region where the network resources are deployed."
}

variable "resource_group_name" {
  type        = string
  description = "Name of the resource group that contains the network resources."
}

variable "address_space" {
  type        = list(string)
  description = "One or more CIDR blocks for the virtual network address space."

  validation {
    condition     = length(var.address_space) > 0 && alltrue([for cidr in var.address_space : can(cidrhost(cidr, 0))])
    error_message = "address_space must contain at least one valid CIDR block."
  }
}

variable "aks_nodes_subnet_prefix" {
  type        = string
  description = "CIDR prefix for the AKS nodes subnet."

  validation {
    condition     = can(cidrhost(var.aks_nodes_subnet_prefix, 0))
    error_message = "aks_nodes_subnet_prefix must be a valid CIDR block."
  }
}

variable "private_endpoints_subnet_prefix" {
  type        = string
  description = "CIDR prefix for the private endpoints subnet."

  validation {
    condition     = can(cidrhost(var.private_endpoints_subnet_prefix, 0))
    error_message = "private_endpoints_subnet_prefix must be a valid CIDR block."
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to resources that support them."
  default     = {}
}
