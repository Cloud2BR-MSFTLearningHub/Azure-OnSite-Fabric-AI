# Azure On-Site: Fabric and AI

> Trusted data foundations, intelligent agents, and practical architecture

**Atlanta, USA**

-------------

> Turn curated Fabric data into useful, governed AI experiences. This guide helps architects, data teams, makers, and developers choose an approach and explore how Fabric data agents can support Copilot Studio, Microsoft Foundry, and compatible MCP clients.

**[Explore the documentation site](https://cloud2br-msftlearninghub.github.io/Azure-OnSite-Fabric-AI/)** | **[View the reference implementation](https://github.com/Cloud2BR-MSFTLearningHub/Fabric-MCP-Agent2Agent)**

## Explore the guide

| Start here | What you will learn |
| --- | --- |
| [Fabric, Foundry, and AI agents](docs/fabric-foundry-agents.md) | Understand the data foundation, agent platform, integration, and a business scenario. |
| [Fabric medallion, configurable capacity, and Copilot Studio workshop](docs/fabric-medallion-copilot-studio.md) | Build the Bronze/Silver/Gold, semantic-model/RLS, Fabric data-agent, Foundry, and Copilot Studio demo step by step. |
| [Fabric Apps with Rayfin](docs/fabric-rayfin.md) | Build TypeScript data APIs, RLS, Functions, storage, Fabric SSO, connectors, static hosting, and deploy an app to Fabric. |
| [Ignite 2026 updates](docs/ignite-2026.md) | Connect the latest Microsoft IQ, Fabric, Foundry, and agent governance announcements to this architecture. |
| [Architecture overview](docs/reference-architecture.md) | Follow the journey from data products to agents and client experiences. |
| [Security architecture](docs/security-architecture.md) | Plan private networking, data governance, threat protection, and optional security operations. |
| [Zero Trust demo](docs/zero-trust-demo.md) | Build a read-only Fabric and Foundry use case with explicit identity, network, and data controls. |
| [Choose your platform](docs/platform-selection.md) | Compare Microsoft 365 Copilot, Copilot Studio, Power Platform, and Foundry. |
| [Fabric data and MCP](docs/fabric-mcp.md) | Publish a Fabric data agent and evaluate supported connection paths. |
| [Microsoft Foundry deep dive](docs/foundry-deep-dive.md) | Design, build, evaluate, secure, and operate an AI agent. |
| [Infrastructure templates](docs/infrastructure.md) | Preview and deploy the private Foundry foundation with Bicep or Terraform. |

See [industry applications](docs/fabric-foundry-agents.md#industry-applications) for examples covering the supplied verticals and categories.

Terraform configuration is organized under [`terraform-infrastructure/`](terraform-infrastructure/README.md).
Bicep configuration is organized under [`bicep-infrastructure/`](bicep-infrastructure/README.md).

## Deploy with Terraform

Sign in to Azure, set the target subscription, and preview the infrastructure from the repository root:

```powershell
$env:AZURE_SUBSCRIPTION_ID = '<subscription-id>'
az login --tenant <tenant-id>
az account set --subscription $env:AZURE_SUBSCRIPTION_ID
.\infra\deploy.ps1 -Engine terraform -SubscriptionId $env:AZURE_SUBSCRIPTION_ID -ResourceGroupName rg-fabric-ai-foundry
```

After reviewing the preview, add `-Apply` to create the resource group and deploy:

```powershell
.\infra\deploy.ps1 -Engine terraform -SubscriptionId $env:AZURE_SUBSCRIPTION_ID -ResourceGroupName rg-fabric-ai-foundry -Location eastus2 -Apply
```

Optional switches include `-IncludeAgentDependencies`, `-IncludeFabricCapacity`, `-IncludeFabricWorkspace`, `-IncludeFoundryModel`, `-IncludeFoundryEmbedding`, `-IncludeFoundryAgent`, and `-IncludePurview`. See the [Terraform deployment README](terraform-infrastructure/README.md) for direct Terraform commands and state guidance.

Add `-IncludeFabricDemo` after the approved Fabric workspace exists to create or verify the lakehouses, Direct Lake semantic model, `Fabric Move Exception Report`, Data Agent, notebook, Environment, and ML items:

```powershell
.\infra\deploy.ps1 -Engine terraform -SubscriptionId $env:AZURE_SUBSCRIPTION_ID -ResourceGroupName rg-fabric-ai-foundry -IncludeFabricDemo -FabricWorkspaceName "Fabric AI Demo" -Apply
```

To allow the active public IPv4 address of the laptop running the deployment to reach supported public endpoints, add `-IncludeClientIpAllowlist`:

```powershell
.\infra\deploy.ps1 -Engine terraform -SubscriptionId $env:AZURE_SUBSCRIPTION_ID -ResourceGroupName rg-fabric-ai-foundry -IncludeClientIpAllowlist -Apply
```

The deployment wrapper detects the current public IPv4 address dynamically and passes it into Terraform or Bicep as `laptop_public_ip_address` or `laptopPublicIpAddress`. It is used only in Azure resource network rules and is not written to repository files. Re-run it after reconnecting through a network that changes the public IP.

The demo profile enables public Foundry and Azure AI Search access by default. Storage, Cosmos DB, Key Vault, and Purview may remain private when subscription policy or service configuration blocks public activation; private endpoints remain provisioned. Set `enable_demo_public_access=false` or `enableDemoPublicAccess=false` to choose an explicit private profile.

## Deploy with Bicep

Sign in to Azure, set the target subscription, and run Azure `what-if` through the repository wrapper:

```powershell
$env:AZURE_SUBSCRIPTION_ID = '<subscription-id>'
az login --tenant <tenant-id>
az account set --subscription $env:AZURE_SUBSCRIPTION_ID
.\infra\deploy.ps1 -Engine bicep -SubscriptionId $env:AZURE_SUBSCRIPTION_ID -ResourceGroupName rg-fabric-ai-foundry
```

After reviewing the preview, add `-Apply` to create the resource group and deploy:

```powershell
.\infra\deploy.ps1 -Engine bicep -SubscriptionId $env:AZURE_SUBSCRIPTION_ID -ResourceGroupName rg-fabric-ai-foundry -Location eastus2 -Apply
```

Optional switches and direct Azure CLI deployment commands are documented in the [Bicep deployment README](bicep-infrastructure/README.md). Terraform and Bicep are alternatives; do not apply both to the same resource group.

## Architecture at a glance

The demo separates governed data preparation from AI retrieval and orchestration. Fabric is the data foundation; Fabric IQ and Foundry IQ are complementary semantic and knowledge capabilities, not resources created by the Azure templates.

![Trusted data to governed AI experiences](docs/assets/images/trusted-data-to-ai-experience.svg)

The revised journey separates five connected responsibilities: choose the experience, orchestrate it with controls, discover approved MCP or knowledge connections, query the trusted Fabric data product, and return a traced, evaluated response. Identity, authorization, privacy, governance, telemetry, and operations travel across every hop rather than appearing only at the final security boundary.

![Medallion architecture with Fabric IQ and Foundry IQ](docs/assets/images/fabric-iq-foundry-iq-architecture.png)

![Foundry hosted agent managed compute](docs/assets/images/foundry-managed-compute.png)

![Foundry per-request token usage diagnostic flow](docs/assets/images/foundry-per-request-token-usage.png)

![Foundry Flex processing service tier](docs/assets/images/foundry-flex-processing.png)

![Agentic AI with context: a complete layered building](docs/assets/images/agentic-ai-building-with-context.png)

The intended request path is:

1. Ingest source data into Fabric and curate it through bronze, silver, and gold layers.
2. Apply Fabric governance and semantic modeling so approved data products have clear meaning and ownership.
3. Configure Foundry IQ with an approved knowledge source, such as Azure AI Search, and connect an agent to the required tools and model.
4. Serve grounded, read-only answers to authorized users; evaluate quality and safety before expanding access.

The Zero Trust view below highlights the identity, network, and data boundaries that the demo should preserve. These diagrams describe the target solution, not proof that every integration or control has been configured.

![Zero Trust architecture for Fabric and Foundry](docs/assets/images/zero-trust-fabric-foundry.png)

## What the infrastructure deploys

The infrastructure templates provision the Azure foundation for Microsoft Foundry, including its project, virtual network, private endpoint, and private DNS. An optional dependency profile adds private Storage, Azure AI Search, Cosmos DB, Key Vault, and the supporting private endpoints and DNS links. The profile is opt-in because some components have recurring charges.

The templates provision an optional **Microsoft Fabric capacity** with a configurable SKU. F16 is the current live demo example, not a universal requirement. Select the SKU from workload size, concurrency, Spark/notebook use, refresh/report demand, latency, region/quotas, and cost. The templates do **not** provision Fabric workspaces, data agents, semantic models, Fabric IQ items, a Foundry model deployment, or a configured Foundry IQ knowledge base. Those require tenant/Fabric or Foundry service configuration. The optional Azure dependencies are infrastructure building blocks and are not automatically connected to the Foundry project.

### Row-level security

The architecture treats row-level security (RLS) as a data authorization control, not an application-layer filter. Configure RLS in the actual Fabric semantic model or other supported data service, define the effective identity and roles, and test permitted and denied users through the complete MCP, Foundry, and application path. RLS is item or service specific: workspace access, data-agent permissions, semantic-model roles, source permissions, and RLS do not replace one another. A shared service or maker identity can expose its own result set; use a supported delegated identity when the answer must follow the signed-in user's RLS scope.

### Foundry, Purview, and end-user identity tracking through APIM

When APIM uses a managed identity for backend authentication, that identity identifies the gateway service to Foundry or Azure. It does not automatically identify the signed-in application user. Preserve both identities:

- Keep the Entra end-user identity and validated claims at the application/APIM boundary.
- Use APIM managed identity only for supported Foundry/Azure backend authentication.
- Add a privacy-approved correlation ID and supported end-user identifier or claim to Foundry, tracing, and Purview integration payloads.
- Link application, APIM, Foundry, Fabric/MCP, Purview, and Defender/Sentinel records without logging raw tokens or unnecessary sensitive prompts.
- Confirm the selected Purview for AI or audit integration supports Foundry agent data and end-user context; managed identity and gateway routing alone do not guarantee coverage.

### Azure AI Gateway / APIM

Azure API Management is an optional control plane for model and MCP traffic. Use it when the solution needs shared routing across models, quotas, semantic caching, content or tool policies, centralized telemetry, MCP/API governance, or existing enterprise API controls. A direct single-model Foundry agent does not require APIM. When present, APIM is a separate identity and network hop; it does not replace Fabric item permissions, Foundry authorization, or private networking.

### Microsoft Fabric capacity, medallion, semantic model, and ontology

The infrastructure profiles include an opt-in **Microsoft Fabric capacity** for tenant-scale Fabric workloads. Choose `-FabricCapacitySku F16`, `F64`, or another currently supported SKU based on workload and cost. The capacity is a compute resource, not a complete workspace or data platform. Add the capacity by previewing or applying with `-IncludeFabricCapacity`; the wrapper assigns the current Entra identity as an administrator unless `-FabricCapacityAdminMember` is supplied.

After capacity creation, Fabric administration must assign the capacity to an approved workspace and create the medallion foundation (Bronze, Silver, Gold), OneLake or warehouse/lakehouse items, Power BI semantic model, RLS, and ontology/ontology-source items as appropriate. Azure Resource Manager templates do not create these tenant/Fabric objects. Fabric capacity incurs recurring charges that vary by SKU.

Repository-ready synthetic demo assets are included:

- [Fabric medallion ML notebook](demo/fabric_medallion_ml.ipynb) creates synthetic Bronze/Silver/Gold data and Isolation Forest anomaly flags.
- [Power BI report specification](demo/powerbi/report-spec.json), [DAX measures](demo/powerbi/measures.dax), and [synthetic RLS roles](demo/powerbi/rls-roles.dax) define the Executive Overview report.
- [Copilot Studio agent instructions](demo/copilot-studio-agent-instructions.md) define read-only Fabric tool behavior.

These assets are repository deliverables, not evidence that the tenant-level Fabric workspace, capacity, semantic model, report, ontology, data agent, or Copilot Studio agent is live.

### Model migration and retirement

Every production Foundry model deployment has a lifecycle and retirement date. Migrate through [Microsoft Foundry's six-phase process](https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/model-migration#migrate-before-the-retirement-date): **Discover, Assess, Adapt, Validate, Roll out, Retire**.

```mermaid
flowchart LR
  D[Discover: schedule, owner, runway] --> A[Assess: target, region, quota, cost]
  A --> AD[Adapt: prompts, tools, schemas, code]
  AD --> V[Validate: frozen dataset and rubric]
  V --> R[Roll out: staged traffic and monitoring]
  R --> X[Retire: decommission old deployment]
```

Pay-as-you-go deployments can be auto-upgraded according to `versionUpgradeOption`; `NoAutoUpgrade` means the deployment stops working at retirement. Provisioned deployments require an in-place or side-by-side migration, and batch deployments use side-by-side. Replacement availability and retirement dates are not a substitute for a migration plan. Retirement dates are not extendable.

See [Infrastructure templates](docs/infrastructure.md) for deployment steps, cost considerations, security boundaries, and the Bicep alternative. Terraform and Bicep are separate deployment paths; do not apply both to the same resource group.

## Azure Demo environment deployed

The Terraform profile has been applied to the demo resource group in the connected Azure subscription. The Azure resource group contains the Foundry foundation, private agent dependencies, Fabric capacity, Purview, model deployments, private endpoints, private DNS, and supporting network interfaces. The live Terraform preview reported 0 resources to add, 0 resources to destroy, and 4 in-place public-network configuration changes on Storage, Search, Cosmos DB, and Key Vault. A complete resource inventory and teardown procedure are documented in [Infrastructure templates](docs/infrastructure.md).

![Live Azure resource group visualizer](docs/assets/images/rg-fabric-ai-foundry-resource-visualizer.png)

| Deployed component | Region | Verified configuration |
| --- | --- | --- |
| Microsoft Foundry account and project | East US 2 | Account private access is disabled; local authentication is disabled. |
| Virtual network and subnets | East US 2 | Separate delegated agent-runtime and private-endpoint subnets; network security groups are present. |
| Azure Storage | East US 2 | LRS; public access and shared-key authentication are disabled; private endpoint approved. |
| Azure AI Search Basic | East US | Public access and local authentication are disabled; private endpoint approved. East US 2 lacked capacity during provisioning, so Search was deployed in East US while its private endpoint remains in the VNet region. |
| Azure Cosmos DB for NoSQL | East US 2 | Serverless; public access and local authentication are disabled; private endpoint approved. |
| Azure Key Vault | East US 2 | Azure RBAC, purge protection, and public access disabled; private endpoint approved. |
| Microsoft Fabric capacity F16 | Active in Central US | F16 `fabric4de67ff8b9f58` is live in Central US and managed in Terraform state. East US 2 and East US quota attempts were unavailable; the module supports `-FabricCapacityLocation` and `-FabricCapacitySku` for another region/SKU. |
| Foundry GPT-6 Luna deployment | Running | Deployment `gpt6luna-demo` uses `gpt-6-luna` version `2026-09-22`, Global Standard capacity 1, and public demo network access enabled. |
| Foundry embedding deployment | Running | Deployment `text-embedding-3-large` is live as Standard version 1 and is available for search/vector workloads. |
| Foundry prompt agent | Active | `FabricAIMedallionDemo` uses `gpt6luna-demo`, Responses protocol, and a managed agent instance identity. The deployment is ready for the next live test. |
| Fabric semantic model | Live | `FabricAIMedallionSemanticModel` is a Direct Lake model over the Gold `goldmovesummary` table. |
| Fabric report | Live | `Fabric Move Exception Report` is connected to `FabricAIMedallionSemanticModel` and uses the repository report specification. |
| Fabric Data Agent | Published | `FabricAIMedallionDataAgent` has a staging/Gold semantic-model source definition and published description. |
| Purview | Live account | `pv-4de67ff8b9f58` is provisioned with public network disabled. Fabric DLP policy activation remains a Purview-portal tenant step. |
| Private networking | Global DNS zones linked to the East US 2 VNet | All five private endpoints report `Succeeded`/`Approved`; all seven private DNS links report `Completed`. |

![Live current Foundry model deployments](docs/assets/images/foundry-current-model-deployments.png)

[![Watch the holistic infrastructure walkthrough](docs/assets/images/foundry-live-deployments-guide-preview.png)](https://cloud2br-msftlearninghub.github.io/Azure-OnSite-Fabric-AI/#holistic-demo-walkthrough)

This is a working foundation with live Azure dependencies, an F16 capacity/workspace, Fabric demo items, and live `gpt6luna-demo` and `text-embedding-3-large` model deployments. Semantic models/reports, Fabric data agents, ontology, Purview policies, Foundry agents/tool connections, Copilot Studio, and Fabric IQ/Foundry IQ knowledge bases remain tenant or service configuration. Do not treat the target architecture above as proof these remaining integrations are live.

The images on this page are architecture diagrams, not portal screenshots. Live Azure identifiers, subscription/tenant details, endpoint addresses, and private IPs are intentionally omitted from this public repository.

**Cost note:** Foundry, Azure AI Search Basic, Cosmos DB usage, Storage, Key Vault, and private endpoints can incur charges. Review current Azure pricing and monitor the subscription; the templates do not automatically shut resources down.

## Documentation

The site is built with [Material for MkDocs](https://squidfunk.github.io/mkdocs-material/) and deployed to GitHub Pages. To build locally, install `mkdocs-material` in a Python environment and run `mkdocs build --strict`; use `mkdocs serve` for local preview.

For official guidance and support, refer to the Microsoft documentation linked throughout the guides.
