variable "name" {
  type        = string
  description = "AKS cluster name (1-63 letters, digits or hyphens)."

  validation {
    condition     = can(regex("^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$", var.name))
    error_message = "name must be 1 to 63 characters, start and end with a letter or number, and contain only letters, numbers and hyphens."
  }
}

variable "location" {
  type        = string
  description = "Azure region for the cluster."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group for the cluster."
}

variable "dns_prefix" {
  type        = string
  description = "DNS prefix for the API server FQDN."

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,52}[a-z0-9])?$", var.dns_prefix))
    error_message = "dns_prefix must be 1 to 54 characters of lowercase letters, digits and hyphens, starting and ending with a letter or digit."
  }
}

variable "tenant_id" {
  type        = string
  description = "Microsoft Entra tenant ID."

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.tenant_id))
    error_message = "tenant_id must be a valid GUID."
  }
}

variable "identity" {
  type = object({
    type         = optional(string, "SystemAssigned")
    identity_ids = optional(list(string), [])
  })
  description = "Cluster managed identity settings; SystemAssigned or UserAssigned."

  validation {
    condition     = contains(["SystemAssigned", "UserAssigned"], var.identity.type)
    error_message = "identity.type must be SystemAssigned or UserAssigned."
  }

  validation {
    condition     = var.identity.type != "UserAssigned" || length(var.identity.identity_ids) > 0
    error_message = "identity.identity_ids must contain at least one identity ID when identity.type is UserAssigned."
  }

  validation {
    condition     = var.identity.type != "SystemAssigned" || length(var.identity.identity_ids) == 0
    error_message = "identity.identity_ids must be empty when identity.type is SystemAssigned."
  }
}

variable "default_node_pool" {
  type = object({
    name            = optional(string, "system")
    vm_size         = optional(string, "Standard_D2as_v5")
    node_count      = optional(number, 1)
    zones           = optional(list(string), [])
    os_disk_size_gb = optional(number, 30)
    max_pods        = optional(number, 110)
    vnet_subnet_id  = string
    max_surge       = optional(string, "10%")
  })
  description = "Settings for the system node pool."
  # Empty subnet ID is rejected by validation; the default lets static scanners resolve the other defaults.
  default = {
    name            = "system"
    vm_size         = "Standard_D2as_v5"
    node_count      = 1
    zones           = []
    os_disk_size_gb = 30
    max_pods        = 110
    vnet_subnet_id  = ""
    max_surge       = "10%"
  }

  validation {
    condition     = length(var.default_node_pool.vnet_subnet_id) > 0
    error_message = "default_node_pool.vnet_subnet_id must be a non-empty subnet resource ID."
  }

  validation {
    condition     = can(regex("^[A-Za-z0-9_]+$", var.default_node_pool.vm_size))
    error_message = "default_node_pool.vm_size must be a valid Azure VM size name."
  }

  validation {
    condition     = var.default_node_pool.node_count >= 1 && var.default_node_pool.node_count <= 1000 && floor(var.default_node_pool.node_count) == var.default_node_pool.node_count
    error_message = "default_node_pool.node_count must be a whole number between 1 and 1000."
  }

  validation {
    condition     = length(distinct(var.default_node_pool.zones)) == length(var.default_node_pool.zones) && alltrue([for zone in var.default_node_pool.zones : contains(["1", "2", "3"], zone)])
    error_message = "default_node_pool.zones must contain unique availability zone identifiers from 1, 2 and 3."
  }

  validation {
    condition     = var.default_node_pool.os_disk_size_gb >= 30 && var.default_node_pool.os_disk_size_gb <= 2048 && floor(var.default_node_pool.os_disk_size_gb) == var.default_node_pool.os_disk_size_gb
    error_message = "default_node_pool.os_disk_size_gb must be a whole number between 30 and 2048."
  }

  validation {
    condition     = var.default_node_pool.max_pods >= 50 && var.default_node_pool.max_pods <= 250 && floor(var.default_node_pool.max_pods) == var.default_node_pool.max_pods
    error_message = "default_node_pool.max_pods must be a whole number between 50 and 250."
  }
}

variable "network" {
  type = object({
    pod_cidr       = optional(string, "192.168.0.0/16")
    service_cidr   = optional(string, "172.16.0.0/16")
    dns_service_ip = optional(string, "172.16.0.10")
  })
  description = "Overlay network settings for the cluster."
  default = {
    pod_cidr       = "192.168.0.0/16"
    service_cidr   = "172.16.0.0/16"
    dns_service_ip = "172.16.0.10"
  }

  validation {
    condition     = can(cidrhost(var.network.pod_cidr, 0))
    error_message = "network.pod_cidr must be a valid CIDR block."
  }

  validation {
    condition     = can(cidrhost(var.network.service_cidr, 0))
    error_message = "network.service_cidr must be a valid CIDR block."
  }

  validation {
    condition = (
      can(cidrhost("${var.network.dns_service_ip}/32", 0)) &&
      can(cidrhost(var.network.service_cidr, 0)) &&
      try(
        sum([for i, octet in split(".", var.network.dns_service_ip) : tonumber(octet) * [16777216, 65536, 256, 1][i]]) >=
        sum([for i, octet in split(".", cidrhost(var.network.service_cidr, 0)) : tonumber(octet) * [16777216, 65536, 256, 1][i]]) &&
        sum([for i, octet in split(".", var.network.dns_service_ip) : tonumber(octet) * [16777216, 65536, 256, 1][i]]) <=
        sum([for i, octet in split(".", cidrhost(var.network.service_cidr, -1)) : tonumber(octet) * [16777216, 65536, 256, 1][i]]),
        false
      )
    )
    error_message = "network.dns_service_ip must be a valid IPv4 address inside network.service_cidr."
  }
}

variable "settings" {
  type = object({
    kubernetes_version              = optional(string, null)
    sku_tier                        = optional(string, "Free")
    automatic_upgrade_channel       = optional(string, "patch")
    node_os_upgrade_channel         = optional(string, "NodeImage")
    azure_policy_enabled            = optional(bool, true)
    admin_group_object_ids          = optional(list(string), [])
    api_server_authorized_ip_ranges = optional(list(string), [])
    secret_rotation_enabled         = optional(bool, true)
  })
  description = "Cluster behaviour settings."
  default = {
    kubernetes_version              = null
    sku_tier                        = "Free"
    automatic_upgrade_channel       = "patch"
    node_os_upgrade_channel         = "NodeImage"
    azure_policy_enabled            = true
    admin_group_object_ids          = []
    api_server_authorized_ip_ranges = []
    secret_rotation_enabled         = true
  }

  validation {
    condition     = var.settings.kubernetes_version == null || can(regex("^[0-9]+\\.[0-9]+(\\.[0-9]+)?$", var.settings.kubernetes_version))
    error_message = "settings.kubernetes_version must be null or a version string such as 1.33 or 1.33.1."
  }

  validation {
    condition     = contains(["Free", "Standard"], var.settings.sku_tier)
    error_message = "settings.sku_tier must be Free or Standard."
  }

  validation {
    condition     = alltrue([for id in var.settings.admin_group_object_ids : can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", id))])
    error_message = "settings.admin_group_object_ids must contain only valid GUIDs."
  }

  validation {
    condition     = alltrue([for cidr in var.settings.api_server_authorized_ip_ranges : can(cidrhost(cidr, 0))])
    error_message = "settings.api_server_authorized_ip_ranges must contain only valid CIDR blocks."
  }
}

variable "monitoring" {
  type = object({
    enabled                    = optional(bool, false)
    log_analytics_workspace_id = optional(string, null)
  })
  description = "Optional Azure Monitor integration for the cluster."
  default = {
    enabled                    = false
    log_analytics_workspace_id = null
  }

  validation {
    condition     = !var.monitoring.enabled || (var.monitoring.log_analytics_workspace_id != null && length(var.monitoring.log_analytics_workspace_id) > 0)
    error_message = "monitoring.log_analytics_workspace_id must be set when monitoring.enabled is true."
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to supported resources."
  default     = {}
}
