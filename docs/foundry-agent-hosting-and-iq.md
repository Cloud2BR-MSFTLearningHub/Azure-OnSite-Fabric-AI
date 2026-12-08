# Foundry agent hosting, gateways, IQ, and capacity

This guide connects the Foundry platform choices that often come up together: managed or customer-owned hosting, private AI gateways, Foundry IQ versus direct tools, provisioned throughput, Flex, and the Microsoft Copilot harness.

## Choose the agent hosting boundary

Foundry Agent Service is the management and invocation plane for prompt and hosted agents. The execution target is a separate decision.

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
