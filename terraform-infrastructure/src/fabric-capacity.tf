data "azurerm_client_config" "fabric" {}

data "azuread_directory_object" "fabric" {
  object_id = data.azurerm_client_config.fabric.object_id
}

data "azuread_user" "fabric" {
  count     = try(data.azuread_directory_object.fabric.type == "User", false) ? 1 : 0
  object_id = data.azurerm_client_config.fabric.object_id
}

locals {
  fabric_admin = try(
    data.azuread_directory_object.fabric.type == "User" ? data.azuread_user.fabric[0].user_principal_name : data.azurerm_client_config.fabric.object_id,
    data.azurerm_client_config.fabric.object_id
  )
  fabric_capacity_admin_members = setunion(
    [local.fabric_admin],
    var.fabric_capacity_admin_members
  )
  fabric_capacity_name  = "fabric${local.suffix}"
  fabric_workspace_name = trimspace(var.fabric_workspace_name) != "" ? var.fabric_workspace_name : "ws-fabric-ai-${local.suffix}"
}

resource "azurerm_fabric_capacity" "demo" {
  count = var.deploy_fabric_capacity ? 1 : 0

  name                   = local.fabric_capacity_name
  resource_group_name    = data.azurerm_resource_group.target.name
  location               = var.fabric_capacity_location
  administration_members = local.fabric_capacity_admin_members

  sku {
    name = var.fabric_capacity_sku
    tier = "Fabric"
  }
}

data "fabric_capacity" "demo" {
  count = var.deploy_fabric_workspace ? 1 : 0

  display_name = azurerm_fabric_capacity.demo[0].name

  lifecycle {
    postcondition {
      condition     = self.state == "Active"
      error_message = "Fabric capacity is not in the Active state. Verify Microsoft Fabric tenant signup, capacity eligibility, and regional activation."
    }
  }
}

resource "fabric_workspace" "demo" {
  count = var.deploy_fabric_workspace ? 1 : 0

  capacity_id  = data.fabric_capacity.demo[0].id
  display_name = local.fabric_workspace_name

  depends_on = [data.fabric_capacity.demo]
}
