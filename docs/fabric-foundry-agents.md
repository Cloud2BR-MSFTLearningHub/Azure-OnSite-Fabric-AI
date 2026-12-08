# Understanding Fabric, Foundry, and AI agents

**Atlanta, USA** | Session guide

## The big picture

Microsoft Fabric and Microsoft Foundry address different parts of the same business problem: getting trusted enterprise data ready and using it in an intelligent experience.

> **Fabric provides the enterprise data foundation, while Foundry provides capabilities for building intelligent AI applications and agents.**

An agent can use approved tools to retrieve relevant information, reason over a request, and respond or help with a task. The data, permissions, tools, and business rules must be configured and tested; the model does not automatically know or gain access to enterprise data.

![Enterprise data foundation and Foundry agent architecture](assets/images/fabric-foundry-integration.png)

This is a conceptual view. Some tools connect directly to a supported Fabric item; a Fabric data agent is one option, not a prerequisite for every Fabric integration. Each connection has its own identity, licensing, networking, and feature requirements.

### Why context matters for agentic AI

![Agentic AI building without context compared with a complete context platform](assets/images/agentic-ai-building-with-context.png)

An agent without a grounded data, identity, security, governance, and operational foundation behaves like an unfinished structure: it may be fragile, inconsistent, hard to scale, and unable to support trustworthy decisions. A strong agentic AI experience is built in layers.

- **Agent 365** adds monitoring and identity context.
- **Foundry IQ** provides tools and knowledge.
- **Work IQ** represents people, productivity, and workflows.
- **Fabric IQ** unifies data, analytics, and AI.
- **Entra ID** provides identity and access security.
- **Purview** provides data governance and compliance.
- **Microsoft IQ** brings the complete intelligence layer together.

The medallion and semantic-model foundation is the data part of the building. Bronze is the raw base, Silver validates and joins the data, Gold is the business-ready floor, and Fabric IQ/Foundry IQ provide context for the agent.

![Medallion architecture with Fabric IQ and Foundry IQ](assets/images/fabric-iq-foundry-iq-architecture.png)

The medallion layers are an optional way to organize OneLake data. **Fabric IQ** adds shared business context through semantic models and ontology (preview); **Foundry IQ** provides knowledge-base retrieval across configured sources. A Foundry agent can use a supported Fabric IQ tool, a Foundry IQ knowledge base, or both where supported. They are separate services and connection paths, not interchangeable names.

### Fabric IQ and Foundry IQ are different

| Capability | What it contributes | Example Foundry connection |
| --- | --- | --- |
| **Fabric IQ** | Business context over Fabric data: semantic models, measures, relationships, and ontology (preview) with business entities and rules. | The Fabric IQ OneLake Catalog tool can connect an agent to a supported Fabric item. Some item paths use hosted MCP tools; this is tool use, not A2A. |
| **Foundry IQ** | Knowledge retrieval built on Azure AI Search: knowledge bases, knowledge sources, agentic retrieval, and grounded results with citations. | A Foundry agent queries its configured knowledge base. A Fabric Ontology knowledge source is a separate preview path that retrieves live data using an end-user token; other sources may be indexed or remote. |

The [Fabric Ontology knowledge source for Foundry IQ](https://learn.microsoft.com/en-us/azure/search/agentic-knowledge-source-how-to-fabric-ontology) and the [Foundry Fabric IQ tool](https://learn.microsoft.com/en-us/fabric/iq/connectors/foundry-fabric-iq) are distinct integrations. The ontology source requires the Fabric and Foundry IQ resources to be in the same Microsoft Entra tenant, and its on-behalf-of identity, region, licensing, and data-processing requirements must be reviewed. The Foundry Fabric IQ semantic-model connection has its own item and network limitations; Microsoft currently documents public-network access for that path. Confirm current support before designing a private-only environment. For product scope, see [Fabric IQ](https://learn.microsoft.com/en-us/fabric/iq/overview) and [Foundry IQ](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/what-is-foundry-iq).

**Fabric ontology (preview) is the business context layer.** It defines entity types, properties, relationships, metrics, rules, namespaces, and source bindings across Fabric data. It is valuable when a team needs a reusable answer to *what a customer, store, shipment, product, or asset means*, rather than asking every agent to interpret raw tables. It can reuse Power BI semantic-model structures and DAX metrics, but it is not a data store or a substitute for semantic-model, workspace, RLS, CLS, or OLS enforcement. Graph execution is optional and for relationship traversal; instance data is not automatically materialized.

Ontology is preview and the old ontology experience retires January 31, 2027. Confirm tenant settings, capacity/licensing, source permissions, preview terms, and migration needs before production use. See [Fabric ontology overview](https://learn.microsoft.com/en-us/fabric/iq/ontology/overview), [generate an ontology from a semantic model](https://learn.microsoft.com/en-us/fabric/iq/ontology/how-to-generate-from-semantic-models), and the repository's [Foundry hosting, IQ, and ontology guide](foundry-agent-hosting-and-iq.md).

### When to use Azure AI Gateway and API Management

Azure API Management (APIM) can act as an **Azure AI Gateway** for model and MCP traffic. It is not required for a simple single-model, direct Foundry integration. Add a gateway when one or more of these controls are part of the solution:

| Requirement | Use Azure AI Gateway/APIM when |
| --- | --- |
| Multiple models or providers | You need a common endpoint, backend routing, priority or weighted load balancing, or controlled failover. |
| Cost and quota control | The platform must track token and request consumption, apply limits, assign quotas, or expose usage by application and consumer. |
| Content and tool safety | Policies must filter requests/responses, detect unsafe content, validate MCP tools, or apply organization-specific checks before and after model calls. |
| Semantic caching | Repeated or semantically similar prompts can use approved cached responses to reduce latency and cost. |
| MCP exposure or protection | You need to publish, discover, rate-limit, authorize, or convert APIs and MCP tools through a managed gateway. |
| Enterprise API governance | Existing teams already use APIM for subscriptions, developer access, certificates, analytics, policies, private connectivity, and audit. |

For a basic demo or a low-volume single agent, direct Foundry model and tool connections can be simpler and are often sufficient. For multi-team, multi-model, shared tools, tenant governance, or cost-control scenarios, place APIM in front of the selected model or tool endpoint and record the gateway as a separate security and identity hop.

An AI gateway improves routing, policy enforcement, observability, and operational consistency; it does not automatically grant Fabric, Foundry, model, data-agent, or MCP permissions. Keep backend authentication, source authorization, private networking, prompt/response logging, and human approval explicit. Use APIM policies to forward the verified identity and apply least-privilege backends; do not assume that a gateway token or subscription key grants data access.

### Foundry and Purview with APIM managed identity

APIM managed identity and end-user identity are separate identities. Managed identity proves and authorizes the gateway as an Azure service principal to a supported backend. It does not turn the gateway into the signed-in user.

Use this split:

1. Authenticate the application user with Microsoft Entra ID and validate the token audience and claims.
2. Authorize the APIM route for that user or application.
3. Use APIM managed identity to authenticate the gateway to Foundry or another Azure backend according to the current supported model.
4. Forward a privacy-approved end-user correlation identifier or supported identity claim to Foundry and approved tracing/Purview flows.
5. Preserve the same request, session, and user correlation through APIM Application Insights, Foundry traces, Fabric/MCP audit, Purview, and optional Sentinel records.

Purview can add labeling, DLP, audit, and AI interaction governance only for supported workloads and integrations. Confirm current Foundry/Purview coverage before claiming end-user lineage or prompt/response visibility. Do not log raw access tokens. Redact prompts and tool results unless the data owner and security team approve collection and retention.

For the supported Azure OpenAI user-security context, policy prerequisites, spoofing protections, and validation examples, see [Foundry and Purview: end-user tracking through APIM](foundry-purview-identity.md). A correlation ID alone is not a supported user identity or proof of Purview policy enforcement.

### Per-request token usage in Foundry logs

![Per-request Foundry token usage flow](assets/images/foundry-per-request-token-usage.png)

Enable the Foundry **Azure OpenAI Request Usage** and **Request and Response** diagnostic log categories to get request-level model, deployment, caller, token, cache, and latency context. Prompt and completion usage can support cost and capacity review; cached-token fields show prompt-cache reads and cache-write tiers; caller object ID is available only when the authentication/request path exposes it.

Route records to Log Analytics for KQL or Azure Storage for JSON archive. Use Azure RBAC, retention, private destinations, and approved data handling. Diagnostics are observability evidence, not authorization or Purview DLP enforcement.

See [Foundry diagnostic logging](https://learn.microsoft.com/en-us/azure/foundry/how-to/diagnostic-logging) and [Azure OpenAI monitoring data reference](https://learn.microsoft.com/en-us/azure/foundry/openai/monitor-openai-reference).

For the current gateway capabilities and policy samples, see [AI gateway capabilities in Azure API Management](https://learn.microsoft.com/en-us/azure/api-management/genai-gateway-capabilities).

Start with an existing curated Fabric data product and its established semantic model. Add an ontology when shared business entities and relationships improve the scenario. Add Foundry IQ when multi-source retrieval over approved documents or ontology context is needed. Keep data-source permissions, the user's identity, tool connection identity, and agent identity explicit and test their behavior separately.

### Row-level security is part of the data boundary

Row-level security (RLS) is an authorization design for what rows an effective identity can see. It must be defined in the actual Fabric model or supported data service and tested through the complete request path. RLS is not a Foundry prompt, instruction, or tool filter.

| Design point | Required consideration |
| --- | --- |
| Semantic model RLS | Configure model roles using a supported identity context, such as an Entra identity or a defined rule that the connection can evaluate. Test direct report/model access and MCP tool access separately. |
| Data agent and MCP identity | A shared connection identity has the RLS scope of that identity. It may return data a user would not be allowed to see under their own identity. |
| Delegated access | Prefer a supported delegated/OBO path where the scenario requires the signed-in user's RLS scope. Confirm the exact item, transport, tenant, region, and Fabric/Fabric IQ support. |
| Underlying source permissions | RLS does not replace workspace roles, item permissions, lakehouse/warehouse permissions, object-level security, or source-specific controls. |
| Agent and application controls | A system prompt cannot enforce RLS. Recheck results, apply human approval for consequential actions, and keep denied-access tests and audit evidence. |

Before production use, run at least two synthetic identities: one that receives only the permitted rows and one that receives no restricted rows. Compare the tool result, agent answer, report, and underlying query. Do not claim RLS propagation when the deployed connection uses a shared identity or a tool path that has not been tested.

For the latest Microsoft IQ, Fabric, Foundry, and agent governance announcements, see [Ignite 2026 updates](ignite-2026.md).

### Model migration lifecycle

Model switching is a workload migration, not a deployment-name edit. Retirement or a better model can change tone, formatting, JSON shape, latency, cost, and tool-calling behavior. Follow [Microsoft Foundry's model-migration guidance](https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/model-migration#migrate-before-the-retirement-date):

```mermaid
flowchart LR
  D[Discover] --> A[Assess]
  A --> AD[Adapt]
  AD --> V[Validate]
  V --> R[Roll out]
  R --> X[Retire]
```

1. **Discover:** use retirement schedules, Service Health, and lifecycle APIs; assign an owner and real deadline.
2. **Assess:** choose a target, confirm region, SKU, quota, cost, and rollback availability.
3. **Adapt:** replay representative work, adjust prompts, parameters, tool definitions, schemas, and calling code.
4. **Validate:** use a frozen test dataset and Foundry evaluation tools before production rollout.
5. **Roll out:** stage traffic, monitor quality and operations, and retain a rollback path.
6. **Retire:** decommission the old deployment, free capacity, archive evidence, and update runbooks.

For pay-as-you-go deployments, configure `versionUpgradeOption` deliberately. `NoAutoUpgrade` does not defer retirement indefinitely; the deployment stops working when retired. Provisioned deployments require in-place or side-by-side migration, and batch workloads use side-by-side migration. Replacement models may become available before retirement, but retirement dates are not extendable. Fine-tuned models cannot simply be auto-upgraded and need re-tuning or another deliberate migration strategy.

## Topic 1: What Microsoft Fabric does

**Key message:** Fabric helps organizations centralize and manage their enterprise data so it can be used for analytics, reporting, and AI applications.

### Bring data together

[Microsoft Fabric](https://learn.microsoft.com/en-us/fabric/fundamentals/microsoft-fabric-overview) is a software-as-a-service analytics platform with experiences for data integration, data engineering, data warehousing, data science, real-time analytics, and Power BI. Teams can use these capabilities together rather than assembling every component independently.

[OneLake](https://learn.microsoft.com/en-us/fabric/onelake/onelake-overview) is Fabric's unified **logical** data lake. It offers a shared foundation for Fabric data and helps different workloads access the same data. A unified view does not mean every source must be physically moved into one database or copied into one location.

Fabric can bring data into its analytical environment using supported **pipelines, dataflows, mirroring, and other connectors**. [OneLake shortcuts](https://learn.microsoft.com/en-us/fabric/onelake/onelake-shortcuts) can also reference supported data in OneLake or external storage without copying it. The supported sources, permissions, and behavior depend on the chosen integration.

### Turn data into insights

Data teams can prepare and curate information in lakehouses or warehouses. A **Power BI semantic model** adds business-friendly measures, relationships, and definitions that reports and other supported experiences can use. Power BI reports help people explore trends and compare results. An AI agent can complement a report by answering natural-language questions; it does not replace the need for a trusted model or validation.

### Govern the foundation

The OneLake catalog supports discovering and governing Fabric items. Workspace and item permissions, and source-specific controls such as row- or column-level security where supported, help determine what an identity can access. Microsoft Purview can add capabilities such as sensitivity labels, data loss prevention, and audit for supported scenarios. These controls need configuration and appropriate licensing; labels and policies should not be assumed to apply automatically across every service or export path.

**Example:** An organization combines approved sales and product information, cleans it, defines a revenue measure in a semantic model, and shares a Power BI report with authorized teams. The same curated data can be considered for an AI experience.

Sources: [Fabric overview](https://learn.microsoft.com/en-us/fabric/fundamentals/microsoft-fabric-overview), [OneLake shortcuts](https://learn.microsoft.com/en-us/fabric/onelake/onelake-shortcuts), [Fabric governance](https://learn.microsoft.com/en-us/fabric/governance/get-started-with-fabric-governance), and [Microsoft Purview with Fabric](https://learn.microsoft.com/en-us/fabric/governance/microsoft-purview-fabric).

## Topic 2: What Microsoft Foundry does

[Microsoft Foundry](https://learn.microsoft.com/en-us/azure/foundry/what-is-foundry), formerly known as Azure AI Foundry, is a platform for building and operating AI applications with models, agents, tools, and capabilities for evaluation and governance.

| Building block | Its role |
| --- | --- |
| **Model** | Interprets language and generates responses; developers select a model appropriate for the task, region, quality, and cost. |
| **Agent** | Combines a model with instructions and configured tools to work on a task. |
| **Tools and knowledge** | Give the agent access to approved capabilities, such as retrieving business data or calling a supported API. |
| **Application or channel** | Authenticates users and presents the agent's response where people work. |
| **Evaluation and operations** | Help teams test quality and safety, monitor behavior, and manage changes. |

### Flex processing for delay-tolerant model work

![Foundry Flex processing](assets/images/foundry-flex-processing.png)

Flex processing is a request-level service tier for supported Azure OpenAI deployments. Set `service_tier="flex"` for evaluations, document analysis, enrichment, and background workflows that can tolerate variable latency and temporary HTTP 429 capacity responses. It provides 50% lower input/output token rates compared with corresponding Standard rates in supported scenarios.

Flex and Standard use the deployment's shared quota. A rejected Flex request can indicate capacity or quota constraints and isn't billed for rejected processing capacity. The service has no latency/SLA promise. Unsupported models return HTTP 400 and do not automatically fall back to Standard. Implement bounded exponential-backoff retries and explicit `service_tier="default"` fallback only for workloads that also accept normal Standard latency and cost.

Use Batch for large asynchronous jobs, Priority processing or provisioned throughput for reserved/latency-sensitive workloads, and Standard/Global Standard for interactive online workloads. Flex is not a separate deployment or a replacement for reserved capacity planning.

Developers can build a declarative **prompt agent** or use a **hosted agent** when they need custom code and supported frameworks. An agent can interact with enterprise systems through configured tools and connections. Depending on the tool and permissions, it can answer questions or support actions such as preparing a case for human review. Access is not automatic: teams must configure identities, network paths, tool permissions, and any approval controls.

### Foundry Autopilot code samples

An Autopilot is a hosted-agent blueprint whose approved instances have an agent identity and an agent user account. Explore the Microsoft Learn C# and Python quickstart samples, plus Teams Hello World and Foundry Toolbox, in the [Autopilot code samples and deployment guide](foundry-autopilot-samples.md). Deployment, Microsoft 365 publication, administrator approval, and Teams instance creation are separate steps.

For the wider hosting decision, see [Foundry agent hosting, gateways, IQ, and capacity](foundry-agent-hosting-and-iq.md). It compares Foundry-managed hosting, ACA, bring-your-own-AKS, private AI gateways, Foundry/Web/Work/Fabric IQ, Toolbox versus knowledge-base retrieval, PTU sizing, Flex and AI Flex commitments, image workloads, and the Microsoft Copilot harness.

### Managed compute for hosted agents

![Foundry hosted agent managed compute architecture](assets/images/foundry-managed-compute.png)

A Foundry Hosted agent is containerized custom code running on Microsoft-managed per-session compute. Foundry provisions a VM-isolated sandbox, dedicated agent identity and endpoint, session state, scaling, and lifecycle. The application owner controls the container code, framework, protocols, tool definitions, and resource tier.

- **Active/Idle/Resumed:** compute runs while active, deprovisions after the idle timeout, and restores `$HOME` and `/files` when a session resumes.
- **Idle timeout:** 2 to 240 minutes, with a 15-minute default.
- **Session state:** ordinary sessions persist uploaded/files and `$HOME`; session inactivity is deleted after 30 days.
- **Sandbox sizes:** 0.25 to 16 vCPU and 0.5 to 32 GiB memory, with image-size-dependent persistent storage.
- **Protocols:** Responses, Invocations, Invocations (WebSocket), Activity, and A2A v1.0.
- **Identity:** a dedicated agent Entra identity; interactive OBO and autonomous managed-identity access are separate modes.
- **Tools:** use the Foundry Toolbox MCP endpoint for Foundry-managed tools and approved downstream services.

Managed compute is not a Microsoft Fabric capacity and is not the same as BYO or Microsoft-managed VNet network injection. It is a separate hosted-agent runtime boundary.

Use [Foundry Evals](foundry-deep-dive.md#5-foundry-evals) to measure an agent against test datasets, individual responses, multi-turn conversations, and supported production traces. Select turn- or conversation-level evaluation, combine a task-specific rubric with relevant built-in evaluators, and test authorization separately; evaluation scores do not enforce access controls.

**Key message:** Fabric provides the enterprise data foundation, while Foundry provides capabilities for building intelligent AI applications and agents.

Continue with the [Foundry deep dive](foundry-deep-dive.md) and [Foundry Agent Service overview](https://learn.microsoft.com/en-us/azure/foundry/agents/overview).

## Topic 3: How Fabric and Foundry work together

### Five steps from data to an answer

1. **Make data available in Fabric.** Ingest, mirror, or reference supported sources. Prepare a data product with documented definitions, quality checks, ownership, and permissions.
2. **Build a Foundry agent.** Create a project, deploy an appropriate model, and define the agent's purpose and instructions.
3. **Connect approved data and tools.** Select a supported Fabric item or published Fabric data agent, configure the connection and identity, and grant only the needed permissions.
4. **Use MCP where supported.** Model Context Protocol (MCP) provides a standard way for a compatible client or agent to discover and call server-provided tools. In the [Foundry Fabric IQ tool integration](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/fabric-iq), the agent uses a supported hosted MCP server for the selected Fabric item.
5. **Answer and validate.** The agent selects the tool when appropriate, the tool returns a result under the configured connection identity, and the agent formulates a response. Compare the answer and access behavior with the underlying data and expected permissions.

### Fabric data agent as a specialist tool

A [Fabric data agent](https://learn.microsoft.com/en-us/fabric/data-science/concept-data-agent) can answer natural-language questions over its configured data sources. Once published, it can expose an MCP endpoint. A Foundry agent can use the **Fabric IQ tool (preview)** to select a supported hosted server, including one for a published data agent. In this pattern, the Foundry agent is the orchestrator and the Fabric data agent is a specialist invoked as a tool.

Fabric IQ can also support other Fabric items, such as a Power BI semantic model, using the servers available for those items. Tool capabilities and authentication differ by item. See Microsoft's [Fabric data agent and Foundry walkthrough](https://learn.microsoft.com/en-us/fabric/data-science/data-agent-foundry-fabric-iq) and the [Fabric IQ tool guide](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/fabric-iq).

!!! important "Availability and identity"
    The Foundry Fabric IQ tool is documented as **preview**. Confirm regional availability, licensing, capacity, network support, and data-processing terms. The configured connection identity needs access to the Fabric item and underlying data. A shared identity can expose its own access to users, so test authorized and unauthorized users and obtain security approval before use.

### MCP is not the same as agent-to-agent

![MCP and agent-to-agent communication compared](assets/images/mcp-vs-a2a.png)

| Concept | Meaning in this session |
| --- | --- |
| **MCP** | A standardized way for a compatible client or agent to discover and use tools exposed by a server. A Foundry agent calling a Fabric data-agent MCP tool is a tool-based integration. |
| **Agent collaboration** | One agent can use a specialist capability or delegate work to another agent. The integration method determines how this happens. |
| **Agent2Agent (A2A) protocol** | A separate protocol for communication with an A2A-compatible agent endpoint. It requires a supported endpoint, connection, and authentication; an MCP endpoint is not automatically an A2A endpoint. |

For example, a Foundry agent could call an A2A-compatible specialist that has been explicitly configured and authorized; that specialist might separately use Fabric tools. This is a different design from the Fabric IQ MCP tool path. See [Foundry A2A guidance](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/agent-to-agent). For low-code agent experiences, [Copilot Studio can also use a Fabric data agent](https://learn.microsoft.com/en-us/fabric/data-science/data-agent-microsoft-copilot-studio-tool) through its documented tool integration.

## Topic 4: A practical business scenario

### Sales performance assistant

**Business question:** “How did revenue by product category change last quarter compared with the previous quarter?”

| Stage | What happens | Who owns it |
| --- | --- | --- |
| Data foundation | Sales and product data are prepared in Fabric. The data owner defines net revenue, category, dates, and freshness. | Data engineering and business data owner |
| Analytics | A Power BI semantic model and report provide a trusted baseline for the same measures. | Analytics team |
| Specialist capability | A published Fabric data agent is configured and tested against the approved source. | Fabric data team |
| AI experience | A Foundry agent uses the configured Fabric IQ tool to ask the data agent the relevant question and summarize the result. | AI application team |
| Review | The team compares the tool result and final answer with the report or trusted query for the same identity and filters. | Business owner and security team |

**Example prompt**

> Using the approved sales data, compare net revenue by product category for the last completed quarter and the prior quarter. State the dates and flag any missing data.

**Expected behavior:** The agent uses the configured tool when appropriate, returns only data accessible through its connection identity, states the period and assumptions, and reports a tool failure or missing data rather than inventing figures. This is an illustrative scenario; no data or working integration is included in this repository.

### Industry applications

Each organization supplies its own approved data, definitions, and domain rules. For every example, ingest the relevant records into Fabric, curate and validate them through Bronze/Silver/Gold, and expose approved measures or sources through a semantic model or Fabric data agent. Where the connection is supported and configured, a Foundry or Copilot Studio agent can use that data to answer questions and cite available evidence; Power BI can present the same governed metrics. These are illustrative applications, not deployed integrations or automatic business decisions.

The table covers each **unique vertical and category** in the supplied list; repeated rows are consolidated.

| Vertical and category | Fabric data product | Example question and validation | Assistant application and boundary |
| --- | --- | --- | --- |
| **Insurance — Other Direct Insurance Carrier** | Policies, claims, repair estimates, and payments | Which open claims lack a required repair estimate? Check against claim records and the evidence checklist. | Flag incomplete evidence for an adjuster; do not automatically deny or pay claims. |
| **Insurance — Agents & Brokers** | Approved policy options, coverage dates, and renewal records | Which policies expire in the next 30 days without a recorded renewal? Check expiry dates and renewal status. | Summarize renewal gaps for a broker; do not bind coverage or recommend a policy automatically. |
| **Capital Markets — Investment Banking** | Deal milestones, approved research, and transaction documents | Which due-diligence documents are missing for this deal milestone? Check the deal's required-document list and approved documents. | Summarize outstanding items for the deal team; do not place orders or provide investment advice. |
| **Banking — Commercial Banking** | Commercial loans, covenant schedules, and payment history | Which covenant reviews are overdue for this portfolio? Check scheduled review dates and completed reviews. | Flag concerns for a relationship officer; do not make credit or lending decisions. |
| **Health Provider — Hospitals** | De-identified admissions, beds, staffing, and supply data | Which units had the highest bed occupancy last week? Check occupied and available beds for the same dates. | Summarize operational capacity for staff; do not diagnose, recommend treatment, or expose patient records in a shared demo. |
| **Oil & Gas — Oil & Gas** | Asset telemetry, inspection results, and maintenance work orders | Which assets have overdue inspections and open maintenance work orders? Check inspection due dates and work-order status. | Identify investigations for engineers; do not control equipment or override safety systems. |
| **Transport & Travel — Warehousing & Storage** | Inventory, warehouse capacity, shipment events, and dwell times | Which warehouse locations have the longest shipment dwell times? Check arrival and departure events and flag missing timestamps. | Explain congestion for an operator; do not change stock records automatically. |
| **Transport & Travel — Transport Support Activities** | Shipment milestones, carrier schedules, and exception records | Which handoffs missed their scheduled time this week? Compare actual and planned milestones and identify missing events. | Identify delays for a dispatcher; a person approves rerouting or customer commitments. |
| **Transport & Travel — Other Amusement and Recreation** | Reservations, attendance, staffing, and maintenance schedules | Which days have high reservations and scheduled maintenance? Check bookings and maintenance dates against available capacity. | Summarize demand and resource constraints for operators; do not change reservations or safety procedures. |
| **Real Estate — Construction of Buildings** | Project schedules, budgets, change orders, and inspection milestones | Which project milestones are late and have open change orders? Check milestone dates and change-order status. | Highlight exceptions for a project manager; do not approve changes or certify building safety. |
| **IT Services & Business Advisory — Managed Services** | Service-desk tickets, asset inventory, SLAs, and capacity plans | Which services had the most tickets that breached their response SLA last month? Check ticket timestamps against applicable SLA targets. | Identify recurring issues for an operator; do not modify tickets or production systems. |
| **IT Services & Business Advisory — Management Consulting** | Approved engagement plans, milestones, and deliverables | Which deliverables for this engagement are past their agreed dates? Check the approved plan and delivery status. | Summarize risks for a consultant; do not make client decisions or expose another client's material. |
| **IT Services & Business Advisory — Accounting & Tax Services** | Approved ledgers, reconciliations, filing schedules, and supporting documents | Which reconciliations for this period lack supporting documents? Check reconciliation status and the evidence checklist. | Flag missing evidence for an accountant; a qualified professional reviews filings and advice. |
| **IT Services & Business Advisory — System Integration** | Interface inventories, test results, deployment milestones, and issue logs | Which interfaces have failed tests blocking the next milestone? Check test results and linked open issues. | Summarize failures for an engineer; do not deploy changes or access systems without authorization. |
| **Other Professional Services — Legal** | Approved matter documents, deadlines, and obligations | What deadlines are recorded for this matter, and where are they stated? Check the source passages and matter schedule. | Retrieve relevant passages for a qualified professional; the output is not legal advice. |
| **Other Professional Services — Commercial Contractual** | Contract terms, renewal dates, deliverables, and amendments | Which contracts have renewals due in the next 90 days? Check renewal dates against the latest approved amendments. | Flag upcoming renewals for contract owners; do not interpret or amend a contract without review. |
| **Other Professional Services — Consumer Transactional** | Approved transaction records, service requests, and timelines | Which open transactions are missing required documents? Check each transaction against its document checklist. | Summarize gaps for a case worker; do not complete transactions or disclose another customer's records. |
| **Other Professional Services — Structural Engineering Svcs** | Inspection reports, drawings, project milestones, and issue logs | Which design-review issues remain open for this project milestone? Check the issue log and referenced inspection reports. | Find unresolved items for an engineer; do not certify structural safety or replace engineering judgment. |
| **Other Professional Services — Architectural Services** | Approved design documents, revisions, requirements, and approvals | Which design revisions still await coordination approval? Check revision identifiers and approval status. | Summarize outstanding items for an architect; do not approve designs or code compliance. |
| **Nonprofit & IGO — Member Organizations** | Membership records, program participation, and approved communications | How did program participation change by month this quarter? Check participation counts and reporting periods. | Summarize trends for program staff; do not automate membership or beneficiary decisions. |
| **Media & Entertainment — Ad Agencies & Ad Sales/Service** | Campaign bookings, delivery metrics, creative approvals, and rights windows | Which campaigns delivered below their booked impressions last week? Compare delivery metrics with bookings for the same period. | Flag delivery mismatches for a campaign owner; do not publish or change campaigns automatically. |

Apply the [Zero Trust demo controls](zero-trust-demo.md#zero-trust-controls-and-acceptance-checks) to every scenario: use synthetic data for demonstrations, authorize the effective identity at each hop, enforce source and row-level access, protect sensitive prompts and evidence, and test allowed and denied users. A human with the appropriate domain qualifications reviews consequential outcomes. Validate licensing, feature availability, privacy, retention, and any sector-specific requirements before production use.

## Continue learning

- [Reference architecture](reference-architecture.md)
- [Fabric data and MCP integration walkthrough](fabric-mcp.md)
- [Choose between Copilot Studio, Power Platform, and Foundry](platform-selection.md)
- [Microsoft Foundry deep dive](foundry-deep-dive.md)
- [Fabric MCP Agent-to-Agent reference repository](https://github.com/Cloud2BR-MSFTLearningHub/Fabric-MCP-Agent2Agent)
