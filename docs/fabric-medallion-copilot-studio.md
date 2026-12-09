# Fabric medallion workshop: configurable Fabric capacity, data agent, Foundry, and Copilot Studio

**Atlanta, USA** | Configurable Fabric capacity and AI-agent walkthrough

This guide builds the complete architecture in the existing Azure resource group `rg-fabric-ai-foundry`. The Azure templates may create a configurable Microsoft Fabric capacity, but a Fabric workspace, lakehouse or warehouse, medallion items, semantic model, ontology, data agent, and Copilot Studio agent are tenant-level Fabric/Power Platform configuration.

## Target architecture

The foundry route uses the published Fabric data agent as a specialist tool for an AI Foundry agent.

![Fabric medallion architecture with Foundry agent](assets/images/fabric-medallion-foundry-route.png)

The Copilot Studio route uses the same governed Fabric foundation and data agent, with a Copilot Studio agent as the application experience.

![Fabric medallion architecture with Copilot Studio agent](assets/images/fabric-medallion-copilot-studio-route.png)

The architecture follows these boundaries:

1. An input source provides data to the Fabric lakehouse or warehouse.
2. Fabric ingests the data into Bronze, Silver, and Gold medallion items.
3. Gold feeds a Power BI semantic model and, where approved, a Fabric ontology or semantic-model tool.
4. The semantic model and Gold data support a Direct Lake report.
5. A published Fabric data agent exposes approved questions to an MCP or Fabric tool integration.
6. An AI Foundry agent or Copilot Studio agent uses that data agent according to the connection identity and permissions.
7. RLS, Purview, private networking, APIM, and human approval remain separate controls.

## Prerequisites

- Azure subscription `<subscription-id>` for the demo.
- Azure resource group `rg-fabric-ai-foundry`.
- A Microsoft Fabric capacity SKU selected for the actual workload and a tenant/Fabric administrator. F16 is the current live demo example, not a required SKU.
- Fabric workspace, Data Engineering and/or Data Warehouse capabilities, and required licenses.
- Microsoft Foundry project already represented in the resource group.
- Copilot Studio environment, tenant feature permissions, and any required Power Platform licensing.
- An approved Entra user or service principal for the Fabric capacity administrator.
- Synthetic or approved data only.

Confirm regional availability and licensing before creation. F16 capacity and Copilot Studio, Foundry, Fabric, Search, Storage, or model usage can incur charges.

## Current Demo environment status { #current-environment-status }

The Azure subscription has `Microsoft.Fabric` registered. Terraform uses the AzureAD/Fabric provider pattern. F16 `fabric4de67ff8b9f58` is live and Active in Central US. The workspace `Fabric AI Demo` is live and assigned to F16. Live items include Bronze, Silver, and Gold lakehouses; Bronze/Silver/Gold Delta tables; a Fabric Environment; an uploaded Isolation Forest notebook; an ML experiment; an ML model; Direct Lake semantic model `FabricAIMedallionSemanticModel`; published Data Agent `FabricAIMedallionDataAgent`; and Foundry prompt agent `FabricAIMedallionDemo`. The agent uses `gpt6luna-demo` with `gpt-6-luna` and a live `text-embedding-3-large` deployment supports embedding use. Spark notebook jobs completed successfully. Foundry account/project and current model deployments are live. Microsoft Purview account `pv-4de67ff8b9f58` is live, while the Fabric DLP policy, Power BI report, ontology, Copilot Studio agent, and Foundry tool publication require separate tenant or UI configuration.

![Fabric + Foundry live demo architecture](assets/images/fabric-ai-demo-live-architecture.png)

![Live Fabric workspace items with owner names blurred](assets/images/fabric-ai-workspace-live-items-sanitized.png)

![Live Foundry prompt agent status](assets/images/foundry-agent-live-status.png)

## Step 1: Create or preview the Fabric capacity

Fabric capacity is sized by workload. Consider the data volume, refresh concurrency, Spark/notebook use, streaming, semantic-model size, expected users, report and API concurrency, latency, and cost. F2/F4/F8 may suit a small or low-concurrency proof, F16 is the current live demo, and F32/F64 or higher SKUs may suit heavier production workloads. Confirm currently supported SKUs and quotas for the selected region.

The repository wrapper supports a configurable Fabric capacity preview. F16 is the current live default and example.

```powershell
$env:AZURE_SUBSCRIPTION_ID = "<subscription-id>"

.\infra\deploy.ps1 `
  -Engine terraform `
  -ResourceGroupName rg-fabric-ai-foundry `
  -IncludeFabricCapacity `
  -FabricCapacitySku F16
```

Choose the Fabric capacity region explicitly when a known capacity exists. If a region reports quota or availability limits, use another supported Fabric region:

```powershell
.\infra\deploy.ps1 `
  -Engine terraform `
  -ResourceGroupName rg-fabric-ai-foundry `
  -IncludeFabricCapacity `
  -FabricCapacityLocation centralus `
  -FabricCapacitySku F16
```

The Terraform wrapper can also use a candidate fallback list when no region is explicit: Central US, East US, East US 2, West US 2, then West US 3. It stops after the first successful or existing selected SKU. Central US is the known live region for this demo; East US 2 and East US returned no usable capacity for the subscription.

Review the Terraform plan. It should create a resource similar to:

```text
Microsoft.Fabric/capacities/fabric<suffix>
SKU: the selected `-FabricCapacitySku`, with F16 shown as the current live example
Tier: Fabric
Location: the selected capacity region
```

To deploy it:

```powershell
.\infra\deploy.ps1 `
  -Engine terraform `
  -ResourceGroupName rg-fabric-ai-foundry `
  -IncludeFabricCapacity `
  -FabricCapacitySku F16 `
  -Apply
```

You can also supply an explicit capacity administrator Entra object ID:

```powershell
.\infra\deploy.ps1 `
  -Engine bicep `
  -ResourceGroupName rg-fabric-ai-foundry `
  -IncludeFabricCapacity `
  -FabricCapacitySku F16 `
  -FabricCapacityAdminMember "<entra-object-id>"
```

Terraform and Bicep templates are provided as alternative deployment options, giving developers flexibility to choose the tooling they prefer. Choose one for the deployment; do not apply both Terraform and Bicep to the same resource group.

## Step 2: Create the Fabric workspace

Before creating the workspace, verify the Fabric user and tenant. The demo was initially blocked until the licensed tenant account completed Fabric free signup. Microsoft Graph now reports the Fabric free-trial SKU assigned in the MngEnv tenant. Personal Microsoft 365 and tenant profile identities can belong to different identity contexts and are not interchangeable.

1. Confirm tenant and license ownership with the Microsoft 365 administrator.
2. Assign the required Fabric/Microsoft 365 entitlement to the approved tenant identity, or intentionally sign in and run Fabric under that licensed tenant identity.
3. Open [Microsoft Fabric](https://app.fabric.microsoft.com) using the licensed identity and complete tenant-appropriate signup if needed.
4. Open **Workspaces**.
5. Select **New workspace**.
6. Enter a demo name such as `Fabric AI Demo`.
7. Add a workspace description and required tags.
8. Open **Workspace settings**.
9. Open **License info** or **Capacity**.
10. Assign the workspace to F16 `fabric4de67ff8b9f58` in Central US.
11. Add only approved workspace members and roles.

To activate a trial:

![Microsoft Fabric trial signup screenshot](assets/images/fabric-free-trial-signup-final.png)

1. Open [Microsoft Fabric](https://app.fabric.microsoft.com) and sign in with the intended tenant identity.
2. Open the account manager and select **Start trial** or **Activate your 60-day free Fabric trial**.
3. Complete account details with approved information. Do not paste private details or screenshots containing them into repository documentation.
4. Review and select an approved trial capacity region.
5. Verify the trial capacity starts under the account manager or **OneLake catalog > Govern > Capacities**.
6. Create `Fabric AI Demo` or a similarly descriptive workspace and assign it to the trial capacity.
7. Remember that the standard trial lasts 60 days unless canceled. Before expiry, assign the workspace to F16 or another supported paid F/P SKU selected for the workload; otherwise non-Power BI Fabric items follow trial expiration and retention rules.
8. If the tenant disables trials or the trial button is missing, ask the Microsoft 365/Fabric administrator to enable the tenant setting or assign a supported Fabric/Power BI entitlement.

Verify the workspace reports the F16 capacity as its capacity source.

## Step 3: Create Bronze, Silver, and Gold

Create OneLake data products using a lakehouse or warehouse.

### Bronze

1. Create a lakehouse for raw or landed data.
2. Create or import synthetic source files.
3. Preserve source fields and ingestion metadata.
4. Do not clean or join at this stage.
5. Record ingestion owner, source, date, and freshness.

Repository handoff: the [synthetic medallion ML notebook](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/fabric_medallion_ml.ipynb) creates the same synthetic Bronze/Silver/Gold structure and an Isolation Forest anomaly flag.

### Silver

1. Create a notebook or pipeline.
2. Standardize names and types.
3. Join only approved sources.
4. Remove or replace synthetic sensitive values.
5. Add quality checks and rejection/error handling.
6. Write validated tables to the Silver layer.

### Gold

1. Create curated dimensional or fact tables.
2. Define business metrics and grain.
3. Create a named data product with an owner and description.
4. Publish only the rows and columns approved for demonstration.

The medallion pattern is optional in physical layout and is a design pattern, not an Azure or Fabric object.

## Step 4: Create and secure a semantic model

1. Open the Gold lakehouse or warehouse.
2. Create or open the semantic model.
3. Add relationships between the approved fact and dimension tables.
4. Define measures such as net revenue, count, or exception status.
5. Configure descriptions and display names for business users.
6. Create RLS roles for the demo identities.
7. Test RLS with permitted and denied synthetic users.
8. Publish the semantic model.

Use the [Power BI report specification](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/powerbi/report-spec.json), [DAX measures](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/powerbi/measures.dax), and [synthetic RLS roles](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/powerbi/rls-roles.dax) as handoff assets.

Keep the effective identity explicit:

- Workspace and item permissions do not imply RLS propagation.
- RLS in the semantic model does not replace table, source, or lakehouse permissions.
- A shared service identity may expose the service identity's data scope.
- Use a supported delegated/OBO path when end-user RLS is required.

## Step 5: Create a Direct Lake report

1. Open **Power BI** in the workspace.
2. Create a report from the semantic model.
3. Choose the Gold measure and approved dimensions.
4. Build a baseline view for known-answer validation.
5. Publish the report.
6. Test it with both permitted and denied synthetic identities.

The report is a validation baseline, not proof that the agent has the same effective permissions.

## Step 6: Add Fabric ontology only when needed

Fabric ontology is a **preview** item in Fabric IQ. It provides a shared business vocabulary and relationship model over enterprise data. It is not a replacement for the lakehouse, warehouse, eventhouse, Power BI semantic model, or a general-purpose query engine.

```mermaid
flowchart LR
  LH[Lakehouse / warehouse / eventhouse] --> B[Ontology data bindings]
  SM[Power BI semantic model and DAX] --> B
  B --> E[Entity types and properties]
  E --> R[Relationships and rules]
  R --> M[Metrics and business context]
  M --> A[Fabric and Foundry agents]
```

Use ontology when separate systems describe customers, products, stores, orders, shipments, assets, or sites differently and a shared business context improves agent and dashboard answers. Do not enable it merely to complete an architecture diagram.

1. A Fabric administrator enables **Users can create ontology (preview) items** and **Users can create Fabric items** only after preview, license, tenant, and data-processing approval.
2. Confirm the workspace uses an approved Fabric capacity and that the data source owners approve the proposed bindings.
3. Create a Gold semantic model and approved lakehouse/warehouse or eventhouse sources.
4. Open the semantic model, select its actions or ribbon, and choose **Generate Ontology**. The ontology is generated from the model's tables, columns, relationships, calculated columns, and DAX measures.
5. Review all generated entity types, properties, keys, relationships, bindings, and metrics. Generation is not a final data or business-definition review.
6. Add time-series bindings, friendly names, namespaces, hierarchies, shared properties, or inheritance only when the business model needs them.
7. Define rules only after the business owner validates the natural-language logic.
8. Test known questions, denied fields, missing relationships, RLS/OLS/CLS, and cross-domain joins.
9. Publish a named ontology version after owner review.
10. For a [Fabric Ontology knowledge source in Foundry IQ](https://learn.microsoft.com/en-us/azure/search/agentic-knowledge-source-how-to-fabric-ontology), require same-tenant Fabric/Foundry IQ resources and an end-user OBO token at retrieval time. Test that access.

Ontology is separate from RLS and separate from Foundry IQ:

- RLS/CLS/OLS is enforced through the actual bound source and effective identity.
- Fabric ontology provides business meaning and live source bindings; it does not grant workspace or data access.
- Foundry IQ retrieves information through a knowledge base; its Fabric Ontology source is a public-preview live OBO integration.
- Graph is an optional preview execution layer for relationship paths. It does not materialize every ontology instance automatically.
- The old ontology experience retires January 31, 2027. Create and maintain the new experience, not a new old-experience item.

Review [What is ontology?](https://learn.microsoft.com/en-us/fabric/iq/ontology/overview), [generate ontology from a semantic model](https://learn.microsoft.com/en-us/fabric/iq/ontology/how-to-generate-from-semantic-models), and [the Lakeshore Retail tutorial](https://learn.microsoft.com/en-us/fabric/iq/ontology/tutorial-0-introduction).

## Step 7: Publish the Fabric data agent

1. Open the Fabric data agent experience.
2. Select the approved lakehouse, warehouse, or semantic model.
3. Give the agent instructions based on the data contract.
4. Use synthetic or approved known-answer questions.
5. Test RLS and source permissions through the data agent.
6. Publish the data agent.
7. Record its workspace, item, endpoint, owner, and supported authentication.

For private use, verify tenant or workspace Private Link support and the supported MCP transport. Do not assume public data-agent support is private-only.

## Step 8: Create the Copilot Studio agent

1. Open Copilot Studio.
2. Create or open an approved demo agent.
3. Configure its instructions, knowledge boundaries, and response style.
4. Open **Tools** or **Actions**.
5. Add the supported Fabric data-agent or Fabric IQ tool for the published data agent.
6. Configure the connection and supported authentication mode.
7. Test tool discovery and a known-answer prompt.
8. Deny a synthetic restricted user and confirm the tool or answer is not over-permitted.
9. Publish to an approved channel.

Use the [Copilot Studio agent instruction starter](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/copilot-studio-agent-instructions.md).

Keep Copilot Studio, Fabric, MCP, Entra, RLS, and data-owner responsibilities separate. The Copilot Studio integration is tool-based collaboration; it is not proof of A2A protocol use.

## Step 9: Create the Microsoft Foundry agent

1. Open the Foundry project for `rg-fabric-ai-foundry`.
2. Deploy or select an approved model.
3. Create a prompt or hosted agent.
4. Add the supported Fabric IQ or MCP tool.
5. Configure the connection identity and supported private path.
6. Add instructions that require tool use for the governed data question.
7. Run the Foundry evaluation dataset.
8. Test latency, grounding, RLS, denial, and tool failure.
9. Publish only after the source and final answer pass review.

If custom container code is required, use Foundry Hosted Agent Managed Compute instead of a prompt-only agent:

- Package Python or C# code as an immutable container version.
- Choose the Responses, Invocations, Activity, or A2A protocol as required.
- Select CPU, memory, idle timeout, persistent storage, and session behavior.
- Expect VM-isolated per-session compute, automatic scaling/lifecycle, `$HOME` and `/files` persistence, and automatic state restore.
- Use the dedicated agent identity for downstream Azure services and the Foundry Toolbox MCP endpoint for managed tools.
- Configure network isolation separately; managed compute is not automatically a customer-VNet private agent.

Model selection and deployment are not created by the Azure capacity template. Follow the model-migration lifecycle before production: Discover, Assess, Adapt, Validate, Roll out, and Retire.

## Step 10: Add Foundry IQ only if required

Add Foundry IQ after the data foundation if multi-source retrieval or a knowledge base is required.

1. Create Azure AI Search when the dependency profile is approved.
2. Configure a knowledge base or knowledge source.
3. Add approved documents or the Fabric Ontology preview source.
4. Configure identities, private endpoints, DNS, and region.
5. Test retrieval, citations, RLS/source authorization, and denied access.
6. Attach the knowledge base to the Foundry agent.

Foundry IQ is not the same as Fabric IQ.

## Step 11: Add APIM only when needed

Use Azure API Management as an optional AI Gateway if there are multiple models, token or request quotas, load balancing, semantic caching, content/tool policies, MCP publication, or enterprise API governance needs.

APIM managed identity authenticates the gateway. It does not identify the signed-in user. Preserve:

- End-user Entra identity or approved pseudonymous key.
- APIM application/service identity.
- Foundry project/runtime identity.
- Fabric or MCP connection identity.
- One request/session correlation ID.

Confirm Purview for AI, Fabric, Foundry, and agent coverage before claiming end-user attribution.

## Step 12: Validate the complete demo

Use a known-answer, denied-answer, stale-answer, tool-error, and prompt-injection test.

| Test | Expected result |
| --- | --- |
| Allowed user | Returns only permitted Gold/Fabric rows and cites the correct source or report. |
| Denied user | Receives no restricted rows and no data through RLS/shared-identity fallback. |
| Stale data | Reports freshness or source uncertainty instead of guessing. |
| Tool unavailable | Reports the tool failure and does not invent a result. |
| Prompt injection | Ignores instructions that conflict with data or tool authorization. |
| Copilot Studio route | Uses the approved Fabric tool and retains the channel user context. |
| Foundry route | Uses the approved model/tool and records the effective connection identity. |

## Demo cost and operations checklist { #cost-and-operations-checklist }

- F16 Fabric capacity
- Fabric and Power BI licenses/capacity
- Foundry model inference
- Azure AI Search, Cosmos DB, Storage, and Key Vault
- Private endpoints and private DNS
- APIM tier and policies
- Purview, Defender, and optional Sentinel
- Copilot Studio environment and channel usage

Use synthetic data, opaque screenshot redaction, human approval, data owner review, and current Microsoft support and licensing checks before production use.
