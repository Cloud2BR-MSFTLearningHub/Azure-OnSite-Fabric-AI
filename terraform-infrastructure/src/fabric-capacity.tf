data "azurerm_client_config" "fabric" {}

locals {
  fabric_capacity_admin_members = length(var.fabric_capacity_admin_members) > 0 ? var.fabric_capacity_admin_members : [data.azurerm_client_config.fabric.object_id]
  fabric_capacity_name          = "fabric${local.suffix}"
}

resource "azurerm_fabric_capacity" "demo" {
  count = var.deploy_fabric_capacity ? 1 : 0

  name                   = local.fabric_capacity_name
  resource_group_name    = data.azurerm_resource_group.target.name
  location               = var.location
  administration_members = local.fabric_capacity_admin_members

  sku {
    name = "F16"
    tier = "Fabric"
  }
}
