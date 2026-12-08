# Secure Fabric data and AI agents

**Atlanta, USA** | Security architecture and deployment checklist

Protect an existing Fabric data foundation while enabling an approved AI agent to use it. This guide describes a **conceptual target**, not a deployed environment or a guarantee of end-to-end private connectivity. Work with the data owner, network team, identity administrator, AI platform team, and security operations before enabling a path.

![Zero Trust architecture for a Fabric and Foundry AI use case](assets/images/zero-trust-fabric-foundry.png)

![Security architecture for Fabric, Foundry, MCP, and AI agents](assets/images/security-architecture.png)

[Download the editable Zero Trust diagram](assets/images/zero-trust-fabric-foundry.svg) or [the network-focused diagram](assets/images/security-architecture.svg).

For a concrete, read-only move-exception use case, current environment inventory, and Zero Trust deployment sequence, see the [Zero Trust Fabric and Foundry demo guide](zero-trust-demo.md).

## 1. Understand the boundaries

1. A user reaches an approved application through an organization-controlled access path. The app calls a Foundry agent over the **Foundry inbound** path.
2. The Foundry agent uses a configured connection to call a Fabric-hosted MCP server. With a supported private configuration, the **outbound tool call** travels from Foundry's injected subnet to the Fabric private endpoint. The data agent queries its permitted sources, and the answer returns through the same logical chain.
3. Fabric may need separate **outbound** connections to external data sources or other workspaces. An inbound private endpoint does not secure those connections.
4. Identity, permissions, classification, and monitoring are cross-cutting controls. Purview, Defender, and optional Sentinel are management and security services, not inline network hops.

**Microsoft Agent 365** adds an enterprise control plane across supported agents: the registry provides inventory and ownership, Entra Agent ID provides an agent identity, the Tools page can show plugins, MCP servers, skills, and connectors, and Purview/Defender contribute data protection and risk signals. It does not replace the Fabric, Foundry, Copilot Studio, network, or data permissions described below.

The diagram shows a Foundry example. Copilot Studio and other MCP clients are alternative callers; do not assume their networking or authentication matches Foundry. Check each channel separately. A published data-agent MCP tool is not automatically an agent-to-agent (A2A) protocol endpoint.

!!! warning "Not a blanket private-network guarantee"
    Private endpoints provide network paths, not authorization or automatic public-access blocking. Fabric IQ in Foundry is **preview**. Support, DNS, authentication, regions, data movement, and access restrictions vary by item and integration. Validate every hop and remaining public dependency before claiming private-only access.

## 2. Network design: VNet, subnets, private endpoints, and DNS

| Component | Purpose | Design and verification |
| --- | --- | --- |
| **Virtual network (VNet)** | Customer-controlled network boundary for private connectivity. | Plan address space, peering or hybrid connectivity, routing, DNS, and firewall rules with the network team. Fabric and Foundry remain managed services; do not treat them as customer VMs in the VNet. |
| **Agent subnet** | Connects supported Foundry agent compute to the VNet through network injection for outbound access. | For the documented Standard setup, use a subnet delegated to `Microsoft.App/environments`, sized `/27` or larger. Microsoft recommends `/24` or larger for production workloads. Check current sizing, capacity, and dedicated-subnet requirements before provisioning. |
| **Private endpoint subnet** | Hosts private endpoint network interfaces for supported services. | Place endpoints according to the network design and service requirements; approve connections and configure private DNS. Segmentation alone does not grant access. |
| **Foundry private endpoint** | Enables private **inbound** access to the Foundry account from a connected client. | Disable public network access only after private client access and necessary dependencies have been verified. This endpoint does **not** make Foundry's outbound tool calls private. |
| **Fabric private endpoint** | Enables supported **inbound** access to Fabric through tenant- or workspace-level Private Link. | Select the appropriate scope and test the actual MCP endpoint, item type, and identity. A private endpoint alone does not deny public access. |
| **Private DNS** | Resolves each service hostname to its private endpoint from the networks that need it. | Link appropriate zones to relevant VNets or configure conditional forwarding for custom and on-premises DNS. Verify resolution from the client network **and** the agent subnet's DNS context. |
| **Foundry dependencies** | Support agent state, storage, retrieval, secrets, and other selected capabilities. | The documented Standard network-injected setup uses bring-your-own Storage, Cosmos DB, and Foundry IQ (Azure AI Search). Configure their required private endpoints, DNS, identity, and public-access settings separately; these endpoints are not automatically created by the Foundry resource. |
| **Azure AI Gateway/APIM** | Provides shared model or MCP routing, quotas, caching, safety policies, tracing, and enterprise API governance. | Add only when the workload needs centralized gateway controls. Use private connectivity where required, managed identity to backends, least-privilege policies, and separate user/application identities. APIM is an additional trust boundary, not a source of Fabric or Foundry authorization. |
| **Foundry + Purview end-user tracking** | Correlates the signed-in user with supported Foundry, APIM, Fabric/MCP, and Purview audit evidence. | APIM managed identity authenticates the gateway, not the user. Preserve the validated Entra user context and privacy-approved correlation ID; confirm actual Purview for AI and Foundry integration coverage before relying on a complete record. |

Use the [Foundry private-network setup](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/virtual-networks) and [Foundry network isolation](https://learn.microsoft.com/en-us/azure/foundry/how-to/configure-private-link) for current deployment prerequisites, subnet and DNS details. Foundry IQ (Azure AI Search) is distinct from **Fabric IQ**.

### Fabric access and MCP compatibility

Choose [tenant-level](https://learn.microsoft.com/en-us/fabric/security/security-private-links-overview) or [workspace-level](https://learn.microsoft.com/en-us/fabric/security/security-workspace-level-private-links-overview) Private Link based on the isolation boundary and supported items. Review impact on all consumers, including Power BI, administration, deployment pipelines, and cross-workspace dependencies before restricting public access.

For the [Foundry Fabric IQ tool](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/fabric-iq):

- A private Fabric call requires Foundry **network injection**, plus a reachable Fabric private endpoint and working DNS. Discovery and the chosen MCP server must both be reachable under the network restrictions; discovery alone does not establish a private path.
- The documented Fabric data-agent path supports tenant-level and workspace-level Private Link; ontology supports tenant-level Private Link. Power BI semantic-model MCP support is documented as **public access only**. Recheck the live support matrix before design approval.
- With a workspace blocking public access, the data agent requires the workspace-specific private endpoint and a dedicated Foundry connection using the documented delegated user authentication. The shared public hostname is not the private workspace endpoint.
- Fabric workspace-level Private Link requires a Fabric F SKU; Power BI semantic models cannot be in a workspace with that feature enabled, and deployment pipelines have limitations. A data agent's underlying sources and cross-workspace connections have their own support and region constraints. See [supported scenarios](https://learn.microsoft.com/en-us/fabric/security/security-workspace-level-private-links-support).
- Where a required item, client, or endpoint cannot use the approved private path, stop and redesign or seek an explicitly approved alternative; do not silently fall back to public access.

### Fabric outbound access

Where supported, configure [workspace outbound access protection](https://learn.microsoft.com/en-us/fabric/security/workspace-outbound-access-protection-overview). It blocks outbound connections by default when enabled, with approved exceptions. Fabric **managed private endpoints** apply to supported Data Engineering and OneLake workloads; **data connection rules** cover other supported workloads and connectors. For cross-workspace access, review the target workspace Private Link service, endpoint approval, region, and workload limitations. These controls are separate from the inbound Fabric private endpoint.

## 3. Identity and data authorization

| Hop | Record and test |
| --- | --- |
| User to application | Microsoft Entra authentication, Conditional Access and MFA where applicable, application authorization, and approved device or network access. |
| Application to Foundry | Application/user identity, token audience, project roles, and the right to invoke the agent. Separate administrators and deployment identities from runtime users. |
| Agent to MCP | Server URL, authentication audience, connection owner, and actual delegated or shared identity. Foundry Fabric IQ connections support the documented user-context/OAuth paths; direct data-agent clients may also support a service principal. Confirm the selected route rather than assuming identities propagate. |
| Data agent to sources | Access to the data agent **and** each source; workspace, item, table, row-level and column-level controls where supported. Test the effective connection identity and actual results. |
| Agent to other tools | Allow only approved MCP servers, operations, and destinations. Use separate least-privileged identities for read and write actions and approval for consequential changes. |

### Row-level security acceptance test

Configure RLS in the actual Fabric semantic model or supported data service. RLS rules apply according to the effective identity that executes the query and are separate from the application's or agent's instructions. A shared maker or service identity can evaluate RLS for that identity rather than for the end user.

- Record the RLS role or rule, semantic-model or source identity context, and whether the path is delegated or shared.
- Test an allowed user, a denied user, a cross-region or cross-team identity, and a missing/expired user context.
- Compare restricted rows in the source, report or semantic model, MCP tool result, agent response, and any cached or gateway response.
- Confirm workspace/item permissions and OLS/CLS are also enforced where applicable; RLS alone does not hide tables, objects, or unauthorized workspaces.
- Review whether APIM, Foundry, Search, Storage, or logging retains prompts, tool results, or returned rows. Minimize and protect any recorded data.

Do not use an agent prompt to enforce RLS or claim end-user RLS propagation without a supported delegated identity and a completed end-to-end test.

Prefer managed identity for supported Azure resource connections and managed credentials or Key Vault for secrets where needed. Never put tokens, keys, private endpoint details, sensitive prompts, or customer data in a public repository, sample logs, or screenshots. Treat retrieved data and tool output as untrusted: test prompt injection, restrict tools, validate parameters, and require human approval for high-impact actions. Instructions alone are not authorization.

For shared maker or service identities, document that users may receive results available to that identity rather than their own permissions. Obtain explicit data-owner approval or choose a supported delegated path.

## 4. Govern and protect the data with Microsoft Purview

Fabric's OneLake catalog supports ownership, discovery, endorsement, and lineage. [Microsoft Purview with Fabric](https://learn.microsoft.com/en-us/fabric/governance/microsoft-purview-fabric) adds information protection, data loss prevention (DLP), auditing, and compliance capabilities for supported scenarios.

1. Assign an owner to each data product, classify sensitive fields, document permitted uses, and apply appropriate sensitivity labels.
2. Configure and test supported Fabric DLP policies and export protections for the actual item and route. Labels or DLP do **not** prove that a model response, MCP tool result, screenshot, or external client is protected or blocked.
3. Enable and review supported Fabric audit events, retention, access, and alerting. Avoid recording unnecessary prompts, tool results, tokens, or sensitive identifiers.
4. For AI interaction governance, evaluate [Purview for AI](https://learn.microsoft.com/en-us/purview/ai-microsoft-purview) and the current Foundry integration, licensing, user-context requirements, and coverage. Microsoft's [Defender onboarding guidance](https://learn.microsoft.com/en-us/azure/defender-for-cloud/ai-onboarding) notes that its described Purview integration does not include Foundry agent data or context. Do not assume complete agent or MCP visibility.
5. Before real-data use, review the Fabric IQ warning about processing outside Azure's compliance boundary, geography, model/provider terms, retention, and any downstream client or third-party service. Obtain privacy and security approval.

### Per-request token usage and diagnostic logs

![Foundry per-request token usage diagnostic flow](assets/images/foundry-per-request-token-usage.png)

Enable **Request and Response Logs** and **Azure OpenAI Request Usage** as Foundry diagnostic categories. They provide request-level model/deployment, token, cache, caller-context, and latency evidence in Azure Storage or Log Analytics.

- `promptTokens` and `completionTokens` describe input and output usage.
- Cache fields show reads and 30-minute/12-hour cache-write usage for supported short-context and long-context requests.
- `timeToFirstTokenMs` and `timeToLastTokenMs` support latency analysis.
- `callerObjectId` is available only for supported authenticated caller paths and can be empty.
- Token fields can be arrays or null, and a record is not guaranteed to be a unique request.

Do not treat diagnostic logging as authorization or DLP. Protect the workspace, storage, logs, retention, and exported prompts/metadata with RBAC and data handling rules. Use a privacy-approved correlation ID and avoid storing unnecessary prompt/response content.

Public references:

- [Enable diagnostic logging for Microsoft Foundry](https://learn.microsoft.com/en-us/azure/foundry/how-to/diagnostic-logging)
- [Monitoring data reference for Azure OpenAI](https://learn.microsoft.com/en-us/azure/foundry/openai/monitor-openai-reference)

## 5. Detect and respond with Defender and optional Sentinel

**Microsoft Defender for Cloud** helps assess supported Azure resource posture and, with the appropriate paid plan, detect threats to Foundry AI workloads. Enable and scope the [AI services threat protection plan](https://learn.microsoft.com/en-us/azure/defender-for-cloud/ai-onboarding) at the subscription, review supported resources and alerts, assign an owner, and test the response process. Defender does not replace network isolation, Fabric permissions, or human review. Review whether prompt evidence is enabled, who can see it, its retention, and its downstream integrations. Review [AI security posture licensing](https://learn.microsoft.com/en-us/azure/defender-for-cloud/ai-security-posture), including separate Agent 365 requirements for supported agent-level capabilities.

**Microsoft Sentinel is optional.** Use it when the security team needs centralized correlation, investigation, incident management, and approved automation across multiple services. It is not required for private connectivity.

| Source | Example onboarding and validation |
| --- | --- |
| Defender for Cloud | Install the [Defender for Cloud solution and connector](https://learn.microsoft.com/en-us/azure/sentinel/connect-defender-for-cloud) appropriate to the Sentinel portal and subscription. Confirm a test alert appears and the incident workflow works. |
| Entra and Azure resources | Configure supported Entra and Azure diagnostic data connectors/settings for sign-ins, audit, and relevant resource events. Verify the actual event categories and access. |
| Fabric and Purview | Use [Fabric audit](https://learn.microsoft.com/en-us/fabric/admin/track-user-activities) and select a supported ingestion route for the specific events required. The optional [Purview solution](https://learn.microsoft.com/en-us/azure/sentinel/purview-solution) ingests configured **data sensitivity** diagnostic events; it is not a blanket connector for every Fabric or AI interaction. |
| Agent/application | Forward only approved, supported operational and security telemetry; verify whether the selected runtime exposes the desired event before depending on it. Protect and minimize logged content. |

Define detection use cases such as unexpected privilege changes, unauthorized access attempts, or suspicious AI alerts. Assign triage, escalation, and response owners; validate analytics rules and playbooks in a test environment. Confirm connectors, permissions, workspace region, ingestion and retention charges, automation costs, and data handling before enabling them.

## 6. Implementation and acceptance checklist

1. **Inventory:** map existing Fabric sources, classifications, workspace/capacity, data owners, users, agent runtime, chosen MCP item, client, and all inbound/outbound dependencies.
2. **Design:** select supported private-link scope, VNet and subnets, DNS and hybrid routing, required service endpoints, identities, region, logging, and expected costs. Record exceptions and dependencies that remain public.
3. **Configure:** establish approved endpoints and DNS; set up network injection, Fabric connection and source permissions, governance controls, Defender plans, and optional Sentinel connectors. Do not turn off public access until private reachability and operational dependencies are verified and rollback is agreed.
4. **Test network:** from an approved client and from the agent network/DNS context, resolve each actual service hostname to the intended private IP and test the documented port and application call. After restricting public access, test from an unauthorized public network and confirm denial. Test Fabric outbound and cross-workspace paths separately.
5. **Test authorization:** a permitted user returns only expected synthetic rows/columns; a user without item or source access is denied or receives no restricted data. Repeat for each connection mode, direct client, and shared identity; inspect both tool result and final answer.
6. **Test detection and operations:** generate approved test events, verify relevant audit records and alert delivery, test incident routing, and review data captured in telemetry. Exercise prompt injection, unavailable endpoints, secret rotation, rollback, and break-glass access.
7. **Approve:** document results, unresolved gaps, owners, region and compliance decisions, and preview limitations. Revalidate after changes to products, models, tools, network settings, or permissions.

See the [reference architecture](reference-architecture.md), [Fabric integration walkthrough](fabric-mcp.md), and [Foundry deep dive](foundry-deep-dive.md).
