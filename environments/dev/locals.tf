locals {
  location = "westus"
  suffix   = "wus"
  prefix   = "daemonum-dev-${local.suffix}"

  tags = {
    environment = "dev"
    managed_by  = "terraform"
  }

  resource_group_name = "rg-${local.prefix}"
  vnet_name           = "vnet-${local.prefix}"
  key_vault_name      = "kv-${local.prefix}"
  log_analytics_name  = "law-${local.prefix}"
  action_group_name   = "ag-${local.prefix}"
  action_group_short  = "daemonum-dev"
  aks_name            = "aks-${local.prefix}"
  aks_identity_name   = "id-${local.prefix}-aks"
  aks_dns_prefix      = "${local.prefix}-aks"

  aks_nodes_subnet_name           = "snet-${local.prefix}-aks-nodes"
  private_endpoints_subnet_name   = "snet-${local.prefix}-private-endpoints"
  aks_nodes_nsg_name              = "nsg-${local.prefix}-aks-nodes"
  private_endpoints_nsg_name      = "nsg-${local.prefix}-private-endpoints"
  private_endpoint_name           = "pe-${local.prefix}"
  private_service_connection_name = "psc-${local.prefix}"
  dns_zone_link_name              = "pdnslink-${local.prefix}-vaultcore"
  key_vault_diagnostic_name       = "diag-${local.prefix}-kv"
  aks_diagnostic_name             = "diag-${local.prefix}-aks"
  aks_cpu_alert_name              = "alert-${local.prefix}-aks-cpu"

  address_space            = ["10.20.0.0/16"]
  aks_nodes_prefix         = "10.20.1.0/24"
  private_endpoints_prefix = "10.20.2.0/24"

  node_zones                 = []
  key_vault_purge_protection = false
}
