# Microsoft Ignite 2026: from enterprise data to agents

**Atlanta, USA** | Announcements reviewed December 7, 2026

Microsoft Ignite 2026 emphasized reusable business context, AI agents, and governance. Here are the announcements most relevant to this guide and how to apply them to an **existing Fabric data foundation**. This is a planning guide, not a deployed solution; availability, licensing, regions, and preview terms can change.

## What changed and why it matters

| Announcement | Status in the cited announcement or documentation | Connection to this guide |
| --- | --- | --- |
| **Microsoft IQ and business plugins** bring Work IQ, Fabric IQ, Foundry IQ, and Web IQ together as reusable context, skills, and tools. | Microsoft IQ Platform and business plugins were described as **Frontier public preview** in Microsoft's [partner announcement](https://learn.microsoft.com/en-us/partner-center/announcements/2026-november). Individual capabilities have different statuses. | Reuse a curated business definition or process across experiences instead of rebuilding it for every agent. Each application still needs an explicitly supported connection, permissions, and governance. |
| **Fabric IQ connections** extend Fabric context to more experiences, including a ChatGPT plugin for Power BI content. | The [ChatGPT plugin](https://learn.microsoft.com/en-us/fabric/iq/connectors/openai-chatgpt) is **public preview**; the [Foundry Fabric IQ tool](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/fabric-iq) is **preview**. | Existing Fabric data products and semantic models can provide business context; choose the specific client and MCP endpoint rather than assuming all endpoints are interchangeable. |
| **Fabric apps** support applications built over Fabric data. | **Generally available**, according to the [Azure Ignite announcement](https://azure.microsoft.com/en-us/blog/microsoft-ignite-2026-whats-new-in-azure-the-platform-purpose-built-for-ai/). The Microsoft Copilot integration for creating apps with a Fabric backend was announced as **Frontier public preview**. | Consider a custom app when users need an application experience around trusted data, alongside—not as an automatic replacement for—Power Apps, Copilot Studio, or a Foundry application. |
| **Foundry evaluation and agent tools** expand the build-and-operate lifecycle. | The [Foundry Ignite roundup](https://devblogs.microsoft.com/foundry/whats-new-in-microsoft-foundry-ignite-2026/) reports Insights, multi-turn evaluation, hosted-agent egress controls, and the A2A tool as **generally available**; new optimizer integrations are **preview**. | Evaluate the actual conversation, review traces, test candidate improvements, and approve changes. Use A2A only with a supported A2A endpoint; Fabric MCP tool calls are not automatically A2A. |
| **Agent 365 and Entra Agent ID** extend visibility and governance for supported agents. | Microsoft announced expanded platform connections and identity controls; rollout, supported agent types, and licensing vary. See [Agent 365 at Ignite](https://techcommunity.microsoft.com/blog/agent-365-blog/whats-new-in-microsoft-agent-365-ignite-2026/4571753). | Add agent inventory, identity lifecycle, and security ownership to the existing Entra, Purview, and Defender plan. These controls do not replace data permissions or private-network validation. |

Microsoft's [Microsoft IQ announcement](https://azure.microsoft.com/en-us/blog/introducing-the-new-microsoft-iq-putting-your-organizations-intelligence-to-work-in-every-agent/) describes **Fabric IQ** as business data and semantics, **Work IQ** as work and collaboration context, **Foundry IQ** as enterprise knowledge and retrieval, and **Web IQ** as web context. Foundry IQ is not the same product as the **Fabric IQ tool in Foundry**. Use only the context sources appropriate to the business question.

## How it fits the architecture

![Fabric data, MCP, and agent integration](assets/images/fabric-foundry-integration.png)

![Medallion architecture with Fabric IQ and Foundry IQ](assets/images/fabric-iq-foundry-iq-architecture.png)

The existing architecture remains the starting point:

1. **Keep the trusted Fabric foundation.** Identify an approved data product, owner, definitions, quality checks, and permissions. Reuse an existing semantic model or data agent when appropriate; Microsoft IQ does not require replacing the foundation.
2. **Choose the experience.** Use Copilot Studio for an appropriate low-code business agent, Foundry for an engineered agent, or a supported Fabric app or client experience. See [platform selection](platform-selection.md). These are alternatives, not mandatory stages.
3. **Choose the right context and tool.** A Foundry agent may use the Fabric IQ tool to call a supported Fabric-hosted MCP server, including a published data agent. Other knowledge may come from a separately configured source, such as a Foundry IQ knowledge base. A business plugin may package reusable context and tools where supported; it does not automatically connect or authorize every service.
4. **Protect and validate each hop.** Verify user and connection identities, source permissions, network reachability, data handling, and cost. Add the [security architecture](security-architecture.md) controls before using enterprise data.
5. **Improve with evidence.** Compare tool output and final answers against trusted results; review multi-turn failures and user feedback. Where available, evaluate candidate changes against a baseline and obtain approval before promotion.

## How Microsoft Agent 365 completes the operating model

![Security architecture for Fabric, Foundry, MCP, and AI agents](assets/images/security-architecture.png)

[Microsoft Agent 365](https://learn.microsoft.com/en-us/microsoft-agent-365/overview) is the cross-platform control plane for an organization's AI agent estate. It has four pillars: management, governance, security, and business value. [Microsoft Foundry integration](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/agent-365-integration) adds registry sync for published agents and, for supported hosted agents, activity collection and optional Autopilot publishing. [Copilot Studio integration](https://learn.microsoft.com/en-us/microsoft-agent-365/builder/overview) provides automatic registry, Entra Agent ID, telemetry, and governance visibility.

| Architecture part | Agent 365 role | What it does not do |
| --- | --- | --- |
| **Fabric data foundation** | Shows supported agent/tool relationships and uses Purview and Fabric governance for the data plane. | It does not grant Fabric access or replace OneLake permissions, workspace roles, RLS/CLS, or data ownership. |
| **Foundry agent** | Published prompt or hosted agents sync to the registry. Supported activity data can feed observability and security. | It does not automatically instrument every agent or tool, make a private connection, or grant MCP/Fabric authorization. |
| **Copilot Studio agent** | New agents receive Entra Agent IDs automatically, appear in the registry, and send supported telemetry. | It does not replace Power Platform DLP, connector policies, environment controls, or Fabric permissions. |
| **Fabric or Foundry MCP server** | The centralized [Agent 365 Tools page](https://learn.microsoft.com/en-us/microsoft-agent-365/admin/agent-tools-overview) can show plugins, skills, MCP servers, and connectors and support admin requests and blocking. | Registry discovery is not consent, identity assignment, network reachability, or proof that the MCP server enforces authorization. |
| **Microsoft Entra** | Gives supported agents their own Entra identity and lifecycle, plus identity governance and supported Conditional Access. | An Agent ID is not the identity used by the Fabric MCP connection or every downstream data source. Record and test both identities. |
| **Purview and Defender** | Agent 365 combines supported risk signals with data protection and threat controls. | Coverage depends on license, agent type, integration, prompt/response configuration, and current support. An APIM managed identity authenticates the gateway service, not the signed-in user; preserve and correlate an approved end-user identifier or pseudonymous key only through supported, privacy-reviewed integrations. |
| **Sentinel** | Optional for cross-service incidents and approved SOAR playbooks. | It does not replace Agent 365, Defender, or Purview; it ingests selected sources that must be configured and licensed. |

### Integration lifecycle

1. **Design and inventory:** Assign an agent owner and purpose. Identify the Foundry prompt or hosted agent, Copilot Studio agent, Fabric app, or external agent. Record model, tools, MCP endpoints, Fabric items, data sources, users, and identity boundaries.
2. **License and enable:** The tenant needs at least one qualifying Agent 365 license and an administrator to accept required terms. Foundry resource logging sends activity only after tenant enablement and valid licensing.
3. **Provision identity:** Use Entra Agent ID for supported new agents. Copilot Studio creates it automatically. Foundry publishing provides supported registry and identity integration. Do not assume a legacy or external agent received an Entra Agent ID.
4. **Approve tools and paths:** Review plugins, skills, MCP servers, and connectors through the relevant admin experiences. Grant Entra consent separately where required. Apply DLP, connector, and server/network controls.
5. **Collect evidence:** Copilot Studio telemetry and Foundry activity use different setup models. Configure hosted-agent telemetry when required and control prompt/response content and retention.
6. **Govern and respond:** Define owner attestation, access reviews, deprovisioning, and approval. Test blocking or reassigning an agent, tool, or connector and revoke source data access independently.
7. **Measure value:** Use usage and cost views to review users, sessions, runtime, exceptions, tool calls, Copilot Credits, and business outcomes.

!!! important "Foundry and Copilot Studio are different integration modes"
    Foundry registry sync, Agent 365 SDK telemetry, and Autopilot publishing vary by agent type. Hosted agents require Agent 365 observability setup for hosted-agent telemetry. Copilot Studio agents receive automatic registry and telemetry integration. The Fabric data agent or MCP server is governed separately.

### Example control flow

For a Foundry or Copilot Studio agent that calls a published Fabric data-agent MCP tool:

1. **Fabric:** the data product, source, workspace, item, RLS/CLS, and MCP endpoint enforce the data boundary.
2. **Orchestrator:** the Copilot Studio or Foundry agent has an Entra Agent ID or the supported identity mode for its platform.
3. **Tool connection:** the Fabric IQ or direct MCP connection has a separate connection identity and approved server/audience. It is not automatically the orchestrator's Agent ID.
4. **Agent 365:** the agent appears in the registry, where owner, tool usage, risk, telemetry, and lifecycle status can be reviewed.
5. **Security:** Entra, Purview, Defender, and optional Sentinel evaluate supported activity and tools. Private networking remains governed by Fabric and Foundry configuration.
6. **Operations:** when an agent is blocked or deprovisioned, test the MCP/data permissions independently so the source is also denied.

### Agent 365 acceptance checklist

- Tenant has an eligible Agent 365 license and administrator-approved terms.
- Every production agent has an owner, purpose, and deprovisioning process.
- Supported agent identities appear in Entra and in the Agent 365 registry.
- Tool registry entries are reviewed; MCP consent and separate DLP/connector policies are configured.
- Foundry resource logging and hosted-agent telemetry are configured only for approved activity and retention.
- Copilot Studio, Foundry, Fabric, Purview, Defender, and Entra behavior is tested with positive and negative access cases.
- Agent 365, Purview, Defender, Entra, and optional Sentinel residency and data-sharing boundaries are reviewed.
- A risky agent can be blocked, and tool/data access can be revoked or denied independently.

## ChatGPT: two different Fabric paths

The Ignite announcement introduced a **Fabric IQ plugin for ChatGPT** in public preview. Microsoft documents it for finding and querying **Power BI reports and semantic models**, using a Fabric IQ skill and a remote MCP server. The signed-in user's existing Fabric and Power BI permissions apply; Microsoft's guide also states that Power BI row-level and object-level security continue to apply. An eligible Fabric tenant, appropriate Power BI access and license, and ChatGPT workspace permissions are still required.

This is **not the same endpoint** as the published Fabric **data-agent MCP** endpoint. The announcement and plugin documentation do not establish that ChatGPT can directly authenticate to that separate endpoint. For the plugin, see [Microsoft's setup and prerequisites](https://learn.microsoft.com/en-us/fabric/iq/connectors/openai-chatgpt); for direct data-agent clients, see [Fabric data and MCP](fabric-mcp.md#route-c-a-direct-mcp-client-including-chatgpt).

!!! warning "Network and data boundary"
    Microsoft states the **custom MCP server setup** for ChatGPT runs from OpenAI's hosted environment and requires public access to Fabric; it does not support a private-only tenant through a private endpoint. Check the exact networking support for the published plugin separately. Do not weaken network controls to enable a demo. Review client terms, processing geography, retention, privacy, and organizational approval before sending enterprise data.

## Example: turn a trusted sales model into a governed assistant

| Step | Practical choice | Acceptance check |
| --- | --- | --- |
| Start with existing data | Use a curated sales semantic model with approved net-revenue and quarter definitions. | Compare the model with the established Power BI report and confirm data freshness. |
| Pick a channel | Choose a supported Copilot Studio or Foundry integration; separately evaluate the ChatGPT Fabric IQ plugin if that is an approved business need. | Verify the chosen endpoint, preview terms, licenses, and the actual user's access. |
| Connect context | In Foundry, configure a Fabric IQ connection to an appropriate hosted server; use a published data agent only if the scenario calls for it. | Check tool discovery, token audience, identity, and permissions on both the item and its sources. |
| Ask and review | Ask how revenue changed by category between the last two completed quarters. | Compare tool output and final answer with the report for the same dates, filters, and identity; test denied access and tool failure. |
| Operate safely | Record model, agent, and data owners; use supported telemetry and evaluation. | Review privacy, access, cost, prompt-injection tests, and approval for any action; do not log secrets or unnecessary sensitive data. |

No example above has been deployed or validated against a live tenant. For a live session, start with synthetic or approved test data and follow the [integration walkthrough](fabric-mcp.md).

## Explore the announcements

- [Microsoft Ignite 2026: Azure, Fabric apps, and Microsoft IQ](https://azure.microsoft.com/en-us/blog/microsoft-ignite-2026-whats-new-in-azure-the-platform-purpose-built-for-ai/)
- [Introducing Microsoft IQ](https://azure.microsoft.com/en-us/blog/introducing-the-new-microsoft-iq-putting-your-organizations-intelligence-to-work-in-every-agent/)
- [What's new in Microsoft Foundry at Ignite 2026](https://devblogs.microsoft.com/foundry/whats-new-in-microsoft-foundry-ignite-2026/)
- [Microsoft Agent 365 at Ignite 2026](https://techcommunity.microsoft.com/blog/agent-365-blog/whats-new-in-microsoft-agent-365-ignite-2026/4571753)
- [Microsoft Ignite Book of News](https://news.microsoft.com/events/ignite/2026/book-of-news/)
