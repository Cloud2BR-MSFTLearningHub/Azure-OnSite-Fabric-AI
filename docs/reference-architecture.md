# Reference architecture: from Fabric to agents

**Atlanta, USA** | Workshop architecture

Start with a trusted data product and then select the experience that best fits the people using it. The diagrams are conceptual; they do not represent a deployed environment or imply that each integration is generally available.

## End-to-end architecture

![Trusted data to governed AI experiences](assets/images/trusted-data-to-ai-experience.svg)

This visual journey follows one conceptual request across the full trust boundary:

1. A person or compatible client starts through an approved experience.
2. The experience uses an agent, optional AI gateway, and least-privilege tools.
3. MCP or knowledge connections discover published Fabric capabilities.
4. Fabric enforces data-product, source, semantic-model, and row or object access.
5. Identity, Purview, telemetry, privacy, operations, and cost controls follow the request and response.

An experience is not a security boundary. Every selected route must separately preserve the end-user or delegated identity, connection identity, agent identity, source permissions, network boundary, and audit trail.

## 1. Build the trusted data foundation

![Trusted Fabric data foundation](assets/images/enterprise-data-to-ai-agents.png)

![Agentic AI without context compared with a complete context platform](assets/images/agentic-ai-building-with-context.png)

Use the building as the mental model: an agent is not a complete product until it has a stable data, identity, security, governance, knowledge, and operations foundation. The context stack above is the conceptual order for the trust platform; each layer needs explicit configuration and verification.

Bronze, silver, and gold are **design patterns**, not required Fabric objects. A data product should have an owner, documented definitions, quality checks, freshness expectations, and an access policy. A shortcut provides access to referenced data; it is not automatically a copy or a security design. Power BI Direct Lake is an optional model mode, not a requirement for an agent.

## 2. Connect the user experience

![Fabric Foundry and MCP integration](assets/images/fabric-foundry-integration.png)

### Medallion data and Microsoft IQ context

![Medallion architecture with Fabric IQ and Foundry IQ](assets/images/fabric-iq-foundry-iq-architecture.png)

This conceptual diagram shows two complementary context paths into a Foundry agent:

- **Fabric IQ** provides business meaning over Fabric data, including semantic models and ontology (preview). The OneLake Catalog tool connects to supported Fabric items; depending on the item, the path can use a hosted MCP tool.
- **Foundry IQ** provides knowledge-base retrieval over configured sources. A Fabric Ontology knowledge source is a separate preview integration that retrieves live data using an end-user token; other supported sources can be indexed or queried remotely.

These are not interchangeable products, and the Foundry IQ ontology knowledge source is not the same as the Foundry Fabric IQ tool. Neither path is implied by the medallion pattern, and no Fabric or IQ connection is deployed by this conceptual architecture. Review identity, permissions, network support, licensing, and processing boundaries for each selected connection.

Supported agents can be governed through [Microsoft Agent 365](https://learn.microsoft.com/en-us/microsoft-agent-365/overview): the registry inventories owned agents, Entra Agent ID provides an identity lifecycle for supported agents, and the tools registry exposes plugins, skills, MCP servers, and connectors for approved administration. Foundry and Copilot Studio differ in integration and telemetry, and Agent 365 does not replace Fabric item/source permissions or private-network controls. See [Agent 365 integration](ignite-2026.md#how-microsoft-agent-365-completes-the-operating-model).

### Azure AI Gateway/APIM control plane

Add Azure API Management as an optional AI gateway when the scenario needs shared model routing, token or request quotas, semantic caching, safety or MCP policies, load balancing, centralized telemetry, or enterprise API governance. It is a separate identity and network hop:

1. The application or agent authenticates to APIM with an approved application, subscription, or managed identity.
2. APIM applies backend selection, quotas, caching, safety, MCP/API, and tracing policies.
3. APIM connects to the selected Foundry model or tool with a least-privileged backend identity.
4. Foundry, Fabric, and the source enforce their own permissions again; APIM does not grant or replace those permissions.

APIM is especially useful for multiple models or providers, shared teams, cost and quota control, MCP catalog governance, or centrally managed API policy. A single direct Foundry model call does not require it. See [AI gateway capabilities in Azure API Management](https://learn.microsoft.com/en-us/azure/api-management/genai-gateway-capabilities).

### Foundry, Purview, and end-user tracking

When APIM uses a managed identity, it authenticates the APIM service to the backend; the end user remains a separate Entra principal or application context. The architecture should carry both identities explicitly:

| Identity | Purpose | Purview or audit record |
| --- | --- | --- |
| Signed-in user | Determines user consent, application access, delegated data scope, RLS/OLS, and approved action. | Correlate by Entra object ID or an approved pseudonymous key in supported audit payloads. |
| APIM managed identity | Authenticates gateway backend calls and receives only the Azure roles needed for the route. | Record service identity and operation; do not present it as the end user. |
| Foundry runtime/project identity | Authorizes the agent's model, tool, and project connections. | Record runtime identity, agent/project ID, and downstream connection. |
| Fabric/MCP connection identity | Defines the effective source or delegated user context for data. | Correlate Fabric item/source access and RLS/OLS results to the same request ID. |

End-user tracking requires a supported telemetry or Purview integration and approved handling of identity, prompt, response, and trace data. It is not guaranteed by managed identity, private networking, or APIM routing. Test with positive and denied identities, compare records across systems, and avoid storing raw tokens or unnecessary sensitive content.

The Copilot Studio path uses its documented Fabric IQ connector and tool experience; the Foundry path uses Fabric IQ discovery and connection configuration. Other MCP clients must support the server's transport and authentication. These are **alternatives**, not steps that every request passes through. Responses travel back along the selected path.

### Copilot Studio: business experience

A user asks an agent about a curated sales data product in a supported channel. The Copilot Studio agent selects the Fabric IQ Data MCP tool, the published Fabric data agent queries data under the configured connection identity, and the answer returns to the user. Other approved tools can support follow-up actions. See [Fabric data and MCP](fabric-mcp.md#route-a-copilot-studio).

### Foundry: developer-led experience

An application calls a Foundry agent. The agent uses the **Fabric IQ tool (preview)** and an appropriate hosted Fabric MCP server to query an authorized item; it can combine that result with other approved tools and application logic. See [Foundry integration](fabric-mcp.md#route-b-microsoft-foundry) and the [deep dive](foundry-deep-dive.md).

### Copilot or ChatGPT as an MCP client

A compatible MCP client can call the published data-agent endpoint when it supports **streamable HTTP** and can obtain and send an appropriate Fabric bearer token. For example, Microsoft documents a VS Code client. The separate [Fabric IQ plugin for ChatGPT](https://learn.microsoft.com/en-us/fabric/iq/connectors/openai-chatgpt) is in public preview for Power BI reports and semantic models; it does not establish direct compatibility with the data-agent endpoint. See [the client compatibility checklist](fabric-mcp.md#route-c-a-direct-mcp-client-including-chatgpt) and [Ignite updates](ignite-2026.md#chatgpt-two-different-fabric-paths).

## 3. Understand agent-to-agent versus MCP

| Pattern | What it means | Protocol claim |
| --- | --- | --- |
| Agent uses a data-agent tool | An orchestrating agent invokes a capability backed by a Fabric data agent. | This is tool-based collaboration; do not assume A2A. |
| Connected Fabric agent in Copilot Studio | The earlier connected-agent experience delegates to a Fabric data agent. | Microsoft describes agent collaboration; that alone does not establish A2A protocol support. |
| A2A between compatible agents | A Foundry agent calls an A2A-compatible agent endpoint using a configured A2A tool and connection. | This is A2A; the target must actually expose and authorize a compatible endpoint. |

An A2A-connected specialist might itself use Fabric tools, but a Fabric data agent's MCP endpoint is not automatically an A2A endpoint. Verify the supported protocol, identity, version, and endpoint on both sides. See [Foundry A2A documentation](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/agent-to-agent).

## Agent collaboration architecture examples { #original-workshop-illustrations }

The following illustrations show the intended journey and are included as **conceptual references**. The diagrams above and the linked documentation describe the connection paths more precisely.

### Fabric data agent and Copilot Studio

![Conceptual medallion architecture with a Fabric data agent and Copilot Studio agent](assets/images/fabric-copilot-studio.png)

### Fabric data agent and Foundry

![Conceptual medallion architecture with a Fabric data agent and Foundry agent](assets/images/fabric-foundry.png)

## Cross-cutting decisions

For a detailed network and security diagram, controls, and acceptance checks, see [Security architecture](security-architecture.md).

- **Identity:** Record the identity at every hop. A shared maker or service identity can expose its own data access to other users; use only with explicit approval.
- **Governance:** Define ownership, classification, source permissions, row/column controls where supported, retention, and audit responsibilities. Test rather than assuming controls propagate.
- **Network and geography:** Review endpoint reachability, private network support, processing location, and whether responses leave Fabric's compliance boundary.
- **Reliability and cost:** Budget for Fabric capacity, model usage, orchestration, connectors, and the chosen channels. Set latency and error targets, and monitor consumption.
- **Safety:** Treat data and tool output as untrusted input; minimize tool permissions, restrict actions, and require human approval where appropriate.
- **Row-level security:** Configure RLS in the actual semantic model or supported data service. Test the effective identity end to end, because a shared tool identity can expose a broader row set than the signed-in user. RLS does not replace workspace, item, source, object-level, or network permissions.
- **Model lifecycle:** Inventory retirement dates and deployment types, freeze an evaluation dataset, assess replacement models, adapt prompts and tools, validate behavior, stage rollout, and retire the old deployment. Use [Microsoft Foundry model migration](https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/model-migration#migrate-before-the-retirement-date); do not treat auto-upgrade as a complete migration plan.
- **Model processing tier:** Choose Standard/Global Standard for interactive latency, Flex for supported delay-tolerant work at a lower token rate, Batch for large offline jobs, or Priority/Provisioned throughput for priority or reserved demand. Flex shares deployment quota and can return HTTP 429; do not assume automatic fallback or an SLA.
- **Hosted agent managed compute:** For custom container code, use Foundry hosted agents with per-session VM isolation, dedicated identity, lifecycle-managed scaling, persisted session state, and protocol-specific endpoints. Review sandbox CPU/memory/storage, idle timeout, image immutability, A2A/MCP tools, and private networking separately from Microsoft Fabric capacity.

Continue with [configurable Fabric medallion and Copilot Studio workshop](fabric-medallion-copilot-studio.md), [platform selection](platform-selection.md), or the [integration walkthrough](fabric-mcp.md).
