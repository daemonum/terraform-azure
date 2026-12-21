variable "alert_email" {
  type        = string
  description = "Email address notified by the monitoring action group."
  sensitive   = true

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.alert_email))
    error_message = "alert_email must be a valid email address."
  }
}

variable "cluster_admin_object_id" {
  type        = string
  description = "Microsoft Entra object ID granted Azure Kubernetes Service RBAC Cluster Admin on the AKS cluster."
  sensitive   = true

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.cluster_admin_object_id))
    error_message = "cluster_admin_object_id must be a valid Microsoft Entra object ID (GUID)."
  }
}

variable "node_count" {
  type        = number
  description = "Number of nodes in the AKS system node pool."
  default     = 1

  validation {
    condition     = var.node_count >= 1 && var.node_count <= 1000 && floor(var.node_count) == var.node_count
    error_message = "node_count must be a whole number between 1 and 1000."
  }
}

# DASv5 has no vCPU quota in this subscription; DASv4 has 10 in westus.
variable "node_vm_size" {
  type        = string
  description = "Azure VM size for the AKS system node pool."
  default     = "Standard_D2as_v4"

  validation {
    condition     = can(regex("^[A-Za-z0-9_]+$", var.node_vm_size))
    error_message = "node_vm_size must be a valid Azure VM size name."
  }
}

variable "node_os_disk_size_gb" {
  type        = number
  description = "OS disk size in GiB for each AKS node."
  default     = 30

  validation {
    condition     = var.node_os_disk_size_gb >= 30 && var.node_os_disk_size_gb <= 2048 && floor(var.node_os_disk_size_gb) == var.node_os_disk_size_gb
    error_message = "node_os_disk_size_gb must be a whole number between 30 and 2048."
  }
}

variable "log_analytics_retention_in_days" {
  type        = number
  description = "Log Analytics workspace retention in days."
  default     = 30

  validation {
    condition     = var.log_analytics_retention_in_days >= 30 && var.log_analytics_retention_in_days <= 730 && floor(var.log_analytics_retention_in_days) == var.log_analytics_retention_in_days
    error_message = "log_analytics_retention_in_days must be a whole number between 30 and 730."
  }
}

variable "log_analytics_daily_quota_gb" {
  type        = number
  description = "Log Analytics workspace daily ingestion quota in GiB, or -1 for unlimited."
  default     = 1

  validation {
    condition     = var.log_analytics_daily_quota_gb == -1 || var.log_analytics_daily_quota_gb > 0
    error_message = "log_analytics_daily_quota_gb must be greater than 0, or -1 for unlimited."
  }
}
