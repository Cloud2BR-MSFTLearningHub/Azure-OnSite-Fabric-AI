data "azurerm_resource_group" "target" {
  name = var.resource_group_name
}

locals {
  suffix                  = substr(sha1("${var.subscription_id}/${var.resource_group_name}"), 0, 13)
  agent_dependency_suffix = substr(sha1("${var.subscription_id}/${var.resource_group_name}/agent-dependencies"), 0, 20)

  foundry_name = "fa-${local.suffix}"
  project_name = "fabric-ai-${local.suffix}"
  vnet_name    = "vnet-foundry-${local.suffix}"

  private_dns_zone_names = toset([
    "privatelink.cognitiveservices.azure.com",
    "privatelink.openai.azure.com",
    "privatelink.services.ai.azure.com",
  ])
}

resource "azurerm_virtual_network" "foundry" {
  name                = local.vnet_name
  location            = var.location
  resource_group_name = data.azurerm_resource_group.target.name
  address_space       = [var.vnet_address_prefix]
}

resource "azurerm_subnet" "agent_runtime" {
  name                 = "agent-runtime"
  resource_group_name  = data.azurerm_resource_group.target.name
  virtual_network_name = azurerm_virtual_network.foundry.name
  address_prefixes     = [var.agent_subnet_prefix]

  delegation {
    name = "foundry-agent-environment"

    service_delegation {
      name = "Microsoft.App/environments"
    }
  }

  lifecycle {
    ignore_changes = [
      delegation[0].service_delegation[0].actions,
    ]
  }
}

resource "azurerm_subnet" "private_endpoints" {
  name                              = "private-endpoints"
  resource_group_name               = data.azurerm_resource_group.target.name
  virtual_network_name              = azurerm_virtual_network.foundry.name
  address_prefixes                  = [var.private_endpoint_subnet_prefix]
  private_endpoint_network_policies = "Disabled"
}

resource "azapi_resource" "foundry" {
  type      = "Microsoft.CognitiveServices/accounts@2025-06-01"
  name      = local.foundry_name
  parent_id = data.azurerm_resource_group.target.id
  location  = var.location

  identity {
    type = "SystemAssigned"
  }

  body = {
    kind = "AIServices"
    sku = {
      name = "S0"
    }
    properties = {
      allowProjectManagement = true
      customSubDomainName    = local.foundry_name
      disableLocalAuth       = true
      publicNetworkAccess    = var.enable_demo_public_access || var.enable_laptop_ip_allowlist ? "Enabled" : "Disabled"
      networkAcls = var.enable_demo_public_access ? {
        defaultAction = "Allow"
        ipRules       = []
        } : (
        var.enable_laptop_ip_allowlist ? {
          defaultAction = "Deny"
          ipRules = [
            { value = var.laptop_public_ip_address }
          ]
        } : null
      )
    }
  }

  response_export_values = ["id"]
}

resource "azapi_resource" "project" {
  type      = "Microsoft.CognitiveServices/accounts/projects@2026-07-01"
  name      = local.project_name
  parent_id = azapi_resource.foundry.id
  location  = var.location

  identity {
    type = "SystemAssigned"
  }

  body = {
    properties = {
      displayName = "Fabric AI project"
      description = "Private Foundry project foundation for Fabric and agent integration."
    }
  }

  response_export_values = ["id"]
}

resource "azurerm_private_dns_zone" "foundry" {
  for_each            = local.private_dns_zone_names
  name                = each.value
  resource_group_name = data.azurerm_resource_group.target.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "foundry" {
  for_each              = local.private_dns_zone_names
  name                  = "link-${local.suffix}"
  resource_group_name   = data.azurerm_resource_group.target.name
  private_dns_zone_name = azurerm_private_dns_zone.foundry[each.key].name
  virtual_network_id    = azurerm_virtual_network.foundry.id
  registration_enabled  = false
}

resource "azurerm_private_endpoint" "foundry" {
  name                = "pe-foundry-${local.suffix}"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.target.name
  subnet_id           = azurerm_subnet.private_endpoints.id

  private_service_connection {
    name                           = "foundry-account"
    private_connection_resource_id = azapi_resource.foundry.id
    subresource_names              = ["account"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "foundry-dns"
    private_dns_zone_ids = [for zone in azurerm_private_dns_zone.foundry : zone.id]
  }
}
