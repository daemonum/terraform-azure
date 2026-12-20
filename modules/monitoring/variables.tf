# Inputs for the monitoring module: naming, placement, retention, alerting and diagnostics.
variable "name_prefix" {
  type        = string
  description = "Prefix used to name the workspace, action group, diagnostic settings and alert."

  validation {
    condition     = can(regex("^[a-z0-9-]{3,24}$", var.name_prefix))
    error_message = "name_prefix must be 3 to 24 characters of lowercase letters, digits and hyphens."
  }
}

variable "location" {
  type        = string
  description = "Azure region where the monitoring resources are deployed."
}

variable "resource_group_name" {
  type        = string
  description = "Name of the resource group that contains the monitoring resources."
}

variable "retention_in_days" {
  type        = number
  description = "Log Analytics workspace data retention in days (PerGB2018 allows 30 to 730)."
  default     = 30

  validation {
    condition     = var.retention_in_days >= 30 && var.retention_in_days <= 730 && floor(var.retention_in_days) == var.retention_in_days
    error_message = "retention_in_days must be a whole number between 30 and 730."
  }
}

variable "daily_quota_gb" {
  type        = number
  description = "Daily ingestion quota in GB as a cost guard; set -1 for unlimited."
  default     = 1

  validation {
    condition     = var.daily_quota_gb == -1 || var.daily_quota_gb > 0
    error_message = "daily_quota_gb must be greater than 0, or -1 for unlimited."
  }
}

variable "alert_email" {
  type        = string
  description = "Email address that receives alerts from the action group."

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.alert_email))
    error_message = "alert_email must be a valid email address."
  }
}

variable "diagnostic_targets" {
  type        = map(string)
  description = "Map of static friendly-name keys to Azure resource IDs that send diagnostics to the workspace. Keys must be static strings because the resource IDs may be unknown until apply."
  default     = {}
}

variable "enable_aks_cpu_alert" {
  type        = bool
  description = "Create the AKS node CPU metric alert; requires aks_cluster_id to be set."
  default     = false
}

variable "aks_cluster_id" {
  type        = string
  description = "Resource ID of the AKS cluster monitored by the node CPU alert; required when enable_aks_cpu_alert is true."
  default     = null

  validation {
    condition     = !var.enable_aks_cpu_alert || (var.aks_cluster_id != null && length(var.aks_cluster_id) > 0)
    error_message = "aks_cluster_id must be set when enable_aks_cpu_alert is true."
  }
}

variable "aks_cpu_alert_threshold" {
  type        = number
  description = "Average AKS node CPU percentage that triggers the alert."
  default     = 80

  validation {
    condition     = var.aks_cpu_alert_threshold >= 1 && var.aks_cpu_alert_threshold <= 100
    error_message = "aks_cpu_alert_threshold must be between 1 and 100."
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to resources that support them."
  default     = {}
}
