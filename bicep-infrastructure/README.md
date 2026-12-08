# Bicep infrastructure

The Bicep template in `src/main.bicep` provisions the private Microsoft Foundry foundation using Azure Resource Manager. Use `infra/deploy.ps1 -Engine bicep` from the repository root to preview and, when explicitly requested, deploy it. Azure Resource Manager tracks deployment state; Bicep does not create a local state file.

## Layout

```text
bicep-infrastructure/
├── README.md
└── src/
    └── main.bicep
```

The wrapper supplies the location and network address prefixes as deployment parameters. The template also declares defaults for those parameters, so it can be deployed directly with Azure CLI. Keep environment-specific values out of the shared template; review address ranges and region availability before deploying.

## What the template creates

- A Microsoft Foundry account with system-assigned identity, local key authentication disabled, and public network access disabled.
- A Foundry project under that account.
- A virtual network with an agent-runtime subnet delegated to `Microsoft.App/environments` and a separate private-endpoint subnet.
- A private endpoint for the Foundry account, private DNS zones for the supported service endpoint suffixes, and a DNS zone group and virtual-network links.
- Outputs for the Foundry account, project, VNet, agent-runtime subnet, and private endpoint resource IDs.

Resource names use a deterministic suffix derived from the subscription and resource-group IDs. This gives deployments in different resource groups distinct names and makes repeated deployments to the same group consistent.

The delegated agent subnet is network groundwork only: this template does not enable agent network injection. By default, it also does not deploy Standard Agent dependencies. Pass `-IncludeAgentDependencies` to the wrapper to additionally create private Azure Storage, Azure AI Search Basic, serverless Cosmos DB for NoSQL, Key Vault, and their private endpoints and DNS zones.

These optional resources can incur recurring charges, especially Search Basic and private endpoints. They are not yet connected to the Foundry project and do not create capability hosts, resource connections, a model deployment, or a working agent. Capability hosts are immutable after creation; review the [Standard Agent setup](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/standard-agent-setup) before changing project data storage. Fabric capacity/workspaces and Fabric IQ items are configured separately and are not deployed by Bicep.

## Prerequisites

- Azure CLI with Bicep support, and an identity signed in with permission to deploy the required Foundry, network, private DNS, and resource-group resources.
- An Azure subscription with `Microsoft.CognitiveServices` and `Microsoft.Network` registered.
- A Foundry-supported region and non-overlapping VNet/subnet address ranges. The wrapper defaults to `eastus2`, `10.80.0.0/16`, `10.80.0.0/24` for the agent subnet, and `10.80.1.0/24` for private endpoints. Confirm those ranges do not overlap connected networks.

## Preview and deployment

Set the subscription ID locally, sign in, and run a preview:

```powershell
$env:AZURE_SUBSCRIPTION_ID = '<your-subscription-id>'
az login
.\infra\deploy.ps1 -Engine bicep -ResourceGroupName rg-fabric-ai-foundry
```

The wrapper verifies the selected subscription and checks the resource group. Preview mode reuses an existing group; if it does not exist, the wrapper stops without creating it. It then runs Azure `what-if` against `src/main.bicep`.

After reviewing the preview, pass `-Apply` to create the resource group if needed, run `what-if`, and submit the deployment:

```powershell
.\infra\deploy.ps1 -Engine bicep -ResourceGroupName rg-fabric-ai-foundry -Location eastus2 -Apply
```

To preview and deploy the additional Foundry dependencies, opt in explicitly:

```powershell
.\infra\deploy.ps1 -Engine bicep -ResourceGroupName rg-fabric-ai-foundry -IncludeAgentDependencies
.\infra\deploy.ps1 -Engine bicep -ResourceGroupName rg-fabric-ai-foundry -IncludeAgentDependencies -Apply
```

The wrapper accepts `-VnetAddressPrefix`, `-AgentSubnetPrefix`, and `-PrivateEndpointSubnetPrefix` for network customization. `-Location` sets the resource location and is also used when the wrapper creates the resource group. It does not change an existing resource group's location or tags.

For direct deployment, use `az deployment group what-if` or `az deployment group create` with `bicep-infrastructure/src/main.bicep` and the same parameter names. Prefer the wrapper for its subscription checks and preview-first behavior.

## Direct Bicep commands

Use Azure CLI directly when the wrapper is not required:

```powershell
$subscriptionId = '<subscription-id>'
$resourceGroup = 'rg-fabric-ai-foundry'

az login --tenant <tenant-id>
az account set --subscription $subscriptionId
az group create --name $resourceGroup --location eastus2 --subscription $subscriptionId

az deployment group what-if `
  --subscription $subscriptionId `
  --resource-group $resourceGroup `
  --name fabric-ai-preview `
  --template-file bicep-infrastructure/src/main.bicep `
  --parameters location=eastus2

az deployment group create `
  --subscription $subscriptionId `
  --resource-group $resourceGroup `
  --name fabric-ai-deploy `
  --template-file bicep-infrastructure/src/main.bicep `
  --parameters location=eastus2
```

To include optional resources, add the matching parameters:

```powershell
az deployment group create `
  --subscription $subscriptionId `
  --resource-group $resourceGroup `
  --name fabric-ai-deploy `
  --template-file bicep-infrastructure/src/main.bicep `
  --parameters location=eastus2 `
  --parameters deployAgentDependencies=true `
  --parameters deployFabricCapacity=true `
  --parameters fabricCapacitySku=F16 `
  --parameters fabricCapacityLocation=centralus `
  --parameters deployFoundryModel=true `
  --parameters deployPurview=true
```

Direct deployments require Fabric and model entitlement, quotas, and permissions to be verified separately. Azure Resource Manager does not create local state, so retain deployment names and deployment outputs for operational tracking.

  ## Dynamic laptop IP allowlist

  Use the deployment wrapper with `-IncludeClientIpAllowlist` to detect the laptop's active public IPv4 address and apply it to supported Azure resource network rules:

  ```powershell
  .\infra\deploy.ps1 `
    -Engine bicep `
    -SubscriptionId $env:AZURE_SUBSCRIPTION_ID `
    -ResourceGroupName rg-fabric-ai-foundry `
    -IncludeClientIpAllowlist `
    -Apply
  ```

  Pass `-ClientIpAddress` only when an explicit address is required instead of dynamic detection. Re-run after the network or VPN changes the public IP. Purview and private endpoints remain governed by private network and identity controls; the allowlist script does not publish private resources or record the detected IP in the repository.

  ## Fabric report and semantic-model demo

  After the Fabric workspace and licensed capacity exist, run:

  ```powershell
  .\infra\deploy.ps1 `
    -Engine bicep `
    -SubscriptionId $env:AZURE_SUBSCRIPTION_ID `
    -ResourceGroupName rg-fabric-ai-foundry `
    -IncludeFabricDemo `
    -FabricWorkspaceName "Fabric AI Demo" `
    -Apply
  ```

  The repeatable script creates or verifies the lakehouses, Direct Lake semantic model `FabricAIMedallionSemanticModel`, report `Fabric Move Exception Report`, Data Agent, Environment, notebook, ML experiment, and ML model. Azure/Bicep resources and Fabric SaaS artifacts use separate control planes; use `-IncludeFabricDemo` only after the workspace exists and the signed-in identity has Fabric item creation permissions.

## Using Bicep alongside Terraform

Bicep and Terraform are alternative ways to provision the same foundation; they are not intended to be applied together to the same resource group. The two configurations use different deterministic naming suffixes, so applying both to one group can create two independent resource sets. Use separate resource groups when comparing the engines. See [the infrastructure guide](../docs/infrastructure.md) for shared deployment guidance and limitations.
## Optional Microsoft Fabric capacity

Set `deployFabricCapacity=true` and `fabricCapacitySku` to create a Microsoft Fabric capacity. F16 is only the default/current live example. Select F2/F4/F8/F16/F32/F64 or another supported F SKU for the expected workload and concurrency. Pass `fabricCapacityAdminMembers` with Entra user or service-principal object IDs; when omitted, the deployment identity is used.

This creates the Azure Fabric capacity only. It does not create a Fabric workspace, medallion items, lakehouse or warehouse, semantic model, RLS rules, ontology, or data agent. These tenant/Fabric objects must be configured in Fabric after assigning the capacity to a workspace.

Set `deployFoundryModel=true` to create the default `gpt6luna-demo` deployment using `gpt-6-luna`, version `2026-09-22`, `GlobalStandard`, and capacity `1`. The model deployment is independent of Fabric capacity and can incur inference or throughput charges.

Set `deployFoundryEmbedding=true` to deploy `text-embedding-3-large` as a Standard serverless embedding model. The deployment is independent of Fabric and Foundry chat-model capacity; verify model availability and embedding quota in the selected region.

The Bicep demo profile defaults `enableDemoPublicAccess=true` for simple Foundry and service access. Set it to `false` for private-only deployment; private endpoints and DNS zones remain part of the private foundation. Some subscriptions may reject public activation for Purview or other resources by tenant policy.
