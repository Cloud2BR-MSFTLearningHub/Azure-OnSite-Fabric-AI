# Fabric data products through MCP

This walkthrough starts with a published Fabric data agent and then explores three alternative ways to use it. It is a planning and hands-on guide, not an already deployed integration.

For network isolation, connection identity, and data-protection checks, see [Security architecture](security-architecture.md).

## What MCP adds

Model Context Protocol (MCP) gives a compatible client a standard way to discover and call tools exposed by a server. A published [Fabric data agent exposes an MCP endpoint](https://learn.microsoft.com/en-us/fabric/data-science/data-agent-mcp-server) with one tool representing that agent. The client asks the tool a question; the agent works with its configured Fabric data sources and returns a result.

MCP is not a data platform, a substitute for authorization, or proof that two agents communicate using the A2A protocol. A data-agent endpoint is not a generic REST endpoint: the client must initialize the MCP session, discover the tool, and call it using the advertised schema.

## Workshop scenario

An Atlanta sales team wants to ask: **“What was revenue by product category last quarter, and how does it compare with the previous quarter?”** Use synthetic or approved test data. A data owner supplies a curated sales model with documented revenue, date, product, and access definitions.

| Component | Responsibility |
| --- | --- |
| Fabric data engineering | Ingest, validate, and curate data; track freshness and quality. |
| Data product owner | Define revenue, quarter boundaries, permitted dimensions, and expected results. |
| Fabric data agent | Interpret questions and query the configured, authorized data sources. |
| Orchestrating agent or client | Select the appropriate tool, present the result, and handle errors. |
| Security and platform teams | Approve identity, data access, network paths, monitoring, and data handling. |

## Before you begin

1. Select an approved Fabric tenant, workspace, and supported data source with data, such as a lakehouse, warehouse, Power BI semantic model, KQL database, mirrored database, or ontology.
2. Confirm a **paid F2 or higher Fabric capacity**, or Power BI Premium P1 or higher capacity with Fabric enabled, for the data-agent scenario. Verify required tenant settings, including cross-geo AI processing and storage where applicable.
3. Give the developer and eventual connection identity the required access to the data agent and its underlying source. Check workspace, item, table, semantic-model, row-level, and column-level permissions as applicable; one permission does not replace the others.
4. Create a [Fabric data agent](https://learn.microsoft.com/en-us/fabric/data-science/how-to-create-data-agent), add the supported source, provide business definitions and example questions, and compare results with a trusted query or report.
5. **Publish** the data agent and give it a specific description so an orchestrator can recognize when to use it. Capture the workspace, data agent, owner, source, allowed questions, and expected data freshness.

Review [data-agent permissions](https://learn.microsoft.com/en-us/fabric/data-science/data-agent-sharing), [tenant settings](https://learn.microsoft.com/en-us/fabric/data-science/data-agent-tenant-settings), and the instructions for the chosen route. The Foundry Fabric IQ guide also requires the data agent and its sources to be on capacities in the same region.

### Example description

> Answers read-only questions about quarterly sales revenue by product category using the curated sales semantic model. Revenue is net of returns. Use for approved historical sales analysis; do not use for customer-level or financial-close decisions without verification.

This is an example, not a security control. Configure the real source and permissions to match the description.

## Route A: Copilot Studio

Use this route when a maker-led business agent and supported Copilot Studio channels are a good fit.

1. Review the [Fabric data agent as a Copilot Studio tool guide](https://learn.microsoft.com/en-us/fabric/data-science/data-agent-microsoft-copilot-studio-tool). It specifies a Microsoft 365 Copilot license, user licenses for builders/managers, same-tenant and account requirements, and a published data agent.
2. Create an agent using the **GitHub Copilot harness** as described in that guide. On **Build > Tools**, add **Fabric IQ Data MCP**, create or choose its connection, and select the published data agent from the catalog.
3. Add a precise description and choose the documented authentication option. **User** authentication uses the end user's access; **Maker** authentication uses the maker's access and can expose more data than an end user could otherwise see. Obtain explicit data-owner and security approval for shared access.
4. Test the sales question, confirm that the tool was selected, compare with the known result, and test with a user who should be denied access. Publish to a supported channel only after validation; verify its current requirements.

The Fabric IQ connector in this route is specific to the Copilot Studio integration; it is not a standalone connector for Power Apps, Power Automate, or Logic Apps.

**Alternative:** The earlier [connected-agent experience](https://learn.microsoft.com/en-us/fabric/data-science/data-agent-microsoft-copilot-studio) is documented as preview and has distinct setup, authentication, and channel limitations. Do not mix its steps with the tool-based route. For generic MCP servers, see [Copilot Studio MCP guidance](https://learn.microsoft.com/en-us/microsoft-copilot-studio/agent-extend-action-mcp); it describes the standard harness and requires generative orchestration.

## Route B: Microsoft Foundry

Use this route when an application or developer-led agent needs Fabric data alongside other tools.

!!! warning "Use the current integration"
    The older Foundry Fabric data agent tool was scheduled for deprecation on November 6, 2026. For new work Microsoft directs users to the [Fabric IQ tool (preview)](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/fabric-iq); existing users should review its migration instructions. Preview terms and limitations apply.

1. Create a Foundry project and model deployment; review the Fabric IQ guide's license, region, network, and role prerequisites.
2. In the Foundry portal, use **Tools > Connect a tool > Fabric IQ (OneLake Catalog)**, select the appropriate item and hosted MCP server, and configure its connection. A published data agent is one option; a semantic model or ontology can serve a different need.
3. Choose a supported identity. For a Fabric data agent through this Foundry connection, the guide describes reusing the incoming Microsoft Entra user context or a separate managed/custom OAuth session. Do not assume the direct MCP endpoint's service-principal option is supported through this connection.
4. Attach the Fabric IQ tool to the agent, give the agent clear instructions about when to use it, and test the tool result and final answer with authorized and unauthorized users.
5. For API-based discovery, use the [OneLake endpoint discovery instructions](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/fabric-iq): discovery uses a storage-audience token, while the selected server uses its returned `auth.audience`. Preserve the returned endpoint and query parameters.

The Foundry connection identity needs the appropriate Fabric access, and Foundry roles are separate from Fabric permissions. See the [Foundry deep dive](foundry-deep-dive.md) for a lifecycle and operational checklist.

## Route C: a direct MCP client, including ChatGPT

1. In the published Fabric data agent, open **Settings > Model Context Protocol** and copy the MCP server URL. The documented URL has this form:

   ```text
   https://api.fabric.microsoft.com/v1/mcp/workspaces/{WorkspaceId}/dataagents/{DataAgentId}/agent
   ```

2. Choose a client that supports **MCP streamable HTTP**, obtains a Fabric token for `https://api.fabric.microsoft.com/.default`, and sends it as a bearer token. Follow Microsoft's [Python or VS Code example](https://learn.microsoft.com/en-us/fabric/data-science/data-agent-mcp-server) rather than treating the URL as an ordinary REST endpoint.
3. The server does **not** support dynamic client registration or client identity metadata. A client that depends on those features for authentication cannot connect directly; verify its supported authentication flow.
4. Test tool discovery, a known-answer query, failure behavior, and permission enforcement. For unattended clients, review [service-principal support (preview)](https://learn.microsoft.com/en-us/fabric/data-science/data-agent-service-principal) and its current limitations; do not assume managed identity is supported. Never place tokens or secrets in the repository.

**ChatGPT:** Microsoft now documents a separate [Fabric IQ plugin for ChatGPT](https://learn.microsoft.com/en-us/fabric/iq/connectors/openai-chatgpt) in public preview for Power BI reports and semantic models. It is not the published data-agent endpoint above. Microsoft's documented custom MCP setup for that plugin requires public Fabric access and does not support private-only tenants through a private endpoint; verify networking for the published plugin separately. Review the user's Power BI permissions, licensing, client terms, data handling, and organizational approvals.

The Fabric IQ plugin does **not** establish direct ChatGPT compatibility with the separate Fabric data-agent MCP endpoint. Check the client's transport and authentication against that endpoint's requirements and test before claiming support. A separately engineered gateway would require a security review and verified end-to-end authentication and authorization; this repository does not provide one. See [Ignite 2026 updates](ignite-2026.md#chatgpt-two-different-fabric-paths) and [OpenAI's custom MCP guidance](https://help.openai.com/en/articles/12584461-connecting-custom-mcp-servers-in-chatgpt).

## Validate the integration

| Test | Expected outcome |
| --- | --- |
| Known answer | The agent's result matches a trusted query for the same dates, filters, and identity. |
| Authorized user | The intended tool is invoked and only permitted data is returned. |
| Unauthorized user | The call is denied or returns no protected data; a shared maker identity must be tested separately. |
| Missing or unpublished agent | The connection or query fails clearly; it must not fabricate a successful answer. |
| Ambiguous request | The agent asks for clarification or states assumptions instead of inventing a metric. |
| Source or service unavailable | The client reports a failure or timeout without presenting stale or invented results as current. |

Review tool traces and permissions without logging secrets or unnecessary sensitive data. Test long-running questions and the MCP tasks extension only with a client that supports it. Capture latency, quality, cost, and data-freshness results before expanding access.

!!! important "Data boundary"
    Fabric warns that data-agent responses consumed through MCP or Copilot Studio might leave Fabric's compliance boundary or geographic region and be handled under the client's terms. Review applicable service terms, processing, storage, retention, and organizational approvals for each route.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Agent not visible | Published state, same tenant where required, user access, workspace, and selected harness. |
| Authentication or MCP discovery fails | Endpoint, transport, token audience, client authentication support, and connection identity. |
| Empty or denied results | Agent and underlying-source permissions, applicable row/column security, filters, and the actual identity used. |
| Incorrect answer | Definitions, source freshness, instructions, query traces, and comparison with a trusted result. |
| Works in one channel but not another | The exact integration's supported channels, licensing, environment policies, and authentication. |

For a related step-by-step example, see [Fabric MCP Agent-to-Agent](https://github.com/Cloud2BR-MSFTLearningHub/Fabric-MCP-Agent2Agent); verify its linked current product guidance before deploying.
