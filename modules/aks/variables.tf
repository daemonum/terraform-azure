# Inputs for the AKS module: naming, placement, cluster settings, networking and access.
variable "name" {
  type        = string
  description = "Name of the AKS cluster. Must be 1 to 63 characters, start and end with a letter or number, and contain only letters, numbers and hyphens."

  validation {
    condition     = can(regex("^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$", var.name))
    error_message = "name must be 1 to 63 characters, start and end with a letter or number, and contain only letters, numbers and hyphens."
  }
}

variable "location" {
  type        = string
  description = "Azure region where the AKS cluster and its node resource group are deployed."
}

variable "resource_group_name" {
  type        = string
  description = "Name of the resource group that contains the AKS cluster."
}

variable "dns_prefix" {
  type        = string
  description = "DNS prefix used for the AKS API server and cluster FQDN. Must be 1 to 54 characters of lowercase letters, digits and hyphens, starting and ending with a letter or digit."

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,52}[a-z0-9])?$", var.dns_prefix))
    error_message = "dns_prefix must be 1 to 54 characters of lowercase letters, digits and hyphens, starting and ending with a letter or digit."
  }
}

variable "kubernetes_version" {
  type        = string
  description = "Kubernetes version for the cluster and system node pool; null uses the AKS default version."
  default     = null

  validation {
    condition     = var.kubernetes_version == null || can(regex("^[0-9]+\\.[0-9]+(\\.[0-9]+)?$", var.kubernetes_version))
    error_message = "kubernetes_version must be null or a version string such as 1.33 or 1.33.1."
  }
}

variable "sku_tier" {
  type        = string
  description = "AKS cluster SKU tier: Free or Standard. Free has no uptime SLA or paid control plane."
  default     = "Free"

  validation {
    condition     = contains(["Free", "Standard"], var.sku_tier)
    error_message = "sku_tier must be Free or Standard."
  }
}

variable "tenant_id" {
  type        = string
  description = "Microsoft Entra tenant GUID used for cluster authentication and Azure RBAC."

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.tenant_id))
    error_message = "tenant_id must be a valid GUID."
  }
}

variable "node_subnet_id" {
  type        = string
  description = "Resource ID of the existing subnet that hosts the system node pool."

  validation {
    condition     = length(var.node_subnet_id) > 0
    error_message = "node_subnet_id must be a non-empty subnet resource ID."
  }
}

variable "system_node_vm_size" {
  type        = string
  description = "Azure VM size for the system node pool."
  default     = "Standard_D2as_v5"

  validation {
    condition     = can(regex("^[A-Za-z0-9_]+$", var.system_node_vm_size))
    error_message = "system_node_vm_size must be a valid Azure VM size name."
  }
}

variable "system_node_count" {
  type        = number
  description = "Number of nodes in the system node pool (1 to 10)."
  default     = 1

  validation {
    condition     = var.system_node_count >= 1 && var.system_node_count <= 10 && floor(var.system_node_count) == var.system_node_count
    error_message = "system_node_count must be a whole number between 1 and 10."
  }
}

variable "system_node_zones" {
  type        = list(string)
  description = "Availability zones (for example 1, 2 or 3) for the system node pool; empty lets AKS place nodes without zone pinning."
  default     = []

  validation {
    condition     = length(distinct(var.system_node_zones)) == length(var.system_node_zones) && alltrue([for zone in var.system_node_zones : contains(["1", "2", "3"], zone)])
    error_message = "system_node_zones must contain unique availability zone identifiers from 1, 2 and 3."
  }
}

variable "system_node_os_disk_size_gb" {
  type        = number
  description = "OS disk size in GB for each system node pool node."
  default     = 30

  validation {
    condition     = var.system_node_os_disk_size_gb >= 30 && var.system_node_os_disk_size_gb <= 2048 && floor(var.system_node_os_disk_size_gb) == var.system_node_os_disk_size_gb
    error_message = "system_node_os_disk_size_gb must be a whole number between 30 and 2048."
  }
}

variable "pod_cidr" {
  type        = string
  description = "CIDR block from which pod IP addresses are allocated in overlay networking."
  default     = "192.168.0.0/16"

  validation {
    condition     = can(cidrhost(var.pod_cidr, 0))
    error_message = "pod_cidr must be a valid CIDR block."
  }
}

variable "service_cidr" {
  type        = string
  description = "CIDR block from which Kubernetes service cluster IPs are allocated."
  default     = "172.16.0.0/16"

  validation {
    condition     = can(cidrhost(var.service_cidr, 0))
    error_message = "service_cidr must be a valid CIDR block."
  }
}

variable "dns_service_ip" {
  type        = string
  description = "IP address of the Kubernetes DNS service inside service_cidr."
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
  description = "CIDR blocks allowed to reach the AKS API server; empty leaves the API server open to all addresses."
  default     = []

  validation {
    condition     = alltrue([for cidr in var.api_server_authorized_ip_ranges : can(cidrhost(cidr, 0))])
    error_message = "api_server_authorized_ip_ranges must contain only valid CIDR blocks."
  }
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "Resource ID of the Log Analytics workspace that receives AKS monitoring data."

  validation {
    condition     = length(var.log_analytics_workspace_id) > 0
    error_message = "log_analytics_workspace_id must be a non-empty workspace resource ID."
  }
}

variable "admin_group_object_ids" {
  type        = list(string)
  description = "Object IDs of Microsoft Entra groups granted cluster administrator access through Azure RBAC."
  default     = []

  validation {
    condition     = alltrue([for id in var.admin_group_object_ids : can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", id))])
    error_message = "admin_group_object_ids must contain only valid GUIDs."
  }
}

variable "cluster_admin_principal_ids" {
  type        = list(string)
  description = "Object IDs of principals granted Azure Kubernetes Service RBAC Cluster Admin on the cluster."
  default     = []

  validation {
    condition     = alltrue([for id in var.cluster_admin_principal_ids : can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", id))])
    error_message = "cluster_admin_principal_ids must contain only valid GUIDs."
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to resources that support them."
  default     = {}
}
