resource "azurerm_cognitive_deployment" "demo" {
  count = var.deploy_foundry_model ? 1 : 0

  name                   = var.foundry_model_deployment_name
  cognitive_account_id   = azapi_resource.foundry.id
  rai_policy_name        = "Microsoft.DefaultV2"
  version_upgrade_option = "OnceNewDefaultVersionAvailable"

  model {
    format  = "OpenAI"
    name    = var.foundry_model_name
    version = var.foundry_model_version
  }

  resource "azurerm_cognitive_deployment" "embedding" {
    count = var.deploy_foundry_embedding ? 1 : 0

    name                   = var.foundry_embedding_deployment_name
    cognitive_account_id   = azapi_resource.foundry.id
    version_upgrade_option = "OnceNewDefaultVersionAvailable"

    model {
      format  = "OpenAI"
      name    = var.foundry_embedding_model_name
      version = var.foundry_embedding_model_version
    }

    sku {
      name     = "Standard"
      capacity = 1
    }
  }

  sku {
    name     = var.foundry_model_sku
    capacity = var.foundry_model_capacity
  }
}

resource "azurerm_role_assignment" "foundry_user" {
  scope                = azapi_resource.project.id
  role_definition_name = "Foundry User"
  principal_id         = data.azurerm_client_config.current.object_id
}
