resource "azurerm_kubernetes_cluster" "this" {
  #checkov:skip=CKV_AZURE_168: max_pods is validated to be at least 50; Checkov cannot resolve max_pods inside a module input object and falls back to 30.
  name                              = var.name
  location                          = var.location
  resource_group_name               = var.resource_group_name
  dns_prefix                        = var.dns_prefix
  kubernetes_version                = var.settings.kubernetes_version
  sku_tier                          = var.settings.sku_tier
  local_account_disabled            = true
  role_based_access_control_enabled = true
  oidc_issuer_enabled               = true
  workload_identity_enabled         = true
  azure_policy_enabled              = var.settings.azure_policy_enabled
  automatic_upgrade_channel         = var.settings.automatic_upgrade_channel
  node_os_upgrade_channel           = var.settings.node_os_upgrade_channel
  tags                              = var.tags

  # A user-assigned identity lets the caller grant subnet access before the cluster exists, which custom VNets need.
  identity {
    type         = var.identity.type
    identity_ids = var.identity.type == "UserAssigned" ? var.identity.identity_ids : null
  }

  azure_active_directory_role_based_access_control {
    tenant_id              = var.tenant_id
    admin_group_object_ids = var.settings.admin_group_object_ids
    azure_rbac_enabled     = true
  }

  default_node_pool {
    name            = var.default_node_pool.name
    vm_size         = var.default_node_pool.vm_size
    node_count      = var.default_node_pool.node_count
    zones           = var.default_node_pool.zones
    os_disk_size_gb = var.default_node_pool.os_disk_size_gb
    vnet_subnet_id  = var.default_node_pool.vnet_subnet_id
    max_pods        = var.default_node_pool.max_pods

    upgrade_settings {
      max_surge = var.default_node_pool.max_surge
    }
  }

  # Cilium overlay gives pods IPs from pod_cidr, so the node subnet can stay small.
  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    network_data_plane  = "cilium"
    network_policy      = "cilium"
    pod_cidr            = var.network.pod_cidr
    service_cidr        = var.network.service_cidr
    dns_service_ip      = var.network.dns_service_ip
    load_balancer_sku   = "standard"
  }

  dynamic "api_server_access_profile" {
    for_each = length(var.settings.api_server_authorized_ip_ranges) > 0 ? [1] : []

    content {
      authorized_ip_ranges = var.settings.api_server_authorized_ip_ranges
    }
  }

  key_vault_secrets_provider {
    secret_rotation_enabled = var.settings.secret_rotation_enabled
  }

  dynamic "oms_agent" {
    for_each = var.monitoring.enabled ? [1] : []

    content {
      log_analytics_workspace_id      = var.monitoring.log_analytics_workspace_id
      msi_auth_for_monitoring_enabled = true
    }
  }

  # Required in azurerm 5.16; Manual keeps auto-provisioning off for a fixed pool.
  node_provisioning_profile {
    mode = "Manual"
  }
}
