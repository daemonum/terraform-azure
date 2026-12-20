resource "azurerm_key_vault" "this" {
  name                          = var.name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  tenant_id                     = var.tenant_id
  sku_name                      = var.settings.sku_name
  soft_delete_retention_days    = var.settings.soft_delete_retention_days
  purge_protection_enabled      = var.settings.purge_protection_enabled
  public_network_access_enabled = var.settings.public_network_access_enabled
  rbac_authorization_enabled    = true
  tags                          = var.tags

  network_acls {
    default_action = var.settings.network_acls.default_action
    bypass         = var.settings.network_acls.bypass
    ip_rules       = var.settings.network_acls.ip_rules
  }
}

resource "azurerm_private_endpoint" "this" {
  for_each = var.private_endpoint == null ? {} : { vault = var.private_endpoint }

  name                = each.value.name
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = each.value.subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = each.value.private_service_connection_name
    private_connection_resource_id = azurerm_key_vault.this.id
    is_manual_connection           = false
    subresource_names              = ["vault"]
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = each.value.private_dns_zone_ids
  }
}

resource "azurerm_role_assignment" "this" {
  for_each = var.role_assignments

  scope                = azurerm_key_vault.this.id
  role_definition_name = each.value.role_definition_name
  principal_id         = each.value.principal_id
}
