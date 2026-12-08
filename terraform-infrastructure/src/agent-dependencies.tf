data "azurerm_client_config" "current" {}

locals {
  agent_dependency_dns_zone_names = toset([
    "privatelink.blob.core.windows.net",
    "privatelink.search.windows.net",
    "privatelink.documents.azure.com",
    "privatelink.vaultcore.azure.net",
  ])
}

resource "azurerm_private_dns_zone" "agent_dependencies" {
  for_each = var.deploy_agent_dependencies ? local.agent_dependency_dns_zone_names : toset([])

  name                = each.value
  resource_group_name = data.azurerm_resource_group.target.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "agent_dependencies" {
  for_each = azurerm_private_dns_zone.agent_dependencies

  name                  = "link-${local.suffix}"
  resource_group_name   = data.azurerm_resource_group.target.name
  private_dns_zone_name = each.value.name
  virtual_network_id    = azurerm_virtual_network.foundry.id
  registration_enabled  = false
}

resource "azapi_resource" "agent_storage" {
  count = var.deploy_agent_dependencies ? 1 : 0

  type      = "Microsoft.Storage/storageAccounts@2023-05-01"
  name      = "st${local.agent_dependency_suffix}"
  parent_id = data.azurerm_resource_group.target.id
  location  = var.location

  body = {
    kind = "StorageV2"
    sku = {
      name = "Standard_LRS"
    }
    properties = {
      accessTier                   = "Hot"
      allowBlobPublicAccess        = false
      allowCrossTenantReplication  = false
      allowSharedKeyAccess         = false
      defaultToOAuthAuthentication = true
      minimumTlsVersion            = "TLS1_2"
      publicNetworkAccess          = var.enable_demo_public_access || var.enable_laptop_ip_allowlist ? "Enabled" : "Disabled"
      supportsHttpsTrafficOnly     = true
      networkAcls = {
        bypass              = var.enable_demo_public_access ? "AzureServices" : (var.enable_laptop_ip_allowlist ? "AzureServices" : "None")
        defaultAction       = var.enable_demo_public_access ? "Allow" : "Deny"
        ipRules             = var.enable_laptop_ip_allowlist && !var.enable_demo_public_access ? [{ value = var.laptop_public_ip_address, action = "Allow" }] : []
        virtualNetworkRules = []
      }
    }
  }

  response_export_values = ["id"]
}

resource "azurerm_search_service" "agent" {
  count = var.deploy_agent_dependencies ? 1 : 0

  name                          = "search-${local.agent_dependency_suffix}"
  resource_group_name           = data.azurerm_resource_group.target.name
  location                      = var.agent_search_location
  sku                           = "basic"
  replica_count                 = 1
  partition_count               = 1
  public_network_access_enabled = var.enable_demo_public_access || var.enable_laptop_ip_allowlist
  local_authentication_enabled  = false
}

resource "azapi_update_resource" "agent_search_network" {
  count = var.deploy_agent_dependencies && (var.enable_demo_public_access || var.enable_laptop_ip_allowlist) ? 1 : 0

  type        = "Microsoft.Search/searchServices@2023-11-01"
  resource_id = azurerm_search_service.agent[0].id

  body = {
    properties = {
      publicNetworkAccess = "enabled"
      networkRuleSet = {
        ipRules = var.enable_laptop_ip_allowlist && !var.enable_demo_public_access ? [{ value = var.laptop_public_ip_address }] : []
      }
    }
  }
}

resource "azurerm_cosmosdb_account" "agent" {
  count = var.deploy_agent_dependencies ? 1 : 0

  name                              = "cosmos-${local.agent_dependency_suffix}"
  resource_group_name               = data.azurerm_resource_group.target.name
  location                          = var.location
  offer_type                        = "Standard"
  kind                              = "GlobalDocumentDB"
  public_network_access_enabled     = var.enable_demo_public_access || var.enable_laptop_ip_allowlist
  ip_range_filter                   = var.enable_laptop_ip_allowlist && !var.enable_demo_public_access ? toset([var.laptop_public_ip_address]) : toset([])
  local_authentication_enabled      = false
  automatic_failover_enabled        = false
  is_virtual_network_filter_enabled = false

  capabilities {
    name = "EnableServerless"
  }

  consistency_policy {
    consistency_level = "Session"
  }

  geo_location {
    location          = var.location
    failover_priority = 0
    zone_redundant    = false
  }
}

resource "azurerm_key_vault" "agent" {
  count = var.deploy_agent_dependencies ? 1 : 0

  name                          = "kv-${local.agent_dependency_suffix}"
  resource_group_name           = data.azurerm_resource_group.target.name
  location                      = var.location
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  sku_name                      = "standard"
  rbac_authorization_enabled    = true
  purge_protection_enabled      = true
  soft_delete_retention_days    = 90
  public_network_access_enabled = var.enable_demo_public_access || var.enable_laptop_ip_allowlist

  network_acls {
    bypass         = var.enable_demo_public_access ? "AzureServices" : (var.enable_laptop_ip_allowlist ? "AzureServices" : "None")
    default_action = var.enable_demo_public_access ? "Allow" : "Deny"
    ip_rules       = var.enable_laptop_ip_allowlist && !var.enable_demo_public_access ? [var.laptop_public_ip_address] : []
  }
}

resource "azurerm_private_endpoint" "agent_storage" {
  count = var.deploy_agent_dependencies ? 1 : 0

  name                = "pe-storage-${local.suffix}"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.target.name
  subnet_id           = azurerm_subnet.private_endpoints.id

  private_service_connection {
    name                           = "storage-blob"
    private_connection_resource_id = azapi_resource.agent_storage[0].id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "blob-dns"
    private_dns_zone_ids = [azurerm_private_dns_zone.agent_dependencies["privatelink.blob.core.windows.net"].id]
  }
}

resource "azurerm_private_endpoint" "agent_search" {
  count = var.deploy_agent_dependencies ? 1 : 0

  name                = "pe-search-${local.suffix}"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.target.name
  subnet_id           = azurerm_subnet.private_endpoints.id

  private_service_connection {
    name                           = "search-service"
    private_connection_resource_id = azurerm_search_service.agent[0].id
    subresource_names              = ["searchService"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "search-dns"
    private_dns_zone_ids = [azurerm_private_dns_zone.agent_dependencies["privatelink.search.windows.net"].id]
  }
}

resource "azurerm_private_endpoint" "agent_cosmos" {
  count = var.deploy_agent_dependencies ? 1 : 0

  name                = "pe-cosmos-${local.suffix}"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.target.name
  subnet_id           = azurerm_subnet.private_endpoints.id

  private_service_connection {
    name                           = "cosmos-nosql"
    private_connection_resource_id = azurerm_cosmosdb_account.agent[0].id
    subresource_names              = ["Sql"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "cosmos-dns"
    private_dns_zone_ids = [azurerm_private_dns_zone.agent_dependencies["privatelink.documents.azure.com"].id]
  }
}

resource "azurerm_private_endpoint" "agent_key_vault" {
  count = var.deploy_agent_dependencies ? 1 : 0

  name                = "pe-keyvault-${local.suffix}"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.target.name
  subnet_id           = azurerm_subnet.private_endpoints.id

  private_service_connection {
    name                           = "key-vault"
    private_connection_resource_id = azurerm_key_vault.agent[0].id
    subresource_names              = ["vault"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "keyvault-dns"
    private_dns_zone_ids = [azurerm_private_dns_zone.agent_dependencies["privatelink.vaultcore.azure.net"].id]
  }
}
