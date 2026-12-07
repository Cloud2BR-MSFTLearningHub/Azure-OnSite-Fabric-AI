output "foundry_account_id" {
  description = "Resource ID of the private Microsoft Foundry account."
  value       = azapi_resource.foundry.id
}

output "foundry_account_name" {
  description = "Name of the Microsoft Foundry account."
  value       = azapi_resource.foundry.name
}

output "foundry_project_id" {
  description = "Resource ID of the Foundry project."
  value       = azapi_resource.project.id
}

output "virtual_network_id" {
  description = "Resource ID of the virtual network."
  value       = azurerm_virtual_network.foundry.id
}

output "agent_runtime_subnet_id" {
  description = "Delegated subnet for a separately configured hosted-agent runtime."
  value       = azurerm_subnet.agent_runtime.id
}

output "private_endpoint_id" {
  description = "Resource ID of the Foundry private endpoint."
  value       = azurerm_private_endpoint.foundry.id
}
