# Infrastructure templates

The Bicep template in `bicep-infrastructure/src/main.bicep` and the Terraform root module in `terraform-infrastructure/src/` provision the same private Microsoft Foundry foundation. Both paths create:

- A Microsoft Foundry account with local key authentication and public network access disabled.
- A Foundry project with a system-assigned managed identity.
- A virtual network with a delegated `/24` agent-runtime subnet and a separate private-endpoint subnet.
- A private endpoint for the Foundry account and linked private DNS zones for its Cognitive Services, OpenAI, and Foundry service endpoint suffixes.

The deployment script can also create optional private Foundry Agent Service dependencies when passed `-IncludeAgentDependencies`:

- Standard locally redundant Azure Storage with shared-key access disabled.
- Azure AI Search Basic for a future Foundry IQ/vector-store configuration.
- Azure Cosmos DB for NoSQL in serverless mode for agent state.
- Azure Key Vault using Azure RBAC and purge protection.
- A private endpoint and linked private DNS zone for each dependency.

## Live resource inventory

The live Terraform demo resource group is `rg-fabric-ai-foundry` in subscription `430dbb27-8065-46a4-b8f0-e821977b023b`. It contains Azure resources across the following control planes:

| Control plane | Live resources documented |
| --- | --- |
| Foundry | Account `fa-4de67ff8b9f58`, project `fabric-ai-4de67ff8b9f58`, private endpoint, model deployments `gpt6luna-demo` and `text-embedding-3-large`, and prompt agent `FabricAIMedallionDemo` |
| Network and DNS | VNet `vnet-foundry-4de67ff8b9f58`, agent-runtime and private-endpoint subnets, three Foundry DNS zones, and four agent-dependency DNS zones with VNet links |
| Agent dependencies | Storage `st04dba90dc34d02ec123c`, Search `search-04dba90dc34d02ec123c`, Cosmos DB `cosmos-04dba90dc34d02ec123c`, Key Vault `kv-04dba90dc34d02ec123c`, and private endpoints for each service |
| Fabric | F16 capacity `fabric4de67ff8b9f58` in Central US and workspace `Fabric AI Demo` |
| Governance | Purview account `pv-4de67ff8b9f58` in East US 2 |

Tenant/Fabric items are separate from the Azure resource group: Bronze, Silver, and Gold lakehouses, an Environment, Medallion ML notebook and experiment/model, `FabricAIMedallionSemanticModel`, `Fabric Move Exception Report`, and `FabricAIMedallionDataAgent`. Foundry agent identities and role assignments are service configuration and must be reviewed separately from Azure Resource Manager resources.

Before teardown, retain any logs, reports, model outputs, or Fabric items required outside this demo. The final live preview found no drifted resources to add or remove, but it did detect four intended public-network configuration differences in Storage, Search, Cosmos DB, and Key Vault.

## Teardown

Use the existing Terraform state rather than deleting the resource group without a state cleanup:

```powershell
Set-Location terraform-infrastructure/src
$statePath = Join-Path $env:LOCALAPPDATA 'TerraformState\Azure-OnSite-Fabric-AI\terraform.tfstate'
terraform init -input=false -reconfigure -backend-config="path=$statePath"
terraform plan -destroy -input=false `
  -var="subscription_id=430dbb27-8065-46a4-b8f0-e821977b023b" `
  -var="resource_group_name=rg-fabric-ai-foundry" `
  -var="location=eastus2" `
  -var="deploy_agent_dependencies=true" `
  -var="deploy_fabric_capacity=true" `
  -var="fabric_capacity_location=centralus" `
  -var="fabric_capacity_sku=F16" `
  -var="deploy_fabric_workspace=true" `
  -var="fabric_workspace_name=Fabric AI Demo" `
  -var="deploy_foundry_model=true" `
  -var="deploy_foundry_embedding=true" `
  -var="deploy_purview=true"
terraform destroy -input=false -auto-approve
```

Then verify and delete the resource group explicitly if it remains:

```powershell
az resource list --resource-group rg-fabric-ai-foundry --subscription 430dbb27-8065-46a4-b8f0-e821977b023b --output table
az group delete --name rg-fabric-ai-foundry --subscription 430dbb27-8065-46a4-b8f0-e821977b023b --yes --no-wait
```

## Optional Microsoft Fabric capacity

Fabric SKU selection is workload-based, not a fixed requirement for every demo or production platform. F16 is only this repository's current live example; the workload, concurrency, data volume, refresh pattern, Spark/notebook use, streaming, Power BI, and cost target determine whether F2, F4, F8, F16, F32, F64, or another currently supported F SKU is appropriate.

Use `-IncludeFabricCapacity` and `-FabricCapacitySku` to add a Microsoft Fabric capacity through the same Bicep or Terraform profile. A capacity is an Azure Resource Manager resource; it provides paid Fabric compute capacity on which a workspace can later be assigned.

```powershell
.\infra\deploy.ps1 -Engine terraform -ResourceGroupName rg-fabric-ai-foundry -IncludeFabricCapacity
.\infra\deploy.ps1 -Engine terraform -ResourceGroupName rg-fabric-ai-foundry -IncludeFabricCapacity -Apply
.\infra\deploy.ps1 -Engine terraform -ResourceGroupName rg-fabric-ai-foundry -IncludeFabricCapacity -FabricCapacitySku F64 -Apply
```

The wrapper uses the current Entra user's object ID as the capacity administrator unless `-FabricCapacityAdminMember` supplies a different Entra user or service-principal object ID. Fabric capacity creation incurs recurring charges and may require tenant/subscription eligibility and quota. Verify current capacity availability and pricing before applying.

Add `-IncludeFabricWorkspace` only after the signed-in Fabric user has an active license and Fabric tenant entitlement. The workspace is optional and separate from the selected Fabric capacity:

```powershell
.\infra\deploy.ps1 -Engine terraform -ResourceGroupName rg-fabric-ai-foundry -IncludeFabricCapacity -FabricCapacitySku F16 -IncludeFabricWorkspace -FabricCapacityLocation centralus -FabricWorkspaceName "Fabric AI Demo" -Apply
```

The deployment wrapper now preflights Microsoft Graph before workspace creation. In the initial environment, the tenant account had no assigned Microsoft 365/Fabric licenses and Microsoft Fabric redirected it to free-license signup. After successful trial signup, Microsoft Graph reports the Fabric free-trial SKU. This is not the same as Azure subscription access or Fabric capacity administration.

The live demo workspace is `Fabric AI Demo`, assigned to F16 capacity `fabric4de67ff8b9f58` in Central US. The live workspace contains Bronze, Silver, and Gold lakehouses, an Environment, a Medallion ML notebook, an ML experiment, and an ML model. The notebook was uploaded and its Spark job completed through the Fabric Job Scheduler.
Microsoft Purview account `pv-4de67ff8b9f58` is live in East US 2 with public network disabled. A Fabric DLP policy and sensitivity labels remain tenant/portal configuration.

Foundry account `fa-4de67ff8b9f58` and project `fabric-ai-4de67ff8b9f58` are live in East US 2 with public network access disabled. Live deployment `gpt6luna-demo` uses `gpt-6-luna`, version `2026-09-22`, Global Standard SKU, and capacity 1. Deploy or preserve it with:

```powershell
.\infra\deploy.ps1 `
  -Engine terraform `
  -ResourceGroupName rg-fabric-ai-foundry `
  -IncludeFoundryModel `
  -Apply
```

A second live serverless deployment is `text-embedding-3-large`, model version 1, with Standard deployment status and no policy added. Deploy or preserve it through the same IaC entry point with:

```powershell
.\infra\deploy.ps1 `
  -Engine terraform `
  -ResourceGroupName rg-fabric-ai-foundry `
  -IncludeFoundryEmbedding `
  -Apply
```

Live prompt agent `FabricAIMedallionDemo` uses `gpt6luna-demo`, the Responses protocol, and a managed agent instance identity. Deploy or test it with:

```powershell
.\infra\deploy.ps1 `
  -Engine terraform `
  -ResourceGroupName rg-fabric-ai-foundry `
  -IncludeFoundryAgent `
  -Apply
```

The agent script temporarily enables Foundry public network access, creates or finds the agent, tests one Responses request, and restores public network access to Disabled.

## Demo public-access profile

For a simple public demo, the Terraform and Bicep templates enable public network access by default for Foundry/Cognitive Services, Storage, Azure AI Search, Cosmos DB, Key Vault, and Purview. Private endpoints and private DNS zones remain documented and provisioned as defense-in-depth dependencies, but public access is not disabled solely to simplify or troubleshoot the demo.

Set `enable_demo_public_access=false` in Terraform or `enableDemoPublicAccess=false` in Bicep to switch to private-only defaults. The laptop-IP allowlist can then be enabled separately with `-IncludeClientIpAllowlist`.

Live demo status:

| Resource | Public demo state |
| --- | --- |
| Foundry/Cognitive Services | Public network enabled with `Allow` ACL in the demo profile |
| Azure AI Search | Public network enabled with no IP restriction in the demo profile |
| Storage, Cosmos DB, and Key Vault | Azure policy/service state may keep public network access disabled; private endpoints remain the fallback |
| Purview | Remains private-only; Microsoft tenant or policy returned a blocking 409 for public activation |

## Laptop public IP allowlist

Use `-IncludeClientIpAllowlist` with the deployment wrapper to detect the laptop's active public IPv4 address and configure supported resource firewalls dynamically:

```powershell
.\infra\deploy.ps1 `
  -Engine terraform `
  -SubscriptionId $env:AZURE_SUBSCRIPTION_ID `
  -ResourceGroupName rg-fabric-ai-foundry `
  -IncludeClientIpAllowlist `
  -Apply
```

The deployment wrapper detects the active public IPv4 address of the laptop and passes `laptopPublicIpAddress` or `laptop_public_ip_address` into the selected IaC template. Terraform and Bicep update supported network rules for Foundry/Cognitive Services, Azure AI Search, Cosmos DB, Key Vault, and Storage as part of deployment. Re-run after reconnecting to a new network or VPN. Pass `-ClientIpAddress <IPv4>` to override automatic detection. The detected address is supplied at apply time and is not committed to repository files or variable examples.

The live resource group was configured with the active laptop IP for the supported resources that accepted the update. Purview and private-endpoint resources remain private-only. Cosmos DB may retain an Azure exclusive update lock temporarily; rerun `configure-laptop-ip.ps1` after the lock clears.

![Live Foundry prompt agent status](assets/images/foundry-agent-live-status.png)

Microsoft Purview account `pv-4de67ff8b9f58` is live in East US 2 with public network access disabled. Its DLP policy is not active until configured in the Purview portal and assigned to `Fabric AI Demo`.

![Live Azure resource group visualizer](assets/images/rg-fabric-ai-foundry-resource-visualizer.png)

The overview shows the Azure resources in `rg-fabric-ai-foundry`; Fabric workspace items such as lakehouses, semantic models, reports, and data agents are tenant-level SaaS artifacts and are displayed separately from this Azure resource-group inventory.

![Fabric + Foundry live demo architecture](assets/images/fabric-ai-demo-live-architecture.png)

To resolve it:

1. Confirm whether the intended Microsoft 365/Fabric license belongs to the personal Microsoft 365 profile, the MngEnv tenant account, or another tenant.
2. If a license belongs to a different tenant or profile, sign in to the browser and Azure CLI to that tenant; do not copy the personal Microsoft 365 identity into Azure role assignments as an assumed guest identity.
3. Ask the tenant administrator to assign a supported Fabric/Microsoft 365 license to the user who will run and own the workspace.
4. Open [Microsoft Fabric](https://app.fabric.microsoft.com), sign in with the licensed identity, and complete [Fabric free/trial signup](https://app.fabric.microsoft.com) only if organizational policy and terms permit it.
5. Verify that the same tenant account can create a workspace and that the MngEnv tenant enables the required Fabric tenant settings.
6. Re-run the command above. The wrapper stops before Terraform with an explicit identity/license diagnostic if the account still has no assigned tenant license.

### Start the 60-day Microsoft Fabric trial

Use the approved screenshot below for the account signup step:

![Microsoft Fabric trial signup screenshot](assets/images/fabric-free-trial-signup-final.png)

1. Open [Microsoft Fabric](https://app.fabric.microsoft.com). Sign in with the tenant identity that will own the demo, not with an unrelated personal or Azure-only identity.
2. Open the account manager in the upper-right area of the Fabric portal.
3. Select **Start trial** or **Activate your 60-day free Fabric trial**.
4. Complete the organization/account signup form. Do not put a password, license key, or private account data in repository files or screenshots.
5. Review the available **Trial capacity regions** and accept the home region or choose an approved location that matches the data-residency requirement.
6. Confirm activation. Microsoft documents a standard 60-day free trial with one Fabric trial capacity; the prompt may initially show 4 CU and allow an eligible increase to 64 CU.
7. Open **OneLake catalog > Govern > Capacities** or the account manager to verify the trial capacity and remaining duration.
8. Create or assign the demo workspace to the trial capacity. Verify **Workspace settings > License info / Capacity** shows the trial capacity.
9. Add the required tenant settings and workspace roles. A trial is a capacity for Fabric items; it does not automatically grant Azure subscription administration or Foundry permissions.
10. Schedule migration before expiration. When a trial ends, workspaces assigned to it are reassigned and non-Power BI Fabric items can become unusable; Microsoft documents a 14-day save window to move content to a paid F or P capacity.

No credit card is required for the Microsoft Fabric free trial at signup. Trial access, tenant policy, capacity region, OneLake storage, and feature availability still require current verification. Microsoft tenants can disable trials.

Official reference: [Fabric trial capacity](https://learn.microsoft.com/en-us/fabric/fundamentals/fabric-trial) and [Microsoft Fabric getting started](https://www.microsoft.com/en/microsoft-fabric/getting-started).

The confirmation step can be documented without exposing the signed-in username:


### Repeat the Fabric demo item creation

After the workspace exists and is assigned to the selected Fabric SKU or a trial capacity, use:

```powershell
.\infra\create-fabric-demo.ps1 `
  -SubscriptionId <subscription-id> `
  -WorkspaceName "Fabric AI Demo"
```

To upload the notebook and run it on Fabric Spark:

```powershell
.\infra\create-fabric-demo.ps1 `
  -SubscriptionId <subscription-id> `
  -WorkspaceName "Fabric AI Demo" `
  -RunNotebook
```

The script is idempotent: it checks existing workspace items and creates only missing lakehouses, Environment, Notebook, ML experiment, and ML model resources. It does not assign Azure RBAC, create Purview policies, create a Power BI report, configure Foundry, or grant RLS/CLS/OLS permissions.

The Fabric capacity location is separate from the Azure Foundry/network location. Use `-FabricCapacityLocation` to pin a region. If a region reports quota or availability limits, stop and select another supported Fabric capacity region rather than assuming East US 2 is available:

```powershell
.\infra\deploy.ps1 -Engine terraform -ResourceGroupName rg-fabric-ai-foundry -IncludeFabricCapacity -FabricCapacityLocation eastus
.\infra\deploy.ps1 -Engine terraform -ResourceGroupName rg-fabric-ai-foundry -IncludeFabricCapacity -FabricCapacityLocation centralus
```

For Terraform applies without an explicit `-FabricCapacityLocation`, the wrapper uses this known fallback order: Central US, East US, East US 2, West US 2, and West US 3. It stops at the first region where the selected Fabric SKU is found or successfully created. This is not a duplicate-capacity strategy: an existing live capacity is detected and reused. Central US currently hosts the active F16 in this demo, so the wrapper does not create another regional capacity.

The Bicep template and ARM template create Azure infrastructure only; they do not create a Fabric workspace or Fabric items. The Terraform profile additionally follows the proven AzureAD/Fabric Terraform provider pattern: it can create the selected Fabric SKU and a Fabric workspace after capacity activation. Lakehouses, warehouses, medallion items, semantic models, RLS rules, ontology items, and data-agent endpoints remain tenant/Fabric configuration steps.

### Current deployment status

The Azure subscription has the `Microsoft.Fabric` resource provider registered. Terraform follows the proven reference pattern: resolve the active identity to a UPN, create the selected Fabric SKU, wait for an Active capacity, and optionally create the `ws-fabric-ai-<suffix>` workspace.

F16 `fabric4de67ff8b9f58` is the current live example in Central US and is imported into Terraform state. East US 2 and East US quota attempts did not create a capacity, while Central US succeeded. The workspace step is now separated from Azure capacity creation and requires the signed-in Fabric tenant identity to have active entitlement. Existing Foundry, VNet, private endpoint/DNS, Search, Storage, Cosmos DB, and Key Vault resources remain deployed.

The optional profile is **not enabled by default** because Azure AI Search Basic, private endpoints, Cosmos DB usage, storage, and Key Vault can incur recurring charges. It creates private resource foundations. The current Foundry chat deployment `gpt6luna-demo` is managed with `-IncludeFoundryModel`; the optional embedding deployment `text-embedding-3-large` is managed with `-IncludeFoundryEmbedding`. Capability hosts/connections and agent network injection remain separate and may be immutable after creation. Review the [Standard Agent setup](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/standard-agent-setup) and [capability host constraints](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/capability-hosts) before wiring resources to a project.

Azure AI Search is placed in `eastus` by default, independently of the Foundry/network region (`eastus2` by default), so it can be moved if a region lacks capacity. Its private endpoint remains in the VNet region. Override the Search location with `-AgentSearchLocation` when using the deployment wrapper.

Fabric capacity/workspaces, lakehouses, notebooks, semantic models, reports, data agents, and Fabric IQ items are mixed SaaS/Azure resources. The live demo currently includes F16, the Fabric workspace, lakehouses, Environment, notebook, ML experiment/model items, and Spark notebook runs. Semantic models, reports, ontology, data-agent publication, and Copilot Studio agents require separate tenant/Fabric configuration. Foundry IQ functionality also needs explicit Search/knowledge-base configuration.

## Live Fabric artifacts and Purview integration

The repository scripts and API runs created and verified:

| Artifact | Live state |
| --- | --- |
| Workspace | `Fabric AI Demo`, assigned to F16 `fabric4de67ff8b9f58` |
| Lakehouses | `Bronze`, `Silver`, and `Gold` |
| Gold Delta tables | `BronzeMoveEvents`, `SilverMoveEvents`, and `GoldMoveSummary` |
| Direct Lake semantic model | `FabricAIMedallionSemanticModel` |
| Executive report | `Fabric Move Exception Report`, connected to the live Direct Lake semantic model |
| Notebook and Environment | `Fabric AI Medallion ML` attached to `Fabric AI Environment` and Gold lakehouse for Spark execution |
| ML experiment/model | `MoveExceptionExperiment` and `IsolationForest` |
| Foundry model | `gpt6luna-demo`, `gpt-6-luna` version `2026-09-22`, Running |
| Foundry embedding | `text-embedding-3-large`, model version 1, Running |
| Data Agent | `FabricAIMedallionDataAgent`, staging definition and published description updated |

![Live current Foundry model deployments](assets/images/foundry-current-model-deployments.png)

The live `Fabric Move Exception Report` is connected to `FabricAIMedallionSemanticModel`. Repeat the Fabric workspace, lakehouse, semantic-model, and report provisioning with:

```powershell
.\infra\deploy.ps1 -Engine terraform -ResourceGroupName rg-fabric-ai-foundry -IncludeFabricDemo -Apply
```

The script is idempotent and reads or creates the named Fabric artifacts. Repository source specifications are stored in [report-spec.json](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/powerbi/report-spec.json), [measures.dax](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/powerbi/measures.dax), and [rls-roles.dax](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/powerbi/rls-roles.dax). Semantic-model measures and RLS require tenant-level XMLA/semantic-model configuration or the approved Fabric UI; the files document the intended model and access rules but do not replace a live DAX/RLS deployment.

### Purview account and Fabric DLP policy

Purview can govern labels and DLP for supported Fabric/Power BI items, but Purview DLP policy configuration is primarily performed in the Microsoft Purview portal and is not equivalent to creating a Purview account. The infrastructure can provision an account; the tenant administrator must configure and enable the workspace policy.

Deploy an optional Purview account:

```powershell
# Terraform
.\infra\deploy.ps1 -Engine terraform -ResourceGroupName rg-fabric-ai-foundry -IncludePurview -Apply

# Bicep
.\infra\deploy.ps1 -Engine bicep -ResourceGroupName rg-fabric-ai-foundry -IncludePurview -Apply
```

Then in the Purview portal:

1. Confirm the tenant has appropriate sensitivity-label, DLP, and Fabric/Power BI licensing.
2. Open **Data Loss Prevention > Policies** and create a **Custom** policy.
3. Select the **Fabric and Power BI workspaces** location.
4. Add `Fabric AI Demo` explicitly, rather than relying on “all workspaces,” unless broad coverage is approved.
5. Choose sensitivity labels or sensitive information types for the synthetic or real data model.
6. Configure alert and block actions according to owner and security approval.
7. Test with synthetic PII and a permitted, denied, and synthetic privileged identity.
8. Allow policy propagation time, review audit/DLP activity, and verify RLS/CLS/OLS remain separate controls.

Purview account deployment does not activate DLP or sensitivity labeling. Fabric items, workspace permissions, RLS/CLS/OLS, Purview labels, DLP policy, and Foundry identity context are separate.

## Azure AI Gateway with Azure API Management

Azure API Management (APIM) is an optional AI gateway control plane for model and MCP traffic. Add it when the solution needs shared routing across models, load balancing, token or request quotas, semantic caching, content or MCP tool policies, centralized tracing, or enterprise API governance. A direct, low-volume Foundry agent does not require APIM.

Place the gateway deliberately:

1. The application or agent authenticates to APIM using an approved application, subscription, or managed identity.
2. APIM applies backend selection, quotas, caching, safety, MCP/API, and tracing policies.
3. APIM connects to the selected Foundry model or tool with a least-privileged backend identity.
4. Foundry, Fabric, and the source enforce their own permissions again; APIM does not grant or replace them.

APIM deployment, tier selection, private connectivity, policies, and data handling are workload-specific. Review region support, pricing, backend authentication, logging of prompts and results, private DNS and endpoints, and managed identity. Do not deploy APIM solely for a single direct model call. For current gateway capabilities, see [AI gateway capabilities in Azure API Management](https://learn.microsoft.com/en-us/azure/api-management/genai-gateway-capabilities).

## Per-request token usage in Foundry diagnostics

![Foundry per-request token usage diagnostic flow](assets/images/foundry-per-request-token-usage.png)

Enable a diagnostic setting on the Foundry resource and select **Azure OpenAI Request Usage** plus **Request and Response Logs** where supported. Send records to Log Analytics for KQL and Azure Storage for JSON audit/archive.

The diagnostic record provides model and deployment names, prompt/completion tokens, prompt-cache reads and cache writes, short/long-context fields, streaming mode, latency, and caller object ID where available. Azure OpenAI Request Usage fields are arrays or null and one record is not guaranteed to represent a unique request.

Use diagnostic usage for cost/capacity analysis, cache and latency tuning, deployment/model attribution, and supported caller investigation. Diagnostics do not grant authorization or replace Purview DLP. Restrict log workspace/storage access and retention, and avoid storing unnecessary prompt or response content.

Official reference:

- [Enable diagnostic logging for Microsoft Foundry](https://learn.microsoft.com/en-us/azure/foundry/how-to/diagnostic-logging)
- [Azure OpenAI monitoring data reference](https://learn.microsoft.com/en-us/azure/foundry/openai/monitor-openai-reference)

## Foundry, Purview, and end-user identity correlation

APIM managed identity is a backend authentication identity for the gateway. It is not the signed-in user's identity and cannot by itself create end-user audit records in Foundry or Purview. When the application requires end-user tracking, use a separate design:

- Authenticate and validate the user at the application and APIM boundary.
- Use APIM managed identity for Foundry/Azure backend authentication only.
- Send a privacy-approved end-user correlation value or supported claim through the gateway and downstream tracing.
- Correlate APIM Application Insights, Foundry, Fabric/MCP, and Purview records with a request/session ID.
- Confirm that the selected Purview for AI, Defender, Agent 365, Fabric, and Sentinel integrations expose the required end-user and agent context.
- Minimize, redact, and set retention for prompts and tool results; never store raw tokens or unnecessary personal data.

The agent subnet is only network groundwork. The Foundry account's public access is disabled, so clients need private network connectivity and working DNS to use the Foundry endpoint.

## Prerequisites

- Azure CLI and an authenticated identity with permission to deploy the account, project, network, private DNS, and private endpoint.
- An Azure subscription with Microsoft.CognitiveServices and Microsoft.Network registered.
- If using Fabric capacity, register `Microsoft.Fabric` and activate Microsoft Fabric for the tenant.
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

To preview the additional customer-managed resources, include the opt-in flag. Review the Search tier and private endpoint additions before applying:

```powershell
.\infra\deploy.ps1 -Engine bicep -ResourceGroupName rg-fabric-ai-foundry -IncludeAgentDependencies
.\infra\deploy.ps1 -Engine bicep -ResourceGroupName rg-fabric-ai-foundry -IncludeAgentDependencies -Apply
```

Use the same `-IncludeAgentDependencies` option with `-Engine terraform`. Omit it to preview or deploy only the original Foundry/network foundation.

Use the equivalent Terraform path with `-Engine terraform`. The wrapper checks the selected subscription, creates the resource group only when it is absent, and passes the subscription ID in memory to Terraform. The ID is not embedded in either template or committed configuration. On Windows, the wrapper keeps Terraform state outside the clone at `%LOCALAPPDATA%\TerraformState\Azure-OnSite-Fabric-AI\terraform.tfstate`, so deleting or recloning the repository does not discard the deployed-resource state. Keep this local state protected and backed up; do not publish state or plan files. For a shared team deployment, configure a secured remote state backend instead.

The deployment wrapper also:

- Registers the required Azure resource providers during `-Apply`; preview mode does not change provider registration.
- Registers `Microsoft.Fabric` automatically when `-IncludeFabricCapacity` is used.
- Prevents `-Engine bicep -Apply` from targeting a resource group already managed by this repository's Terraform local state.
- For `-IncludeFabricCapacity`, asks Azure AD for the signed-in user's object ID in Bicep mode; Terraform uses the provider identity or the optional `-FabricCapacityAdminMember` value.

The existing resource group's location and tags are not modified. The `-Location` value is used for resources created by this deployment and for a resource group only when the wrapper creates it. Change the default address prefixes before deployment if they overlap an existing network. The wrapper's default behavior is preview-only; `-Apply` is the explicit deployment switch.

## Bicep demo approach

Use Bicep as an alternative deployment engine for the same private Foundry foundation. It makes a good demo of declarative Azure Resource Manager deployment:

1. Authenticate and select the intended subscription.
2. Review the template parameters and ensure the VNet address range does not overlap the demo environment.
3. If you want a preview-only run, create or select the resource group first, then run `.\infra\deploy.ps1 -Engine bicep -ResourceGroupName <demo-resource-group> -Location eastus2`. The wrapper runs Azure `what-if` and does not create resources.
4. After reviewing the preview, rerun with `-Apply`. If the resource group is missing, the wrapper creates it, runs `what-if`, then deploys the Bicep template.
5. Verify the Foundry account has public network access and local key authentication disabled, and that the private endpoint is approved.
6. Deploy a model and connect the approved Fabric data agent/MCP endpoint as separate, explicit demo steps; this starter template does not create them.

Terraform and Bicep are alternatives, not layers to apply together. Their deterministic resource-name suffixes are different. Applying Bicep to the Terraform resource group therefore creates a second independent set of resources; use a separate demo resource group when demonstrating both engines.

## Important limitations

- A Foundry private endpoint controls inbound access; it does not itself configure agent outbound network restrictions or prove private DNS reachability from a client network.
- Foundry, network, Azure AI Search Basic, and private endpoints can incur recurring Azure charges. Cosmos DB is serverless but usage and storage are billable; Storage and Key Vault usage can also incur charges. Review current pricing and the full provider preview before applying.
- A model is not deployed automatically. Model availability and quota vary by subscription, region, and model.
- Flex processing is preview and request-level. Use `service_tier="flex"` only on supported models for delay-tolerant work; it is not a separate deployment, no Flex/SLA guarantee applies, Flex and Standard share quota, and a capacity-rejected request is not billed. Implement bounded retry and explicit Standard fallback only where the cost/latency tradeoff is approved.
- Hosted-agent managed compute is not provisioned by these ARM/Terraform templates. Deploying custom hosted-agent code requires a container image, Azure Container Registry/project setup, hosted-agent protocol configuration, a dedicated agent identity, and optional session/network/tool configuration.
- Model deployments are subject to retirement. Before accepting a model or deployment, assign an owner and add the official retirement date to operations planning. Follow the six phases in [Model migration: upgrade or switch models in Microsoft Foundry](https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/model-migration#migrate-before-the-retirement-date): Discover, Assess, Adapt, Validate, Roll out, and Retire.
- Fabric integration is not configured by these templates. Connect only after identifying the Fabric workspace/data agent, supported authentication, and network path.
- Standard Agent Service setup still needs capability settings, resource connections, project-identity roles, a compatible model, and agent setup. Confirm the current Cosmos DB throughput requirements and cost before enabling it.
- Row-level security is outside these Azure templates. Configure RLS in the actual Fabric semantic model or supported data service, record whether the MCP/agent connection is delegated or shared, and test permitted and denied identities through the complete tool and response path.

For private endpoint and agent subnet requirements, see [Foundry private networking](https://learn.microsoft.com/azure/foundry/agents/how-to/virtual-networks) and [Standard Agent setup](https://learn.microsoft.com/azure/foundry/agents/concepts/standard-agent-setup).
