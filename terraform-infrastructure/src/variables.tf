variable "subscription_id" {
  description = "Azure subscription ID. Supply through the deployment script; do not commit it."
  type        = string
}

variable "resource_group_name" {
  description = "Existing resource group, or the group created by deploy.ps1."
  type        = string
}

variable "location" {
  description = "Azure region for the Foundry account and network."
  type        = string
  default     = "eastus2"
}

variable "vnet_address_prefix" {
  description = "Address space for the new virtual network; ensure it does not overlap connected networks."
  type        = string
  default     = "10.80.0.0/16"
}

variable "agent_subnet_prefix" {
  description = "Subnet for optional Foundry agent network injection; minimum /27."
  type        = string
  default     = "10.80.0.0/24"
}

variable "private_endpoint_subnet_prefix" {
  description = "Subnet for the Foundry private endpoint."
  type        = string
  default     = "10.80.1.0/24"
}

variable "deploy_agent_dependencies" {
  description = "Deploy optional customer-managed Foundry dependencies and private endpoints; this does not connect them to an agent."
  type        = bool
  default     = false
}

variable "agent_search_location" {
  description = "Azure region for optional Azure AI Search; may differ from the Foundry network region."
  type        = string
  default     = "eastus"
}
