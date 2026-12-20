variable "name" {
  type        = string
  description = "Virtual network name."
}

variable "location" {
  type        = string
  description = "Azure region for network resources."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group for network resources."
}

variable "address_space" {
  type        = list(string)
  description = "Virtual network CIDR blocks."

  validation {
    condition     = length(var.address_space) > 0 && alltrue([for cidr in var.address_space : can(cidrhost(cidr, 0))])
    error_message = "address_space must contain at least one valid CIDR block."
  }
}

variable "subnets" {
  type = map(object({
    name                              = string
    address_prefixes                  = list(string)
    private_endpoint_network_policies = optional(string, "Disabled")
    nsg = optional(object({
      name = string
      rules = optional(list(object({
        name                       = string
        priority                   = number
        direction                  = string
        access                     = string
        protocol                   = string
        source_port_range          = optional(string, "*")
        destination_port_range     = optional(string, "*")
        source_address_prefix      = string
        destination_address_prefix = optional(string, "*")
      })), [])
    }), null)
  }))
  description = "Map of static subnet keys to subnet definitions and optional NSGs."

  validation {
    condition = alltrue([
      for subnet in values(var.subnets) :
      length(subnet.address_prefixes) > 0 &&
      alltrue([for cidr in subnet.address_prefixes : can(cidrhost(cidr, 0))]) &&
      contains(["Disabled", "Enabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"], subnet.private_endpoint_network_policies)
    ])
    error_message = "Each subnet must have at least one valid CIDR block and a valid private_endpoint_network_policies value."
  }

  validation {
    condition = alltrue([
      for rule in flatten([
        for subnet in values(var.subnets) :
        subnet.nsg == null ? [] : subnet.nsg.rules
      ]) :
      rule.priority >= 100 && rule.priority <= 4096 && floor(rule.priority) == rule.priority &&
      contains(["Inbound", "Outbound"], rule.direction) &&
      contains(["Allow", "Deny"], rule.access) &&
      contains(["Tcp", "Udp", "Icmp", "Esp", "Ah", "*"], rule.protocol)
    ])
    error_message = "NSG rules must use an integer priority between 100 and 4096, direction Inbound or Outbound, access Allow or Deny, and a valid protocol."
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to supported resources."
  default     = {}
}
