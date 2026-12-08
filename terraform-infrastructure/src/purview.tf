locals {
  purview_account_name = trimspace(var.purview_account_name) != "" ? var.purview_account_name : "pv-${local.suffix}"
}

resource "azurerm_purview_account" "demo" {
  count = var.deploy_purview ? 1 : 0

  name                = local.purview_account_name
  resource_group_name = data.azurerm_resource_group.target.name
  location            = data.azurerm_resource_group.target.location

  identity {
    type = "SystemAssigned"
  }

  public_network_enabled = false
}
