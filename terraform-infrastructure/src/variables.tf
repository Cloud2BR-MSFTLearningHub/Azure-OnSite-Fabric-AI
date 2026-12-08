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

variable "fabric_capacity_location" {
  description = "Fabric capacity region. Use a region with available Fabric capacity quota and tenant support."
  type        = string
  default     = "centralus"
}

variable "deploy_fabric_capacity" {
  description = "Deploy an optional Microsoft Fabric capacity SKU. This incurs Fabric capacity charges."
  type        = bool
  default     = false
}

variable "fabric_capacity_sku" {
  description = "Microsoft Fabric capacity SKU, for example F2, F4, F8, F16, F32, F64, or a currently supported higher/lower F SKU."
  type        = string
  default     = "F16"

  validation {
    condition     = can(regex("^F([0-9]+)$", var.fabric_capacity_sku))
    error_message = "Fabric capacity SKU must use the F<number> format, for example F16."
  }
}

variable "deploy_fabric_workspace" {
  description = "Create a Fabric workspace after an active capacity and licensed Fabric tenant. Requires microsoft/fabric provider access."
  type        = bool
  default     = false
}

variable "fabric_workspace_name" {
  description = "Optional Fabric workspace display name."
  type        = string
  default     = ""

  validation {
    condition     = length(var.fabric_workspace_name) <= 128
    error_message = "Fabric workspace names must not exceed 128 characters."
  }
}

variable "deploy_foundry_model" {
  description = "Deploy an opt-in Foundry model deployment. This can incur model inference charges."
  type        = bool
  default     = false
}

variable "deploy_foundry_embedding" {
  description = "Deploy an opt-in text embedding model deployment for search and vector workloads."
  type        = bool
  default     = false
}

variable "foundry_embedding_deployment_name" {
  description = "Name of the Foundry embedding model deployment."
  type        = string
  default     = "text-embedding-3-large"
}

variable "foundry_embedding_model_name" {
  description = "Foundry embedding model name."
  type        = string
  default     = "text-embedding-3-large"
}

variable "foundry_embedding_model_version" {
  description = "Foundry embedding model version."
  type        = string
  default     = "1"
}

variable "foundry_model_deployment_name" {
  description = "Name of the Foundry model deployment."
  type        = string
  default     = "gpt6luna-demo"
}

variable "foundry_model_name" {
  description = "Foundry model name."
  type        = string
  default     = "gpt-6-luna"
}

variable "foundry_model_version" {
  description = "Foundry model version."
  type        = string
  default     = "2026-09-22"
}

variable "foundry_model_sku" {
  description = "Foundry deployment SKU."
  type        = string
  default     = "GlobalStandard"
}

variable "foundry_model_capacity" {
  description = "Foundry model deployment capacity units."
  type        = number
  default     = 1

  validation {
    condition     = var.foundry_model_capacity >= 1
    error_message = "Foundry model capacity must be at least 1."
  }
}

variable "deploy_purview" {
  description = "Deploy an optional Microsoft Purview account for Fabric and AI governance handoff."
  type        = bool
  default     = false
}

variable "purview_account_name" {
  description = "Optional Microsoft Purview account name."
  type        = string
  default     = ""
}

variable "fabric_capacity_admin_members" {
  description = "Entra user or service-principal object IDs that administer the Fabric capacity. Empty uses the current Terraform identity."
  type        = list(string)
  default     = []

  validation {
    condition     = length([for member in var.fabric_capacity_admin_members : member if trimspace(member) == ""]) == 0
    error_message = "Fabric capacity administrator object IDs must not be empty."
  }
}

variable "enable_laptop_ip_allowlist" {
  description = "Enable public-network access for supported services and restrict it to the deployment laptop public IPv4 address."
  type        = bool
  default     = false
}

variable "enable_demo_public_access" {
  description = "Enable public network access for the demo profile for simple workshop access. Set false to keep private-only services."
  type        = bool
  default     = true
}

variable "laptop_public_ip_address" {
  description = "Public IPv4 address of the laptop used for deployment. It is supplied at deployment time and should not be committed."
  type        = string
  default     = ""

  validation {
    condition     = trimspace(var.laptop_public_ip_address) == "" || can(cidrhost("${trimspace(var.laptop_public_ip_address)}/32", 0))
    error_message = "laptop_public_ip_address must be a valid IPv4 address or left empty."
  }
}
