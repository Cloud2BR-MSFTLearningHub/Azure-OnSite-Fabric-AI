# From Enterprise Data to Intelligent AI Agents

# Connecting Microsoft Fabric with Azure AI Foundry

**Suddath operations | Atlanta, USA | Workshop guide**

## The goal

Show how an existing Microsoft Fabric data platform could become the foundation for AI-powered business applications. The emphasis is on reuse: preserve trusted data products, reporting, access controls, and operational ownership while adding governed AI experiences.

> **Start with data that already exists. Add a clear business question. Then add a Foundry agent only when that agent improves the experience.**

This page describes an illustrative workshop architecture. It does not assume that Suddath currently uses a specific system, integration, capacity, or preview feature.

## 1. The architecture

```mermaid
flowchart LR
    subgraph Sources["Enterprise source systems"]
        ERP["ERP and finance"]
        TMS["Transportation and TMS"]
        WMS["Warehouse and inventory"]
        CRM["CRM and service"]
        DOC["Documents and files"]
    end

    subgraph Fabric["Microsoft Fabric - trusted data foundation"]
        ING["Ingestion and mirroring"]
        ONE["OneLake"]
        GOLD["Curated lakehouse, warehouse, and semantic models"]
        PBI["Power BI reports and metrics"]
        DAG["Published Fabric data agent"]
        ING --> ONE --> GOLD
        GOLD --> PBI
        GOLD --> DAG
    end

    subgraph Access["Approved integration paths"]
        MCP["Hosted MCP server or direct MCP endpoint"]
        IQ["Fabric IQ tool"]
    end

    subgraph Foundry["Microsoft Foundry"]
        ORCH["Foundry orchestrator agent"]
        MODEL["Selected model deployment"]
        TOOLS["Approved tools and knowledge"]
        ORCH --> MODEL
        ORCH --> TOOLS
    end

    subgraph Experience["Business experience"]
        CS["Copilot Studio"]
        APP["Internal application or Teams"]
        HUMAN["Human approval where required"]
    end

    ERP --> ING
    TMS --> ING
    WMS --> ING
    CRM --> ING
    DOC --> ING
    DAG --> MCP
    GOLD --> IQ
    MCP --> ORCH
    IQ --> ORCH
    TOOLS --> CS
    ORCH --> APP
    APP --> HUMAN
```

### What remains unchanged

- Existing source systems stay authoritative for transactions.
- Existing Fabric data products remain the governed source for analytical context.
- Power BI retains its role for dashboards, business metrics, and report validation.
- Microsoft Entra identity and Fabric/Power BI permissions determine data access.
- Business owners remain responsible for operational decisions and approvals.

### What an agent adds

- A natural-language experience for asking approved questions.
- Tool selection across one or more governed capabilities.
- A conversational interface in Teams, an internal app, Copilot Studio, or another approved channel.
- Structured handoffs for specialist agents or human review.

## 2. Existing Fabric foundation to AI experience

```mermaid
flowchart TD
    A["Existing Fabric estate"] --> B{"Has a trusted data product?"}
    B -->|"No"| C["Define owner, metrics, quality, freshness, and access"]
    C --> D["Create or enhance the data product"]
    B -->|"Yes"| D
    D --> E{"Is conversational Q&A useful?"}
    E -->|"No"| F["Use Power BI or a workflow application"]
    E -->|"Yes"| G["Publish or connect the approved data agent or Fabric item"]
    G --> H["Choose integration: Fabric IQ, MCP, Copilot Studio, or application"]
    H --> I["Foundry or Copilot Studio agent"]
    I --> J["Test answer quality and denied access"]
    J --> K{"Approved by data, security, and business owners?"}
    K -->|"No"| L["Refine data, identity, instructions, and controls"]
    K -->|"Yes"| M["Limited pilot in a supported channel"]
    M --> N["Measure adoption, quality, cost, latency, and exceptions"]
```

This decision path does not require new data movement. The team should first reuse available lakehouses, warehouses, semantic models, and reports, then add agent-specific configuration only for the selected use case.

## 3. Where MCP fits

**Model Context Protocol (MCP) is an open interface for a client to discover and call tools exposed by a server.** It is not a database, an identity provider, or an agent itself.

```mermaid
sequenceDiagram
    participant User
    participant Agent as Foundry agent
    participant MCP as MCP server
    participant Fabric as Fabric data agent
    participant Source as Authorized data

    User->>Agent: Ask a business question
    Agent->>MCP: Initialize and list tools
    Agent->>MCP: Call the relevant Fabric tool
    MCP->>Fabric: Ask the data agent
    Fabric->>Source: Query permitted data
    Source-->>Fabric: Authorized result
    Fabric-->>MCP: Grounded answer
    MCP-->>Agent: Tool result
    Agent-->>User: Summary, assumptions, and source context
```

| MCP | Agent-to-agent (A2A) |
| --- | --- |
| Connects a client or agent to tools and resources through a tool protocol. | Connects compatible agents so they can exchange work, context, and responses through an agent protocol. |
| Example: a Foundry agent lists and calls a Fabric or other hosted MCP tool. | Example: a Foundry orchestrator calls a separate A2A-compatible specialist agent. |
| The server usually exposes tools, not a complete conversational agent endpoint. | The endpoint represents an agent task or a service with an agent card and A2A protocol behavior. |
| Requires MCP-compatible transport, authentication, and supported tool discovery. | Requires an A2A-compatible endpoint, connection, authentication, and protocol support. |
| Fabric access is determined by the MCP connection identity and underlying source permissions. | A2A access and delegation are determined by the configured identity and the specialist agent's own tools and policies. |

**Important:** Calling a Fabric data agent as a tool through MCP is **not automatically Agent2Agent communication**. Microsoft Foundry has a separate A2A tool and protocol support for A2A-compatible endpoints.

Sources: [Fabric data-agent MCP server](https://learn.microsoft.com/en-us/fabric/data-science/data-agent-mcp-server), [Foundry Fabric IQ tool](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/fabric-iq), and [Foundry A2A tool](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/agent-to-agent).

## 4. Suddath operations use cases

The following use cases are illustrations for a workshop, not statements of Suddath's current implementation or data availability.

| Use case | Business question | Existing data could support | Agent behavior | Human decision |
| --- | --- | --- | --- | --- |
| **Move operations status** | “Which active moves need attention today?” | Move milestones, dates, service exceptions, and customer assignments already in approved systems. | Summarize exceptions, group by region or coordinator, and link to the trusted record. | Coordinator decides the action and customer communication. |
| **Warehouse capacity planning** | “Where is capacity or inventory aging outside the plan?” | Warehouse utilization, inventory, and planned inbound/outbound activity. | Explain gaps and compare against documented targets and fresh data. | Operations leader approves staffing or reallocations. |
| **Transportation exception review** | “Which shipments are at risk of missing the promised window?” | TMS milestones, carrier feeds, route, and service-level records. | Detect patterns and present a ranked exception review. | Dispatcher or customer team validates and contacts stakeholders. |
| **Customer service preparation** | “What changed on this customer's active move or shipment?” | Approved CRM, move, shipment, communication, and status records. | Prepare a concise, permission-aware briefing for an employee. | Employee verifies details before a customer response. |
| **Document and policy lookup** | “Which approved process applies to this scenario?” | Governed documents and process repositories. | Retrieve an approved source and cite it. | Employee confirms applicability and takes the next step. |
| **Trend and executive review** | “What changed in service, volume, and exception metrics?” | Power BI semantic model and governed operational data. | Explain changes and connect narrative to source metrics. | Executive or owner chooses follow-up actions. |

Start with a use case that has a trusted definition, measurable outcome, approved data, and an employee who can validate the answer.

## 5. Working demonstration: sample Fabric MCP data

The repository includes a safe workshop client for Microsoft Fabric's published data-agent MCP endpoint. It supports:

- **Mock mode**, which uses synthetic move-status data and requires no Azure sign-in.
- **Fabric mode**, which uses a Fabric bearer token and the MCP endpoint from a published data-agent.

The live mode is not deployed automatically. It requires a published data agent, a supported Fabric tenant/capacity, appropriate permissions, and Azure CLI sign-in.

### Run mock mode

```bash
python -m pip install -r demo/requirements.txt
python demo/query_fabric_mcp.py --mock --question "Which moves need attention today?"
```

Mock mode demonstrates the requested/response flow but does **not** call Fabric or an AI model. It is useful for front-end and presentation rehearsal.

### Run against a published Fabric data agent

```bash
az login
az account set --subscription <subscription-id>

python demo/query_fabric_mcp.py \
  --workspace-id <fabric-workspace-id> \
  --data-agent-id <published-data-agent-id> \
  --question "Which moves need attention today?"
```

The script:

1. Acquires a bearer token for `https://api.fabric.microsoft.com/.default` using Azure CLI credentials.
2. Opens the Fabric data-agent MCP endpoint.
3. Initializes the MCP session.
4. Lists available tools.
5. Calls the advertised question tool.
6. Prints the result.

Do not commit workspace IDs, tenant IDs, tokens, secrets, or customer data. Replace placeholders locally. This script does not manage Azure resources or publish a Fabric data agent.

See [the demo instructions](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/README.md).

## 6. Technical questions for the discovery session

### Fabric estate

- How is Microsoft Fabric currently licensed and organized across capacities, domains, and workspaces?
- Which lakehouses, warehouses, semantic models, KQL databases, or data agents are already in use?
- Which source systems feed the estate: ERP, TMS, WMS, CRM, files, or real-time feeds?
- What is the refresh and data-freshness pattern for the relevant operational metrics?
- Which teams own the source, curated data, semantic model, and reports?
- Are existing Power BI semantic models and reports already the trusted source for key measures?
- Which data quality checks, lineage, certifications, and endorsements are established?
- Are OneLake shortcuts, mirroring, or direct copies used for any of the candidate sources?
- Which OneLake external sharing or cross-region scenarios are relevant?
- Is Microsoft Purview integrated for sensitivity labels, DLP, lineage, or audit?

### Identity and security

- Which Microsoft Entra tenant and user groups govern Fabric access?
- Which identities should a user-facing agent use: end-user delegated context or an approved shared identity?
- Are row-level security, column-level security, workspace roles, and item permissions designed for the pilot?
- Are private endpoints or network restrictions part of the target design?
- Are model prompts and tool responses allowed to leave the Fabric compliance boundary or geographic region for the selected client?
- Which security, legal, privacy, retention, and responsible-AI approvals are required?

### AI priorities

- Which questions or tasks would provide the strongest measurable value in a 30- or 60-day pilot?
- Does the experience need only read-only answers, or can it later prepare or execute actions?
- Which channels are preferred: Teams, Copilot Studio, an internal application, or another interface?
- Is Copilot Studio preferred for a low-code business experience, while Foundry supports custom APIs and developer-led workflows?
- Are there existing agent, model gateway, vector search, or orchestration investments to reuse?
- Which languages, accessibility needs, and user personas must the solution support?
- What is an acceptable answer quality threshold, and who provides the known-answer test set?
- What latency, availability, cost, and audit requirements apply?

### Operations and governance

- Who can publish and retire Fabric agents or Foundry agents?
- How are prompts, tool definitions, model deployments, and data definitions reviewed and promoted?
- How will answers be traced back to an approved metric or source record?
- Which exceptions require human approval or escalation?
- How will we measure cost per conversation, successful tool calls, incorrect answers, denied-access tests, and adoption?
- Which incident process applies if data, an agent, or a tool behaves unexpectedly?

## 7. Proposed pilot

**Recommended first pilot:** Employee move-status briefing

| Element | Pilot recommendation |
| --- | --- |
| Audience | A limited operations or customer-service group |
| Data | Synthetic or an approved subset of move-status data already represented in Fabric |
| Experience | Read-only agent with known-answer questions and source links |
| Integration | Fabric IQ or direct MCP endpoint, based on tenant support and data identity |
| Security | End-user or explicitly approved delegated access; no shared data beyond the pilot scope |
| Acceptance | Results match a trusted report, denied users receive no protected data, and no invented status is produced |
| Success measures | Answer accuracy, tool usage, user satisfaction, handling time, exceptions, and cost |

Do not add write actions or autonomous customer communication in the first pilot. Start with a read-only briefing and a human approver.

## 8. What to demonstrate live

1. Show the existing Fabric lakehouse, warehouse, semantic model, or data agent.
2. Ask a known synthetic question and show the trusted source result.
3. Ask the Foundry or Copilot Studio agent the same question.
4. Compare the answer, source context, latency, and tool trace.
5. Ask for data a denied test user should not receive.
6. Remove or stop the tool and show the agent's controlled failure behavior.
7. Explain the next approved use case and the technical questions still open.

**Outcomes of the workshop:** align data ownership, identify the first reusable data product, select an integration pattern, define success criteria, and create a scoped pilot plan.
