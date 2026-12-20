data "azurerm_client_config" "current" {}

resource "azurerm_resource_group" "this" {
  name     = local.resource_group_name
  location = local.location
  tags     = local.tags
}

resource "azurerm_user_assigned_identity" "aks" {
  name                = local.aks_identity_name
  location            = local.location
  resource_group_name = azurerm_resource_group.this.name
  tags                = local.tags
}

module "network" {
  source = "../../modules/network"

  name                = local.vnet_name
  location            = local.location
  resource_group_name = azurerm_resource_group.this.name
  address_space       = local.address_space
  tags                = local.tags

  subnets = {
    aks_nodes = {
      name             = local.aks_nodes_subnet_name
      address_prefixes = [local.aks_nodes_prefix]
      nsg = {
        name = local.aks_nodes_nsg_name
        rules = [
          {
            name                       = "AllowAzureLoadBalancerInbound"
            priority                   = 1000
            direction                  = "Inbound"
            access                     = "Allow"
            protocol                   = "*"
            source_address_prefix      = "AzureLoadBalancer"
            destination_address_prefix = "*"
          },
        ]
      }
    }

    private_endpoints = {
      name                              = local.private_endpoints_subnet_name
      address_prefixes                  = [local.private_endpoints_prefix]
      private_endpoint_network_policies = "NetworkSecurityGroupEnabled"
      nsg = {
        name = local.private_endpoints_nsg_name
        rules = [
          {
            name                       = "AllowAksNodesHttpsInbound"
            priority                   = 1000
            direction                  = "Inbound"
            access                     = "Allow"
            protocol                   = "Tcp"
            destination_port_range     = "443"
            source_address_prefix      = local.aks_nodes_prefix
            destination_address_prefix = "*"
          },
          {
            name                       = "DenyVirtualNetworkInbound"
            priority                   = 4000
            direction                  = "Inbound"
            access                     = "Deny"
            protocol                   = "*"
            source_address_prefix      = "VirtualNetwork"
            destination_address_prefix = "*"
          },
        ]
      }
    }
  }
}

resource "azurerm_private_dns_zone" "vaultcore" {
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = azurerm_resource_group.this.name
  tags                = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "vaultcore" {
  name                = local.dns_zone_link_name
  private_dns_zone_id = azurerm_private_dns_zone.vaultcore.id
  virtual_network_id  = module.network.vnet_id
  tags                = local.tags
}

# Vault data-plane access is private only, so adding Key Vault secrets from a GitHub-hosted runner would get 403.
module "keyvault" {
  source = "../../modules/keyvault"

  name                = local.key_vault_name
  location            = local.location
  resource_group_name = azurerm_resource_group.this.name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  tags                = local.tags

  settings = {
    purge_protection_enabled = local.key_vault_purge_protection
  }

  private_endpoint = {
    name                            = local.private_endpoint_name
    subnet_id                       = module.network.subnet_ids["private_endpoints"]
    private_service_connection_name = local.private_service_connection_name
    private_dns_zone_ids            = [azurerm_private_dns_zone.vaultcore.id]
  }

  role_assignments = {
    aks_secrets_provider = {
      role_definition_name = "Key Vault Secrets User"
      principal_id         = module.aks.key_vault_secrets_provider_identity_object_id
    }
  }
}

module "aks" {
  source = "../../modules/aks"

  name                = local.aks_name
  location            = local.location
  resource_group_name = azurerm_resource_group.this.name
  dns_prefix          = local.aks_dns_prefix
  tenant_id           = data.azurerm_client_config.current.tenant_id
  tags                = local.tags

  identity = {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.aks.id]
  }

  default_node_pool = {
    name            = "system"
    vm_size         = var.node_vm_size
    node_count      = var.node_count
    zones           = local.node_zones
    os_disk_size_gb = var.node_os_disk_size_gb
    max_pods        = 110
    vnet_subnet_id  = module.network.subnet_ids["aks_nodes"]
  }

  network = {}

  settings = {
    api_server_authorized_ip_ranges = []
  }

  monitoring = {
    enabled                    = true
    log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  }

  depends_on = [azurerm_role_assignment.aks_network_contributor]
}

module "monitoring" {
  source = "../../modules/monitoring"

  location            = local.location
  resource_group_name = azurerm_resource_group.this.name
  tags                = local.tags

  log_analytics = {
    name              = local.log_analytics_name
    retention_in_days = var.log_analytics_retention_in_days
    daily_quota_gb    = var.log_analytics_daily_quota_gb
  }

  action_group = {
    name       = local.action_group_name
    short_name = local.action_group_short
    email_receivers = [
      {
        name          = "ops"
        email_address = var.alert_email
      },
    ]
  }

  diagnostic_settings = {
    key_vault = {
      name               = local.key_vault_diagnostic_name
      target_resource_id = module.keyvault.key_vault_id
    }
    aks = {
      name               = local.aks_diagnostic_name
      target_resource_id = module.aks.cluster_id
    }
  }

  metric_alerts = {
    aks_cpu = {
      name        = local.aks_cpu_alert_name
      description = "AKS node CPU usage is above 80%."
      scopes      = [module.aks.cluster_id]
      criteria = {
        metric_namespace = "Microsoft.ContainerService/managedClusters"
        metric_name      = "node_cpu_usage_percentage"
        aggregation      = "Average"
        operator         = "GreaterThan"
        threshold        = 80
      }
    }
  }
}

resource "azurerm_role_assignment" "aks_network_contributor" {
  scope                = module.network.subnet_ids["aks_nodes"]
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.aks.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "aks_cluster_admin" {
  scope                = module.aks.cluster_id
  role_definition_name = "Azure Kubernetes Service RBAC Cluster Admin"
  principal_id         = var.cluster_admin_object_id
}
