variable "name" {
  type        = string
  description = "Key Vault name (3-24 characters, globally unique)."

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9-]{2,23}$", var.name)) && !strcontains(var.name, "--") && !endswith(var.name, "-")
    error_message = "name must be 3 to 24 characters, start with a letter, contain only letters, digits and hyphens, have no consecutive hyphens and not end with a hyphen."
  }
}

variable "location" {
  type        = string
  description = "Azure region for the vault and private endpoint."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group for the vault and private endpoint."
}

variable "tenant_id" {
  type        = string
  description = "Microsoft Entra tenant ID."

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.tenant_id))
    error_message = "tenant_id must be a valid GUID."
  }
}

variable "sku_name" {
  type        = string
  description = "Key Vault SKU: standard or premium."
  default     = "standard"

  validation {
    condition     = contains(["standard", "premium"], var.sku_name)
    error_message = "sku_name must be standard or premium."
  }
}

variable "soft_delete_retention_days" {
  type        = number
  description = "Soft-delete retention in days (7-90)."
  default     = 7

  validation {
    condition     = var.soft_delete_retention_days >= 7 && var.soft_delete_retention_days <= 90 && floor(var.soft_delete_retention_days) == var.soft_delete_retention_days
    error_message = "soft_delete_retention_days must be a whole number between 7 and 90."
  }
}

variable "purge_protection_enabled" {
  type        = bool
  description = "Block purging soft-deleted vaults; set false in dev so destroy and recreate is not blocked."
  default     = true
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Allow public network access; keep false with a private endpoint."
  default     = false
}

variable "allowed_ip_ranges" {
  type        = list(string)
  description = "Firewall-allowed CIDR blocks when public access is enabled."
  default     = []

  validation {
    condition     = alltrue([for cidr in var.allowed_ip_ranges : can(cidrhost(cidr, 0))])
    error_message = "allowed_ip_ranges must contain only valid CIDR blocks."
  }
}

variable "enable_private_endpoint" {
  type        = bool
  description = "Create a private endpoint, private DNS zone and VNet link."
  default     = false
}

variable "private_endpoint_subnet_id" {
  type        = string
  description = "Private endpoint subnet ID; required when enable_private_endpoint is true."
  default     = null

  validation {
    condition     = !var.enable_private_endpoint || (var.private_endpoint_subnet_id != null && length(var.private_endpoint_subnet_id) > 0)
    error_message = "private_endpoint_subnet_id must be set when enable_private_endpoint is true."
  }
}

variable "virtual_network_id" {
  type        = string
  description = "VNet ID linked to the private DNS zone; required when enable_private_endpoint is true."
  default     = null

  validation {
    condition     = !var.enable_private_endpoint || (var.virtual_network_id != null && length(var.virtual_network_id) > 0)
    error_message = "virtual_network_id must be set when enable_private_endpoint is true."
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to supported resources."
  default     = {}
}
