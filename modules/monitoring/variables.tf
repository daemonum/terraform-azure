variable "location" {
  type        = string
  description = "Azure region for monitoring resources."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group for monitoring resources."
}

variable "log_analytics" {
  type = object({
    name              = string
    sku               = optional(string, "PerGB2018")
    retention_in_days = optional(number, 30)
    daily_quota_gb    = optional(number, 1)
  })
  description = "Log Analytics workspace settings."

  validation {
    condition     = contains(["Free", "Standalone", "PerNode", "Premium", "Standard", "CapacityReservation", "PerGB2018"], var.log_analytics.sku)
    error_message = "log_analytics.sku must be a valid Log Analytics workspace SKU."
  }

  validation {
    condition     = var.log_analytics.retention_in_days >= 30 && var.log_analytics.retention_in_days <= 730 && floor(var.log_analytics.retention_in_days) == var.log_analytics.retention_in_days
    error_message = "log_analytics.retention_in_days must be a whole number between 30 and 730."
  }

  validation {
    condition     = var.log_analytics.daily_quota_gb == -1 || var.log_analytics.daily_quota_gb > 0
    error_message = "log_analytics.daily_quota_gb must be greater than 0, or -1 for unlimited."
  }
}

variable "action_group" {
  type = object({
    name       = string
    short_name = string
    email_receivers = list(object({
      name          = string
      email_address = string
    }))
  })
  description = "Monitor action group settings."

  validation {
    condition     = length(var.action_group.short_name) >= 1 && length(var.action_group.short_name) <= 12
    error_message = "action_group.short_name must be 1 to 12 characters."
  }

  validation {
    condition     = alltrue([for receiver in var.action_group.email_receivers : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", receiver.email_address))])
    error_message = "action_group.email_receivers must contain valid email addresses."
  }
}

variable "diagnostic_settings" {
  type = map(object({
    name                = string
    target_resource_id  = string
    log_category_groups = optional(list(string), ["allLogs"])
    metric_categories   = optional(list(string), ["AllMetrics"])
  }))
  description = "Map of static keys to diagnostic settings; keys must be static because resource IDs may be unknown until apply."
  default     = {}
}

variable "metric_alerts" {
  type = map(object({
    name        = string
    description = optional(string, "")
    scopes      = list(string)
    severity    = optional(number, 2)
    frequency   = optional(string, "PT5M")
    window_size = optional(string, "PT15M")
    criteria = object({
      metric_namespace = string
      metric_name      = string
      aggregation      = string
      operator         = string
      threshold        = number
    })
  }))
  description = "Map of static keys to metric alerts; every alert sends to the action group."
  default     = {}

  validation {
    condition     = alltrue([for alert in values(var.metric_alerts) : alert.severity >= 0 && alert.severity <= 4 && floor(alert.severity) == alert.severity])
    error_message = "metric_alerts severity must be a whole number between 0 and 4."
  }

  validation {
    condition     = alltrue([for alert in values(var.metric_alerts) : contains(["Average", "Count", "Maximum", "Minimum", "Total"], alert.criteria.aggregation)])
    error_message = "metric_alerts criteria.aggregation must be Average, Count, Maximum, Minimum or Total."
  }

  validation {
    condition     = alltrue([for alert in values(var.metric_alerts) : contains(["Equals", "NotEquals", "GreaterThan", "GreaterThanOrEqual", "LessThan", "LessThanOrEqual"], alert.criteria.operator)])
    error_message = "metric_alerts criteria.operator must be a valid metric alert operator."
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to supported resources."
  default     = {}
}
