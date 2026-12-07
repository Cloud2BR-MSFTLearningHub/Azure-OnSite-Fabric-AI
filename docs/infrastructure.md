# Infrastructure templates

The `infra/` directory contains equivalent Bicep and Terraform templates for a private Microsoft Foundry foundation. Both paths provision:

- A Microsoft Foundry account with local key authentication and public network access disabled.
- A Foundry project with a system-assigned managed identity.
- A virtual network with a delegated `/24` agent-runtime subnet and a separate private-endpoint subnet.
- A private endpoint for the Foundry account and linked private DNS zones for its Cognitive Services, OpenAI, and Foundry service endpoint suffixes.

The agent subnet is only network groundwork. This template does **not** create an Agent Service capability host or configure virtual network injection. It also does not provision a model, Foundry Standard Agent BYO storage/search/Cosmos resources, Fabric workspace/data-agent integration, or a connected client VM/VPN. Those require workload-specific choices, supported-region and model-quota checks, additional permissions, and cost review. Public access is disabled, so clients need private network connectivity and working DNS to use the Foundry endpoint.

## Prerequisites

- Azure CLI and an authenticated identity with permission to deploy the account, project, network, private DNS, and private endpoint.
- An Azure subscription with Microsoft.CognitiveServices and Microsoft.Network registered.
- For Terraform: Terraform 1.5 or later; provider plugins are installed by `terraform init`.
- For Bicep: Azure CLI's Bicep integration.
- A non-overlapping VNet address range and a Foundry-supported region. The default region is `eastus2`; verify current service availability and policy in the target subscription.

## Preview and deployment

Set the subscription ID in the local environment, sign in, and preview:

```powershell
$env:AZURE_SUBSCRIPTION_ID = '<your-subscription-id>'
az login
.\infra\deploy.ps1 -Engine bicep -ResourceGroupName rg-fabric-ai-foundry
```

The preview reuses an existing resource group and does not create resources. If the group does not exist, the preview stops without creating it. To create the group if needed and deploy after the Azure preview, pass `-Apply`:

```powershell
.\infra\deploy.ps1 -Engine bicep -ResourceGroupName rg-fabric-ai-foundry -Location eastus2 -Apply
```

Use the equivalent Terraform path with `-Engine terraform`. The wrapper checks the selected subscription, creates the resource group only when it is absent, and passes the subscription ID in memory to Terraform. The ID is not embedded in either template or committed configuration. Terraform state contains resource metadata and must be kept in a protected local or remote backend; do not publish state or plan files.

The existing resource group's location and tags are not modified. The `-Location` value is used for resources created by this deployment and for a resource group only when the wrapper creates it. Change the default address prefixes before deployment if they overlap an existing network. The wrapper's default behavior is preview-only; `-Apply` is the explicit deployment switch.

## Important limitations

- A Foundry private endpoint controls inbound access; it does not itself configure agent outbound network restrictions or prove private DNS reachability from a client network.
- The Foundry resource and network can incur Azure charges. Review the provider preview and current pricing before applying.
- A model is not deployed automatically. Model availability and quota vary by subscription, region, and model.
- Fabric integration is not configured by these templates. Connect only after identifying the Fabric workspace/data agent, supported authentication, and network path.
- Standard Agent Service setup uses customer-owned Storage, Foundry IQ (Azure AI Search), and Cosmos DB, with capability settings, role assignments, and additional throughput/cost considerations. It is intentionally not provisioned by this starter template.

For private endpoint and agent subnet requirements, see [Foundry private networking](https://learn.microsoft.com/azure/foundry/agents/how-to/virtual-networks) and [Standard Agent setup](https://learn.microsoft.com/azure/foundry/agents/concepts/standard-agent-setup).
