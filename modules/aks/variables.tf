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

variable "kubernetes_version" {
  type        = string
  description = "Kubernetes version; null uses the AKS default."
  default     = null

  validation {
    condition     = var.kubernetes_version == null || can(regex("^[0-9]+\\.[0-9]+(\\.[0-9]+)?$", var.kubernetes_version))
    error_message = "kubernetes_version must be null or a version string such as 1.33 or 1.33.1."
  }
}

variable "sku_tier" {
  type        = string
  description = "Cluster SKU tier: Free or Standard."
  default     = "Free"

  validation {
    condition     = contains(["Free", "Standard"], var.sku_tier)
    error_message = "sku_tier must be Free or Standard."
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

variable "node_subnet_id" {
  type        = string
  description = "Existing subnet ID for the system node pool."

  validation {
    condition     = length(var.node_subnet_id) > 0
    error_message = "node_subnet_id must be a non-empty subnet resource ID."
  }
}

variable "system_node_vm_size" {
  type        = string
  description = "VM size for the system node pool."
  default     = "Standard_D2as_v5"

  validation {
    condition     = can(regex("^[A-Za-z0-9_]+$", var.system_node_vm_size))
    error_message = "system_node_vm_size must be a valid Azure VM size name."
  }
}

variable "system_node_count" {
  type        = number
  description = "System node pool node count (1-10)."
  default     = 1

  validation {
    condition     = var.system_node_count >= 1 && var.system_node_count <= 10 && floor(var.system_node_count) == var.system_node_count
    error_message = "system_node_count must be a whole number between 1 and 10."
  }
}

variable "system_node_zones" {
  type        = list(string)
  description = "Availability zones for the system node pool; empty lets AKS choose."
  default     = []

  validation {
    condition     = length(distinct(var.system_node_zones)) == length(var.system_node_zones) && alltrue([for zone in var.system_node_zones : contains(["1", "2", "3"], zone)])
    error_message = "system_node_zones must contain unique availability zone identifiers from 1, 2 and 3."
  }
}

variable "system_node_os_disk_size_gb" {
  type        = number
  description = "OS disk size in GB for system nodes."
  default     = 30

  validation {
    condition     = var.system_node_os_disk_size_gb >= 30 && var.system_node_os_disk_size_gb <= 2048 && floor(var.system_node_os_disk_size_gb) == var.system_node_os_disk_size_gb
    error_message = "system_node_os_disk_size_gb must be a whole number between 30 and 2048."
  }
}

variable "pod_cidr" {
  type        = string
  description = "Pod CIDR for overlay networking."
  default     = "192.168.0.0/16"

  validation {
    condition     = can(cidrhost(var.pod_cidr, 0))
    error_message = "pod_cidr must be a valid CIDR block."
  }
}

variable "service_cidr" {
  type        = string
  description = "Kubernetes service CIDR."
  default     = "172.16.0.0/16"

  validation {
    condition     = can(cidrhost(var.service_cidr, 0))
    error_message = "service_cidr must be a valid CIDR block."
  }
}

variable "dns_service_ip" {
  type        = string
  description = "Kubernetes DNS service IP inside service_cidr."
  default     = "172.16.0.10"

  validation {
    condition = (
      can(cidrhost("${var.dns_service_ip}/32", 0)) &&
      can(cidrhost(var.service_cidr, 0)) &&
      try(
        sum([for i, octet in split(".", var.dns_service_ip) : tonumber(octet) * [16777216, 65536, 256, 1][i]]) >=
        sum([for i, octet in split(".", cidrhost(var.service_cidr, 0)) : tonumber(octet) * [16777216, 65536, 256, 1][i]]) &&
        sum([for i, octet in split(".", var.dns_service_ip) : tonumber(octet) * [16777216, 65536, 256, 1][i]]) <=
        sum([for i, octet in split(".", cidrhost(var.service_cidr, -1)) : tonumber(octet) * [16777216, 65536, 256, 1][i]]),
        false
      )
    )
    error_message = "dns_service_ip must be a valid IPv4 address inside service_cidr."
  }
}

variable "api_server_authorized_ip_ranges" {
  type        = list(string)
  description = "Allowed API server CIDR ranges; empty allows all."
  default     = []

  validation {
    condition     = alltrue([for cidr in var.api_server_authorized_ip_ranges : can(cidrhost(cidr, 0))])
    error_message = "api_server_authorized_ip_ranges must contain only valid CIDR blocks."
  }
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "Log Analytics workspace ID for monitoring."

  validation {
    condition     = length(var.log_analytics_workspace_id) > 0
    error_message = "log_analytics_workspace_id must be a non-empty workspace resource ID."
  }
}

variable "admin_group_object_ids" {
  type        = list(string)
  description = "Microsoft Entra group IDs with cluster admin via Azure RBAC."
  default     = []

  validation {
    condition     = alltrue([for id in var.admin_group_object_ids : can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", id))])
    error_message = "admin_group_object_ids must contain only valid GUIDs."
  }
}

variable "cluster_admin_principal_ids" {
  type        = list(string)
  description = "Principal IDs granted AKS RBAC Cluster Admin."
  default     = []

  validation {
    condition     = alltrue([for id in var.cluster_admin_principal_ids : can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", id))])
    error_message = "cluster_admin_principal_ids must contain only valid GUIDs."
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to supported resources."
  default     = {}
}
