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

variable "settings" {
  type = object({
    sku_name                      = optional(string, "standard")
    soft_delete_retention_days    = optional(number, 7)
    purge_protection_enabled      = optional(bool, true)
    public_network_access_enabled = optional(bool, false)
    network_acls = optional(object({
      default_action = optional(string, "Deny")
      bypass         = optional(string, "AzureServices")
      ip_rules       = optional(list(string), [])
    }), {})
  })
  description = "Key Vault settings; defaults are secure."
  # Repeated from the optional defaults so static scanners can verify the secure defaults.
  default = {
    sku_name                      = "standard"
    soft_delete_retention_days    = 7
    purge_protection_enabled      = true
    public_network_access_enabled = false
    network_acls = {
      default_action = "Deny"
      bypass         = "AzureServices"
      ip_rules       = []
    }
  }

  validation {
    condition     = contains(["standard", "premium"], var.settings.sku_name)
    error_message = "settings.sku_name must be standard or premium."
  }

  validation {
    condition     = var.settings.soft_delete_retention_days >= 7 && var.settings.soft_delete_retention_days <= 90 && floor(var.settings.soft_delete_retention_days) == var.settings.soft_delete_retention_days
    error_message = "settings.soft_delete_retention_days must be a whole number between 7 and 90."
  }

  validation {
    condition     = contains(["Allow", "Deny"], var.settings.network_acls.default_action)
    error_message = "settings.network_acls.default_action must be Allow or Deny."
  }

  validation {
    condition     = contains(["AzureServices", "None"], var.settings.network_acls.bypass)
    error_message = "settings.network_acls.bypass must be AzureServices or None."
  }

  validation {
    condition     = alltrue([for cidr in var.settings.network_acls.ip_rules : can(cidrhost(cidr, 0))])
    error_message = "settings.network_acls.ip_rules must contain only valid CIDR blocks."
  }
}

variable "private_endpoint" {
  type = object({
    name                            = string
    subnet_id                       = string
    private_service_connection_name = string
    private_dns_zone_ids            = list(string)
  })
  description = "Optional private endpoint settings; the caller creates the private DNS zone and its VNet link."
  default     = null
}

variable "role_assignments" {
  type = map(object({
    role_definition_name = string
    principal_id         = string
  }))
  description = "Map of static keys to Azure role assignments scoped to the Key Vault."
  default     = {}
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to supported resources."
  default     = {}
}
