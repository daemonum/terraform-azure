locals {
  location = "westus2"
  suffix   = "wus2"
  prefix   = "daemonum-prod-${local.suffix}"

  tags = {
    environment = "prod"
    managed_by  = "terraform"
  }

  resource_group_name = "rg-${local.prefix}"
  vnet_name           = "vnet-${local.prefix}"
  key_vault_name      = "kv-${local.prefix}"
  log_analytics_name  = "law-${local.prefix}"
  action_group_name   = "ag-${local.prefix}"
  action_group_short  = "daemonumprod"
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

  address_space            = ["10.21.0.0/16"]
  aks_nodes_prefix         = "10.21.1.0/24"
  private_endpoints_prefix = "10.21.2.0/24"

  node_zones                 = ["1", "2", "3"]
  key_vault_purge_protection = true
}
