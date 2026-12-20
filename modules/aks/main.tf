# AKS cluster with system-assigned identity, Microsoft Entra Azure RBAC and local accounts disabled.
resource "azurerm_kubernetes_cluster" "this" {
  name                              = var.name
  location                          = var.location
  resource_group_name               = var.resource_group_name
  dns_prefix                        = var.dns_prefix
  kubernetes_version                = var.kubernetes_version
  sku_tier                          = var.sku_tier
  local_account_disabled            = true
  role_based_access_control_enabled = true
  oidc_issuer_enabled               = true
  workload_identity_enabled         = true
  azure_policy_enabled              = true
  automatic_upgrade_channel         = "patch"
  node_os_upgrade_channel           = "NodeImage"
  tags                              = var.tags

  identity {
    type = "SystemAssigned"
  }

  azure_active_directory_role_based_access_control {
    tenant_id              = var.tenant_id
    admin_group_object_ids = var.admin_group_object_ids
    azure_rbac_enabled     = true
  }

  default_node_pool {
    name            = "system"
    vm_size         = var.system_node_vm_size
    node_count      = var.system_node_count
    zones           = var.system_node_zones
    os_disk_size_gb = var.system_node_os_disk_size_gb
    vnet_subnet_id  = var.node_subnet_id
    max_pods        = 110

    upgrade_settings {
      max_surge = "10%"
    }
  }

  # Cilium data plane with Cilium network policy: overlay pods draw IPs from pod_cidr
  # instead of consuming subnet addresses, so the node subnet can stay small.
  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    network_data_plane  = "cilium"
    network_policy      = "cilium"
    pod_cidr            = var.pod_cidr
    service_cidr        = var.service_cidr
    dns_service_ip      = var.dns_service_ip
    load_balancer_sku   = "standard"
  }

  dynamic "api_server_access_profile" {
    for_each = length(var.api_server_authorized_ip_ranges) > 0 ? [1] : []

    content {
      authorized_ip_ranges = var.api_server_authorized_ip_ranges
    }
  }

  key_vault_secrets_provider {
    secret_rotation_enabled = true
  }

  oms_agent {
    log_analytics_workspace_id      = var.log_analytics_workspace_id
    msi_auth_for_monitoring_enabled = true
  }

  # Required block in azurerm 5.16; Manual mode keeps node auto-provisioning off for a fixed, cost-aware pool.
  node_provisioning_profile {
    mode = "Manual"
  }
}

# Network Contributor on the node subnet lets the cluster manage node NICs there when using Azure CNI on a custom subnet.
resource "azurerm_role_assignment" "cluster_network_contributor" {
  scope                = var.node_subnet_id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_kubernetes_cluster.this.identity[0].principal_id
}

# Azure Kubernetes Service RBAC Cluster Admin on the cluster for each configured admin principal.
resource "azurerm_role_assignment" "cluster_admin" {
  for_each = toset(var.cluster_admin_principal_ids)

  scope                = azurerm_kubernetes_cluster.this.id
  role_definition_name = "Azure Kubernetes Service RBAC Cluster Admin"
  principal_id         = each.value
}
