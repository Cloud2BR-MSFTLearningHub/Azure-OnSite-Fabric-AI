# Foundry agent hosting, gateways, IQ, and capacity

This guide connects the Foundry platform choices that often come up together: managed or customer-owned hosting, private AI gateways, Foundry IQ versus direct tools, provisioned throughput, Flex, and the Microsoft Copilot harness.

![Microsoft Foundry building blocks](assets/images/foundry-building-blocks.png)

## Sanitized environment setup screenshots

The following status capture is based on the live Azure CLI inventory for `rg-fabric-ai-foundry`. Subscription and tenant identifiers are intentionally blurred, and no key, password, prompt, endpoint, user object ID, or other end-user data appears in the image.

![Sanitized live Foundry and Fabric environment status](assets/images/foundry-live-environment-sanitized.png)

![Live Foundry model deployments](assets/images/foundry-current-model-deployments.png)

!!! warning "Preview, entitlement, and cost checks"
    The screenshots document the page or environment state; they do not prove that a preview, license, Agent 365 enrollment, APIM private route, Foundry IQ knowledge base, or Copilot harness is enabled. Stop after the preview or read-only phase unless an owner has approved the resources and charges.

## Step-by-step: verify the existing environment

Use these steps before choosing or changing a hosting option.

1. Open Azure CLI and authenticate to the demo tenant:

    ```powershell
    az login --tenant <tenant-id>
    az account set --subscription <subscription-id>
    az account show --query "{Subscription:id,SubscriptionName:name,Tenant:tenantId}" -o table
    ```

2. Confirm the resource group is the intended environment:

    ```powershell
    az group show --name rg-fabric-ai-foundry --query "{Name:name,Location:location,State:properties.provisioningState}" -o table
    az resource list --resource-group rg-fabric-ai-foundry --query "[].{Name:name,Type:type,Location:location}" -o table
    ```

    Sanitize output before pasting it into a ticket or screenshot. Replace subscription and tenant values, resource IDs, names, user IDs, endpoints, storage names, and private IP addresses with placeholders.

3. Inspect the verified Terraform foundation:

    ```powershell
    terraform -chdir=terraform-infrastructure/src output
    terraform -chdir=terraform-infrastructure/src state list
    ```

4. Verify the live configured Fabric capacity in Azure Resource Manager:

    ```powershell
    az resource show --resource-group rg-fabric-ai-foundry --name fabric4de67ff8b9f58 --resource-type Microsoft.Fabric/capacities
    ```

5. Record each result by service. Azure resources do not prove that a Fabric workspace, lakehouse, semantic model, ontology, data agent, APIM route, Foundry model deployment, agent, or Agent 365 instance is live. Verify each item through its own control plane.

## Step-by-step: choose Foundry-managed, ACA, or BYO-AKS

1. Open **Microsoft Foundry** and select the intended project. Do not assume that every project shares the same region, model quota, identity, or network configuration.
2. Record whether the need is a declarative prompt agent, containerized hosted agent, or a separate application runtime.
3. Choose **Foundry-managed hosted agent** for the simplest managed container lifecycle.
4. Choose **ACA/Agent Service VNet** only when the Foundry-hosted prompt or agent runtime must use the dedicated project-network configuration.
5. Choose **ACA as a separate application runtime** when you are hosting application code yourself and Foundry is invoked or integrated as a service.
6. Choose **bring your own AKS** only for a qualifying preview scenario that requires customer execution governance.
7. On AKS, verify the supported cluster, dedicated labeled Kata-enabled node pool, Azure Linux, image registry, storage, subnet, DNS, firewall, UDR, monitoring, and separate hosting/workload identities.
8. Confirm the shared responsibility table with the cluster, network, security, model, and application owners.
9. Review `Preview only`, billing, cluster policy, private ingress/egress, and feature limitations.
10. Deploy nothing until the owner approves region, preview, cost, data movement, cluster policy, and rollback procedures.

When reviewing the AKS service in Azure portal:

1. Open **Kubernetes services** and select the approved cluster.
2. Open **Node pools** and verify a dedicated agent pool only; do not share the pool for an initial test.
3. Open **Networking**, **Storage**, **Diagnose and solve problems**, and **Insights** and record private routes, storage, and monitoring.
4. Open **Identity and security** and identify service identities only; never copy client secrets or keys into the screenshot.
5. Blur tenant, subscription, client IDs, object IDs, node IP addresses, and connection strings in every image.

## Step-by-step: configure a private AI Gateway or APIM route

![Fabric and Foundry security architecture](assets/images/security-architecture.png)

1. Determine whether the project needs a gateway for routing, aliases, quotas, caching, safety, private connectivity, or shared APIM operations.
2. Open the parent Foundry resource and inspect **Manage > Gateways** or **Connections**. The UI rollout can vary, so use the approved Azure AI Gateway portal or APIM resource if the control is unavailable.
3. For APIM, create or reuse a supported Standard v2, Premium v2, or private Premium VNet pattern. Do not use a public-only gateway to represent a private solution.
4. In the Foundry resource or project, add a **Model** connection and select **Gateway**, **API Management**, or a supported source.
5. Enter the complete gateway runtime or base URL. Verify the protocol:
   - `/openai/v1` for an OpenAI v1 Responses or Chat Completions route.
   - The documented `/openai` or deployment route for an Azure OpenAI deployment path.
6. Configure caller authentication:
   - API key and header: keep the key out of screenshots and source control.
   - Managed identity: enable project/Foundry identity and grant only runtime gateway access.
7. Configure provider authentication separately. APIM policies must validate the token audience and allowed managed identity client application ID.
8. Select project or resource scope and assign only the intended projects.
9. Test DNS resolution and a non-sensitive known-answer request from an approved network path.
10. Verify a denied identity, wrong audience, missing scope, and unavailable backend.
11. Enable approved logging and privacy controls without retaining raw tokens or unnecessary prompts.

Sanitize portal screenshots by blurring the resource ID, identity client ID/object ID, subscription, APIM hostname, endpoint, API key, policy expression values, and user account name. Keep only the menu and configuration shape visible.

## Step-by-step: create and connect Foundry IQ

![Fabric IQ and Foundry IQ architecture](assets/images/fabric-iq-foundry-iq-architecture.png)

1. Confirm that Foundry IQ/Azure AI Search, knowledge-source, preview, network, and licensing support the intended tenant and region.
2. Open the Foundry project and create or reuse a Foundry IQ service.
3. Enable approved keyless/RBAC access and create a knowledge source for Blob, SharePoint, OneLake, a search index, or web retrieval.
4. Configure allowed and blocked domains for web knowledge sources.
5. Create a knowledge base and add only the approved sources.
6. Select the retrieval effort and test agentic query planning with synthetic or approved public questions.
7. Create a Foundry Toolbox endpoint or connect the knowledge-base retrieval tool directly.
8. Grant the **agent instance identity** the approved Search Index Data Reader or equivalent role; do not substitute the developer identity.
9. Deploy or attach the hosted/prompt agent and test citation, source, denied-source, and missing-source behavior.
10. Confirm source permissions and user-context behavior. Retrieval grounding is not authorization.

## Step-by-step: decide direct Toolbox or knowledge-base routing

1. If the workload has only one retrieval source and no shared tool collection, test direct knowledge-base retrieval.
2. If the workload needs several MCP, OpenAPI, A2A, skills, or Web/Fabric/IQ tools, create a Foundry Toolbox.
3. Name tools and pin only security-critical tools.
4. Configure centralized Entra/OAuth credentials or identity passthrough.
5. Assign the consuming agent identity the `Foundry User` or specific retrieval role required by the current quickstart.
6. Test discovery, tool search, an allowed tool call, a denied tool call, and version promotion.
7. Add guardrails and approved network egress rules before production use.
8. Use a knowledge base through Toolbox when multiple agents or runtimes must reuse retrieval and centralized credentials.

## Step-by-step: calculate provisioned throughput

1. Collect a representative 1-hour or 24-hour traffic sample: peak RPM, prompt size, completion size, cache hit rate, image count, resolution, and concurrency.
2. Select the exact model and deployment type.
3. Open the [Foundry PTU sizing and capacity calculator guidance](https://learn.microsoft.com/en-us/azure/foundry/openai/how-to/provisioned-throughput-sizing).
4. Enter the current model parameters; do not reuse old PTU values after model or deployment changes.
5. Use separate text and image calculations where the model and endpoint support images.
6. Verify the scale increment and region; round only with the current calculator result.
7. Run load tests with a rollback and latency target.
8. Re-check cost, quota, regional availability, and model retirement/migration before purchase.

## Step-by-step: configure Flex or compare a commercial commitment

1. For delay-tolerant work, verify the exact model and deployment support `service_tier="flex"`.
2. Implement bounded retries with exponential backoff and jitter.
3. Implement an explicit Standard fallback only for workloads that accept normal cost and latency.
4. Monitor HTTP 429, rejected capacity, timeouts, token usage, and fallback cost.
5. Do not mix this request-level setting with the enterprise AI Flex Plan.
6. Ask Microsoft Licensing or the agreement owner to verify the exact Copilot/Foundry/GitHub/Security Copilot eligible meters and commitment terms.
7. Use the model catalog and PTU calculator for image throughput; do not reuse text-token sizing for FLUX or vision workloads.

## Step-by-step: create a Copilot harness prompt agent

1. Open a project in a supported Foundry region and confirm a reasoning/tool-capable model.
2. Open **Build > Create an agent**.
3. Select **Use the Microsoft Copilot harness**.
4. Define a narrow instruction and response format.
5. Add only approved toolbox, MCP, knowledge-base, filesystem, shell, web, subagent, or file tools.
6. Apply Foundry guardrails and network egress rules.
7. Create the agent version and record the agent instance identity.
8. Grant the instance identity only the project/Toolbox/knowledge roles required after creation.
9. Test generated files, shell and web boundaries, long-running behavior, a denied tool, and a consequential-action approval path.
10. Verify that the prompt harness, its downstream tools, and the M365/Work/Fabric identity controls remain separate.

Before screenshotting the Foundry portal, blur the account, tenant, project ID, project endpoint, model deployment name if sensitive, agent ID, client/object ID, and user principal name. Capture only the menu and control names required for the procedure.

## Choose the agent hosting boundary

Foundry Agent Service is the management and invocation plane for prompt and hosted agents. The execution target is a separate decision.

![Managed agent compute options](assets/images/foundry-managed-compute.png)

```mermaid
flowchart LR
  U[Users and applications] --> F[Foundry Agent Service]
  F --> M[Microsoft-managed hosted compute]
  F --> ACA[Container Apps runtime for Agent Service]
  F --> AKS[Customer AKS cluster preview]
  M --> T[Foundry, Azure, MCP, and web tools]
  ACA --> T
  AKS --> P[Private tools and services]
  P --> T
```

| Option | Use it when | Operating responsibility | Main constraint |
| --- | --- | --- | --- |
| Foundry-managed hosted agent | You want a containerized custom agent without operating Kubernetes. Foundry manages VM-isolated sessions and lifecycle. | Microsoft operates hosted-agent infrastructure; you operate code, tools, identity, access, and observability. | Hosting, protocol, region, quota, and preview availability must be verified. |
| Prompt agent in Agent Service / Container Apps networking | A declarative prompt, model, and tools meet the need and Foundry-managed runtime/networking is acceptable. | You define the agent and guardrails; Foundry/ACA provide the runtime. Customer-VNet scenarios use a dedicated delegated subnet. | ACA networking and platform requirements apply; this is not the same as an AKS control plane. |
| Azure Container Apps | You need to run an application or custom agent yourself, with ACA scaling, revisions, identities, and private ingress/egress. | You operate ACA and applications; you integrate with Foundry Agent Service or invoke Foundry directly. | This is your runtime, not automatically a Foundry hosted agent. |
| Bring your own AKS | Regulatory or platform requirements require execution in a customer-operated AKS/Kubernetes boundary. | Shared model: Microsoft operates Foundry and Foundry-managed components; you operate AKS, nodes, networking, identities, storage, policies, and monitoring. | Preview; qualified cluster, dedicated Kata-enabled node pool, private options, and feature limitations apply. |

Foundry Agent Service networking uses Azure Container Apps for supported customer-VNet scenarios. A customer-owned ACA environment or an AKS cluster is not implicitly the same as Foundry network injection. In VNet deployments, use the dedicated Agent Service subnet pattern and verify the approved subnet size, region, DNS, routes, firewall, and private endpoints.

Bring-your-own-AKS is an execution-hosting choice, not a self-hosted Foundry deployment. It currently binds one Foundry account to one cluster, one-way preview configuration, and a share of the AKS platform and billing. Microsoft Foundry manages agent and platform components; the customer operates cluster capacity and upgrades, networking, monitoring, storage, images, and policies. Preview deployments are not recommended for production until customer requirements are validated.

Public references:

- [Hosted agent on your own AKS cluster](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/hosted-agent-own-aks)
- [BYO-AKS FAQ](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/hosted-agent-own-aks-faq)
- [BYO-AKS architecture and resources](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/hosted-agent-own-aks-architecture-resources)
- [Foundry Agent Service FAQ](https://learn.microsoft.com/en-us/azure/foundry/agents/faq)

## Private AI gateway networking

Azure AI Gateway can front supported models and expose stable aliases to projects, while Azure API Management can also be used as an existing model gateway or as the implementation behind the AI Gateway.

```mermaid
flowchart LR
  C[Client or Foundry agent] -->|Private or approved route| G[AI Gateway or APIM]
  G -->|Managed identity or key| M[Foundry model or BYOM provider]
  G --> P[Quota, routing, policies, telemetry]
```

Use a private gateway when the solution needs centralized model routing, quotas, model aliases, private connectivity, or existing enterprise gateway controls. If no shared control is required, a direct Foundry model connection is simpler.

For private Foundry resources, confirm both call directions and supporting DNS. The gateway must be accessible to the Foundry project or agent, and the private resource route must reach the gateway. Use a supported private APIM tier or private endpoint/VNet pattern. AI Gateway integration in the Foundry UI can roll out gradually; when unavailable, manage the gateway externally and verify it is later exposed as a connected-model alias.

Separate these configurations:

- Caller-to-gateway authentication: API key, managed identity, or another approved credential.
- Gateway-to-provider authentication: managed identity, APIM policy, API key, or OAuth for a supported third-party gateway.
- Agent/application identity and data authorization: independent from gateway authentication.
- Model alias and base URL: use the gateway runtime endpoint and API protocol; Foundry appends the route when configured.
- End-user attribution: preserve validated user context separately when Purview or Defender requires it.

Microsoft documents [Private AI Gateway networking](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/ai-gateway?tabs=ai-gateway&pivots=foundry-portal#configure-private-ai-gateway-networking) and [configure private connections](https://learn.microsoft.com/en-us/azure/foundry/configuration/enable-ai-api-management-gateway-portal). The linked APIM setup must validate the project or gateway managed identity, expected audience, and client application ID.

## Foundry IQ, Web IQ, Fabric IQ, and Work IQ

The four IQ services solve different grounding problems and can be combined.

| Capability | Primary use | Runtime/management pattern | Main boundary |
| --- | --- | --- | --- |
| **Foundry IQ** | Managed, permission-aware retrieval across indexed and remote enterprise knowledge sources, with agentic query planning, reranking, citations, and blended responses. | Create a knowledge source and knowledge base; expose a retrieval tool directly or through Toolbox. | Supports Blob, SharePoint, OneLake, web, and other sources under current preview/configuration. Verify permissions and private/sovereign support. |
| **Web IQ** | Search the live web, news, videos, images, and browse public sources at low latency. | Call the Microsoft Web IQ MCP server or REST APIs from an authorized application. | An MCP scope is call/applicable configuration, not a universal authorization boundary; enforce the approved scope in code. Review Web IQ licensing, regions, billing, and data handling. |
| **Fabric IQ** | Add business meaning and governed analytical context to structured and semantic data. | Add a supported Fabric IQ/MCP tool or use a published Fabric data agent. | Semantic models, workspace roles, RLS/CLS, source permissions, and item support remain mandatory. |
| **Work IQ** | Ground a custom agent in authorized M365 work context, such as email, meetings, documents, and collaboration context. | Connect through supported Microsoft 365/Agent Framework integrations and approved credentials. | A custom agent calling Work IQ APIs can consume Copilot Credits or be included in a licensing commitment depending on the route. |

## Toolbox versus a Foundry IQ knowledge base

A **Foundry IQ knowledge base** answers an information-grounding question: "What governed sources should this agent search, and how should those results be cited?" A **Toolbox** answers an integration-governance question: "How can one reusable MCP endpoint expose and manage several tools?"

```mermaid
flowchart LR
  A[Foundry or external agent] --> T[Toolbox]
  T --> KB[Foundry IQ retrieval tool]
  T --> API[OpenAPI tools]
  T --> MCP[Remote MCP tools]
  T --> A2A[A2A agents]
  T --> SK[Skills]
  KB --> S1[Indexes]
  KB --> S2[SharePoint or OneLake]
  KB --> S3[Web knowledge source]
```

Use **a knowledge-base tool directly** when the application already has the knowledge source and only needs one retrieval integration. Use **a knowledge base through Toolbox** when the agent should discover multiple approved tools, reuse a centrally managed MCP endpoint, expose several knowledge bases, or use the same tool collection across runtimes. Toolbox can hide many tool definitions and reduce context costs through tool search.

The Microsoft quickstart for [Foundry IQ hosted-agent retrieval](https://learn.microsoft.com/en-us/azure/foundry/agents/quickstarts/quickstart-foundry-iq-hosted-agent) creates the knowledge source, knowledge base, toolbox connection, and deployed agent. The agent's identity needs the approved retrieval role. This is separate from the developer or user's identity.

| Decision | Direct knowledge-base integration | Via Toolbox |
| --- | --- | --- |
| One retrieval source, simple code | Usually simpler | Adds a shared abstraction the application may not need |
| Multiple MCP/OpenAPI/A2A/skills tools | Custom wiring | Prefer Toolbox for centralized discovery and credentials |
| One knowledge base reused by many agents | Usable but permissions/configuration may repeat | Prefer Toolbox versioning and shared governance |
| Hosted agent without stored credentials | A supported direct connection can use agent identity | Prefer when credential injection and tool lifecycle should be centralized |
| External framework or runtime | Verify direct or SDK support | Toolbox is MCP-compatible and can support external runtimes |

References: [What is Foundry IQ?](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/what-is-foundry-iq), [What is Toolbox?](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/toolbox-overview), [Web IQ overview](https://learn.microsoft.com/en-us/web-iq/overview), and [Use Web IQ MCP](https://learn.microsoft.com/en-us/web-iq/integrations/mcp).

## Fabric ontology: why the business meaning layer matters

Fabric ontology is a **preview** item in **Fabric IQ**. It is a shared, machine-understandable business context layer, not a replacement for a lakehouse, warehouse, eventhouse, semantic model, or real-time engine. It defines business concepts and their relationships, then binds those definitions to supported Fabric data sources.

```mermaid
flowchart LR
  S[Source data] --> B[Data bindings]
  B --> E[Entity types and properties]
  E --> R[Relationships and hierarchies]
  R --> M[Rules and metrics]
  M --> A[Dashboards and AI agents]
  SM[Power BI semantic model] --> M
  LH[Lakehouse / warehouse / eventhouse] --> B
```

| Ontology concept | Example | Why it matters |
| --- | --- | --- |
| Entity type | `Store`, `Product`, `Shipment`, `Refrigeration Unit` | Gives consumers a reusable business name for a concept instead of requiring them to understand source table names. |
| Property | Store region, product cost, shipment arrival time | Connects a business characteristic to one or more source columns. |
| Relationship | `Shipment deliversTo Store`; `Store stockedAt Product` | Makes paths and dependencies explicit for agents and graph-style questions. |
| Metric | Net sales, gross margin, on-shelf availability | Reuses source-owned DAX measures instead of asking every agent to recreate the formula. |
| Rule | "Below safety stock" or "temperature exception" | Gives business logic a shared definition and reduces duplicated natural-language instructions. |
| Namespace / hierarchy / inheritance | Retail > Frozen Product > Perishable Product | Organizes domain ownership and avoids repeating common concepts. |
| Data binding | Entity property maps to a lakehouse, warehouse, eventhouse, SQL, or semantic-model column | Keeps data in its owning system while ontology supplies meaning and source mappings. |

Ontology is important because it prevents three common failures:

1. **Every agent sees a different vocabulary.** A prompt can call the same data "net revenue," "sales," or "income," while an ontology points consumers to the governed metric and source.
2. **Relationships remain implicit.** Tables can contain keys, but only a reviewed model explains that a shipment reaches a store, a refrigeration unit operates in that store, or a product is stocked there.
3. **Business rules become prompt duplication.** Rules such as safety stock, temperature exception, or an approval threshold can exist once in an ontology and remain available to supported experiences rather than being copied into many agent instructions.

Ontology is not automatically a knowledge graph instance database. It stores and serves definitions and bindings. Graph execution is an optional preview layer for relationship paths such as reachability, dependencies, or shortest paths. It does not materialize instance data by default. Routine aggregation, lookup, and metric work should continue to execute against the appropriate bound source.

### Ontology versus semantic model versus Foundry IQ

| Layer | Primary responsibility | Does not mean |
| --- | --- | --- |
| **Lakehouse / warehouse / eventhouse** | Stores and processes enterprise data. | No shared business concept or agent context by itself. |
| **Power BI semantic model** | Defines a logical data domain, relationships, measures, and queryable data for analytics. | It is not necessarily a cross-domain entity and relationship ontology. |
| **Fabric ontology** | Adds entity types, relationships, rules, metrics, namespaces, hierarchies, source bindings, and versioned business context. | It does not copy and replace all source data or automatically enforce every downstream permission. |
| **Foundry IQ knowledge base** | Plans and retrieves grounded answers across configured indexes and remote sources. | It is not the ontology model itself. |
| **Fabric Ontology knowledge source for Foundry IQ** | Uses live ontology context and bound Fabric data as an agentic retrieval source with OBO query-time permissions. | It is public preview and may process/query outside some assumptions; review cross-region, tenant, residency, and licensing boundaries. |

Generate an ontology from a Power BI semantic model when existing tables, relationships, and DAX measures already express the business domain. Microsoft creates entity types, properties, bindings, relationship types, and metrics from the semantic model. The designer must still review keys, time-series bindings, relationship bindings, names, and completeness.

### Preview status and migration

- Ontology is preview. Review preview terms, known issues, tenant settings, tenant/region support, capacity/licensing, and the [Fabric ontology overview](https://learn.microsoft.com/en-us/fabric/iq/ontology/overview).
- The old ontology experience retires January 31, 2027. Do not add new old-experience instances. Existing customers should use the new experience and create a copy/migration review rather than assuming a copy updates downstream agents or dashboards automatically.
- Reconnect downstream agents, dashboards, and integrations to the new item after migration. Recreate preview rules and Activator alerts as needed.
- Named versions let owners create checkpoints and restore a known ontology definition. A restore changes the ontology definition; downstream source permissions and live data remain separate.
- Microsoft supports importing/exporting selected RDF, Turtle, and OWL definitions. Review automatically adjusted or unsupported elements rather than assuming a lossless migration.

## Step-by-step: create an ontology from a semantic model

1. Enable **Users can create ontology (preview) items** and **Users can create Fabric items** in the Fabric tenant settings. A Fabric administrator should approve preview enablement.
2. Place the Gold semantic model or synthetic sales model in a Fabric workspace with an approved Fabric capacity.
3. Confirm the model owner has both Read and Build permissions on every source semantic model. Permission to open the workspace does not automatically grant this.
4. Open the semantic model, or use its actions menu, and select **Generate Ontology**.
5. Enter a clear ontology name and location. Keep one ontology name per business domain until the design has stabilized.
6. Review generated entity types and properties. Confirm every entity has a defensible business key, especially for multi-key scenarios.
7. Review relationships. Confirm join keys, cardinality, and direction match the source model and the business meaning.
8. Review metrics. The ontology carries source-owned DAX measures as metrics; do not claim that the ontology owns or rewrites the DAX.
9. Add or review time-series bindings for event or telemetry data.
10. Rename concepts to the approved business vocabulary. Add descriptions, namespaces, hierarchies, shared properties, and inheritance only when they improve reuse.
11. Bind rules only after a business owner approves the natural-language statement and the underlying conditions.
12. Open **Ontology agent** in Act mode if the tenant supports it. Ask it to propose, not silently apply, additional semantic models or relationships.
13. Review every proposed addition for duplicate entities, wrong source bindings, invented metrics, and unintended cross-domain joins.
14. Test known-answer questions, negative questions, missing relationships, denied users, and ambiguous business terms.
15. Publish a named version after review. Reconnect agents and dashboards, and retain source DAX/semantic-model tests.

Use the Microsoft [Lakeshore Retail ontology tutorial](https://learn.microsoft.com/en-us/fabric/iq/ontology/tutorial-0-introduction) for a complete lakehouse, eventhouse, and semantic-model example.

## Step-by-step: connect ontology to Foundry IQ

Use this path only after both preview approval and the same-Microsoft-tenant requirement are confirmed.

1. Create the Fabric ontology item and a bound Fabric workspace.
2. Create or reuse a Foundry IQ/Azure AI Search service in a region that supports agentic retrieval.
3. Confirm the Foundry IQ service and Fabric workspace are in the same Microsoft Entra tenant.
4. Configure keyless/RBAC access or an approved API key for knowledge-source administration.
5. Create a `fabricOntology` knowledge source with the Fabric workspace ID and ontology ID.
6. Add the knowledge source to a Foundry IQ knowledge base.
7. Use `low` or `medium` retrieval reasoning effort. The Fabric ontology knowledge source does not support `minimal`.
8. When retrieving, pass the end-user access token through the documented `x-ms-user-identity` or preview OBO mechanism. The source uses an end-user token to query Fabric at retrieval time.
9. Grant only the source and ontology permissions required for the signed-in user. Do not assume the service principal or knowledge-base identity grants data access.
10. Test allowed and denied users, RLS/CLS, missing sources, cross-region behavior, citations, blank answers, and audit records.

Do not present live OBO retrieval as an authorization guarantee. Workspace/item permissions and bound source controls remain separate. For private-only designs, confirm current tenant, region, network, public-preview, and processing support rather than assuming private networking applies to every Fabric/Foundry IQ path.

References:

- [What is ontology in Fabric?](https://learn.microsoft.com/en-us/fabric/iq/ontology/overview)
- [Generate ontology from semantic models](https://learn.microsoft.com/en-us/fabric/iq/ontology/how-to-generate-from-semantic-models)
- [Ontology tutorial](https://learn.microsoft.com/en-us/fabric/iq/ontology/tutorial-0-introduction)
- [Fabric Ontology knowledge source for Foundry IQ](https://learn.microsoft.com/en-us/azure/search/agentic-knowledge-source-how-to-fabric-ontology)

## PTU sizing and model updates

Provisioned Throughput Units (PTUs) reserve predictable model capacity. Start with the **Foundry capacity calculator** and then validate the deployment under representative traffic. The workload's model, deployment type, context, cache hit rate, output volume, image work, scale increment, region, and latency target determine the result.

PTU sizing formulas depend on model-specific parameters and can change when Microsoft updates the deployment parameter tables or adds models. Recalculate rather than copying a previous model's PTUs.

For text workloads:

```text
Input TPM = peak requests/minute x average prompt size
Effective input TPM = input TPM x (1 - cache hit rate)
Normalized TPM = effective input TPM + (output-to-input ratio x output TPM)
PTUs = normalized TPM / input TPM per PTU
```

Round to the model/deployment scale increment in the current calculator. Example documentation might show 1,000 RPM, a 200-token prompt, a 20-token response, and a 50% cache hit for gpt-5.2. It calculates a normalized TPM of 260,000 and 80 PTUs for that table and scale increment. It is an example, not a reusable entitlement or quote.

For image workloads, include normalized text input, image input conversion, image output ratio, peak concurrency, resolution, and the scale increment. Microsoft publishes separate image examples and parameters.

Model-update implications:

- Provisioned deployments must follow in-place or side-by-side migration decisions.
- A model replacement can change throughput per PTU, context behavior, tool calling, image support, and quality.
- Capacity purchased for one model or deployment type may not transfer exactly.
- Re-run PTU sizing after a model, prompt, caching strategy, resolution, or traffic profile changes.
- Preserve Standard or another supported fallback in the application if rollback or regional availability is required.

References: [PTU sizing](https://learn.microsoft.com/en-us/azure/foundry/openai/how-to/provisioned-throughput-sizing) and [Foundry model migration](https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/model-migration#migrate-before-the-retirement-date).

## Flex processing and AI Flex commitments

Do not confuse request-level **Flex processing** with the enterprise **AI Flex Plan**.

![Flex processing decision](assets/images/foundry-flex-processing.png)

| Term | What it means | Operational use |
| --- | --- | --- |
| Foundry **Flex processing** | A request-level preview service tier for supported model deployments. It offers lower token rates in return for variable latency and possible HTTP 429 capacity rejection. | Delay-tolerant evaluations and enrichment with bounded retry and an explicit Standard fallback. |
| **AI Flex Plan** | A monetary Copilot/Foundry/GitHub/Security Copilot commitment available under a qualifying enterprise agreement. It can fund eligible consumption across covered products. | Budgeting and commercial commitment across large, mixed AI estates. Confirm SKU eligibility and terms with Microsoft Licensing. |
| Copilot Credits | Consumption meter or commitment associated with Copilot experiences and custom agent actions under the applicable guide/plan. | Estimate and track Copilot Studio, custom agents, and image or file generation based on the product-specific consumption table. |

AI Flex / Copilot licensing tables and prices can change. The December 2026 Microsoft Copilot Credits guide says the AI Flex Plan can fund Copilot Credits and eligible consumption for Microsoft Foundry, GitHub AI, and Security Copilot under a qualifying MCA. It does not make Foundry model request pricing or Flex request service tier interchangeable with credits. Verify the exact invoice meter, eligible SKU, and commitment terms with the licensing agreement.

Image generation is not automatically a flex-tier or PTU concept. It has model-, endpoint-, resolution-, input-, and provider-specific pricing and throughput parameters. Examples include FLUX text-to-image and multi-reference editing support, but availability and throughput vary by model. Use the model catalog and the current calculator rather than extrapolating from a text PTU table.

Public references:

- [Foundry Flex processing](https://learn.microsoft.com/en-us/azure/foundry/openai/how-to/flex-processing)
- [Microsoft Copilot Credits guide](https://www.microsoft.com/licensing/docs/view/Copilot-Credits)
- [Deploy and use FLUX models](https://learn.microsoft.com/en-us/azure/foundry/foundry-models/how-to/use-foundry-models-flux)

## Microsoft Copilot harness in Foundry

The [Microsoft Copilot harness](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/use-tools-skills-copilot-harness) is an optional managed runtime for Foundry prompt agents. Microsoft operates the agent loop and sandbox. The developer supplies instructions, a supported reasoning/tool-capable model, tools, and guardrails.

Choose the harness when a prompt agent must use a managed execution loop for file and code work, subagents, tool calls, generated files, or long-running tasks. The Foundry-managed runtime may offer built-in filesystem, shell, web, subagent, and tool controls.

Before creating an agent:

- Confirm model, region, prompt-agent, preview, and tool support.
- Verify Foundry User access for the developer and a separate agent instance identity role assignment after the agent exists.
- BYOM is not currently supported with the Copilot harness.
- Choose whether to expose each built-in capability and apply network guardrails.
- Test shell, web, filesystem, generated files, subagents, and tool identities separately.
- Keep human approval for consequential actions.
- Review the agent version; switch harnesses after creation is not supported in the documented public preview.

The Copilot harness supports the managed execution loop; it does not remove the need for model authorization, downstream tool authorization, RLS, network controls, or Purview/Defender governance. Toolbox and Foundry IQ remain useful: Toolbox can centrally expose tools and knowledge retrieval, while the knowledge base controls agentic retrieval and citations.

## Customer conversation checklist

Ask and answer these questions before naming an architecture:

1. Is execution managed by Foundry, managed in ACA, or required in AKS?
2. Is the workload a prompt agent, hosted custom code, or an application host?
3. Is a gateway needed for routing, quota, private network, aliases, or existing APIM governance?
4. Is grounding mainly live web, enterprise unstructured knowledge, structured Fabric analytics, or M365 work context?
5. Should one knowledge base be called directly or reused through a versioned Toolbox?
6. Is the workload interactive, delay-tolerant, provisioned, or image-heavy?
7. Which model and deployment type are required after a retirement/migration assessment?
8. Which identities authenticate the user, agent, gateway, retrieval source, and downstream action?
9. Where does data leave the tenant/compliance boundary?
10. Who owns AKS, Agent Service, gateway, model, data, licensing, and incident operations?
