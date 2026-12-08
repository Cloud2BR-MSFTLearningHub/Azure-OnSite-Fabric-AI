# Microsoft Foundry deep dive

Microsoft Foundry is a platform for building and operating AI applications with models, agents, tools, evaluation, and enterprise controls. This guide focuses on a Fabric-grounded agent and the decisions around its full lifecycle. See [What is Microsoft Foundry?](https://learn.microsoft.com/en-us/azure/foundry/what-is-foundry) and the [Foundry Agent Service overview](https://learn.microsoft.com/en-us/azure/foundry/agents/overview).

## The building blocks

![Microsoft Foundry agent lifecycle](assets/images/foundry-building-blocks.png)

| Building block | Design question |
| --- | --- |
| Foundry resource and project | Which subscription, region, project boundaries, owners, and Azure roles apply? |
| Model deployment | Which available model meets the task's quality, latency, context, safety, and cost targets? |
| Agent | What is its responsibility, instruction set, allowed tools, and expected response? |
| Tools and knowledge | Which sources and actions are necessary, and which identity can use each one? |
| Application or channel | Who invokes the agent, how are users authenticated, and where does the response appear? |
| Operations | How are quality, access, cost, failures, version changes, and incidents managed? |

Available models, runtimes, network options, and features differ by region, model, and setup. Check the [availability overview](https://learn.microsoft.com/en-us/azure/foundry/concepts/general-availability) rather than assuming all capabilities share one release status.

### Live model deployments

The demo Foundry project currently reports two serverless deployments:

| Deployment | Model | Version | Deployment type | Status |
| --- | --- | --- | --- | --- |
| `gpt6luna-demo` | `gpt-6-luna` | `2026-09-22` | Global Standard | Succeeded |
| `text-embedding-3-large` | `text-embedding-3-large` | `1` | Standard | Succeeded |

`gpt6luna-demo` supports the prompt-agent and chat-grounding path. `text-embedding-3-large` supports search, indexing, retrieval, and vector workloads where a compatible model is part of the solution design. The deployments are not proof that every downstream agent, Fabric IQ tool, RAG pipeline, or policy is live.

### Video walkthrough

<video controls preload="metadata" width="100%">
  <source src="../assets/videos/foundry-live-deployments-guide.webm" type="video/webm">
</video>

The 30-second holistic walkthrough covers the data-to-AI architecture, Fabric medallion and demo assets, private-network and identity boundaries, the Azure/Foundry/Fabric/Purview inventory, and Terraform teardown. The reproducible slide script is available in [foundry-live-deployments-guide.py](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/docs/assets/videos/foundry-live-deployments-guide.py).

For the broader deployment conversation, see [Foundry agent hosting, gateways, IQ, and capacity](foundry-agent-hosting-and-iq.md). It compares Foundry-managed hosting, ACA and AKS, private AI gateways, Foundry/Work/Web/Fabric IQ, Toolbox versus knowledge-base retrieval, PTU sizing, Flex and AI Flex commitments, image workloads, and the Microsoft Copilot harness.

## Managed compute for hosted agents

![Foundry hosted agent managed compute architecture](assets/images/foundry-managed-compute.png)

Use **Hosted agents** when the agent needs custom code and framework control rather than a prompt-only definition. A container image runs on Foundry-managed, per-session VM-isolated compute. Foundry provisions and deprovisions the sandbox, persists session state, provides a dedicated agent identity and endpoint, and manages scaling and lifecycle.

| Capability | What it means |
| --- | --- |
| **Bring your own code** | Package Python or C# agent code in a container image and deploy it to Foundry Agent Service. |
| **Managed session compute** | Each session has a compute resource; compute is Active, becomes Idle after the configured timeout, and is restored when Resumed. |
| **State and sessions** | `$HOME` and `/files` persist across idle periods. A session can remain inactive for up to 30 days before permanent deletion; configure the idle timeout between 2 and 240 minutes. |
| **Dedicated agent identity** | The deployment creates a dedicated Microsoft Entra agent identity for models, tools, and downstream Azure services. Interactive OBO scenarios and autonomous managed-identity scenarios remain distinct. |
| **Protocols** | Responses is a strong default for chat and multi-turn work. Use Invocations for custom payload/async APIs, Invocations (WebSocket) for real-time streaming, Activity for channel/native handlers, and A2A for compatible agent delegation. |
| **Sandbox sizing** | Select 0.25, 0.5, 1, 2, 4, 8, or 16 vCPU; memory tiers range from 0.5 to 32 GiB. Persistent `$HOME` storage depends on the CPU tier and container image size. |
| **Observability** | Protocol libraries emit OpenTelemetry by default and can send traces to the linked Application Insights resource. |
| **Toolbox** | Hosted agents use a Foundry project Toolbox MCP endpoint to access models, Foundry IQ, OpenAPI/MCP/A2A tools, and approved downstream services. |

Managed compute is separate from Microsoft Fabric capacity and from customer-VNet network injection. Fabric capacity SKU selection provides data capacity for the selected workload; Hosted-agent compute provides agent runtime infrastructure. BYO VNet or Microsoft-managed VNet isolation for Foundry Agent Service is an additional private-network design choice.

Do not place secrets in the container image or environment variables. Use Key Vault connections and managed identities, minimize uploaded content, review non-Microsoft tool data flows, and test session resume, idle eviction, 30-day state behavior, and image-size storage limits.

See [Hosted agents in Foundry Agent Service](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/hosted-agents), [manage hosted-agent session compute](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/manage-hosted-agent-compute), and [networking options](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/networking-options).

## Flex processing for delay-tolerant workloads

![Foundry Flex processing comparison](assets/images/foundry-flex-processing.png)

[Foundry Flex processing](https://learn.microsoft.com/en-us/azure/foundry/openai/how-to/flex-processing) is a preview request-processing tier for supported Azure OpenAI models. It is not a separate deployment and does not change the model's underlying output quality. Set `service_tier="flex"` on individual Responses or Chat Completions requests; use `service_tier="default"` for an explicit Standard fallback.

| Decision point | Flex | Standard | Priority/Provisioned | Batch |
| --- | --- | --- | --- | --- |
| Latency | Variable; no latency/SLA guarantee | Normal online request target | Faster/guaranteed-throughput options | Asynchronous 24-hour target |
| Cost | 50% lower input/output token rates than corresponding Standard rates; cache discounts can apply | Standard pay-as-you-go rate | Reserved throughput or priority pricing | 50% lower for batch in supported deployment types |
| Capacity behavior | HTTP 429 possible when Flex or shared deployment quota is unavailable | Quota and capacity still apply | Reserved or priority capacity | Separate enqueued-token quota |
| Best for | Evaluations, enrichment, document analysis, background workflows | Interactive and latency-sensitive workloads | Predictable high throughput or latency-sensitive reserved demand | Large offline files and bulk jobs |

Flex and Standard requests share the quota assigned to the deployment. Flex capacity is preemptible and can be temporarily unavailable. A capacity-rejected request is not billed, but the workload should use retry limits and exponential backoff with jitter; it should not retry without bound.

```python
from openai import RateLimitError

try:
    response = openai.responses.create(
        model="<supported-flex-deployment>",
        input="<delay-tolerant-work>",
        service_tier="flex",
    )
except RateLimitError:
    response = openai.responses.create(
        model="<supported-flex-deployment>",
        input="<delay-tolerant-work>",
        service_tier="default",
    )
```

Only fallback to Standard when a strict latency or completion requirement makes it acceptable. Unsupported models return HTTP 400 and do not automatically fall back.

Public references:

- [Use Flex processing with Azure OpenAI in Foundry Models](https://learn.microsoft.com/en-us/azure/foundry/openai/how-to/flex-processing)
- [Understanding Foundry deployment types](https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/deployment-types)

## Model migration and retirement

Every deployed Foundry model has a retirement date. Migrating means deliberately moving a workload to a replacement or better model without losing quality, tool behavior, latency, cost, or output compatibility.

```mermaid
flowchart LR
  D[Discover] --> A[Assess]
  A --> AD[Adapt]
  AD --> V[Validate]
  V --> R[Roll out]
  R --> X[Retire]
```

Follow the official [model-migration process](https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/model-migration#migrate-before-the-retirement-date):

| Phase | Required outcome |
| --- | --- |
| **Discover** | Named owner, retirement date, replacement, and the real deadline after validation and rollout time. |
| **Assess** | Candidate quality, region, SKU, quota, cost, and rollback availability. |
| **Adapt** | Prompts, parameters, tool definitions, output schemas, calling code, and agent instructions replayed against the new model. |
| **Validate** | A frozen representative dataset and quality rubric prove behavior before broad rollout. |
| **Roll out** | Staged traffic, continuous evaluation, monitoring, rollback, and deployment type-specific cutover. |
| **Retire** | Old deployment removed, capacity freed, evidence archived, and downstream documentation updated. |

Auto-upgrade behavior depends on deployment type. Standard, Global Standard, Data Zone Standard, and Priority Processing deployments can auto-upgrade according to `versionUpgradeOption`; `NoAutoUpgrade` means the deployment stops working at retirement. Provisioned deployments require in-place or side-by-side migration. Batch deployments use side-by-side migration. Replacement models may become available 90 days before retirement for Global Standard or 30 days in provisioned regions, but retirement dates are not extendable.

Prepare an evaluation dataset before choosing the target. Freeze the inputs, ground truth, and success criteria, and inventory the model deployment type and existing retirement date. Migrating fine-tuned workloads is outside the base-model auto-upgrade path; re-tuning or retraining may be required.

## Per-request token usage in diagnostic logs

![Foundry per-request token usage diagnostic flow](assets/images/foundry-per-request-token-usage.png)

Microsoft Foundry diagnostic settings can route resource logs to Log Analytics or Azure Storage. Use **Request and Response Logs** for request metadata and **Azure OpenAI Request Usage** for detailed token and latency records. This provides request-level usage without requiring the application to add a separate token-count logger.

| Diagnostic field | Operational use |
| --- | --- |
| `promptTokens` / `completionTokens` | Input and output token counts for cost and capacity analysis. |
| `modelName` / `modelDeploymentName` / `modelVersion` | Identify the model and deployment that handled the request. |
| `callerObjectId` | Available authenticated-caller context for supported Entra-authenticated requests. It can be empty on some request paths. |
| `cachedTokens` / cache-write fields | Measure prompt-cache reads and 30-minute or 12-hour cache-write usage. |
| `timeToFirstTokenMs` / `timeToLastTokenMs` | Measure streaming and response latency. |
| `CorrelationId` | Join records and correlate requests with application traces. |

Azure OpenAI Request Usage records contain arrays of integers for token fields and short-context or long-context fields, depending on how the request was processed. Token fields can be null when not applicable.

Enable `Audit Logs`, `Request and Response Logs`, `Azure OpenAI Request Usage`, and `AllMetrics` on the Foundry resource. The data can take up to two hours to appear. Configure retention, Azure RBAC, private destinations, and data handling before enabling it.

Example Log Analytics query:

```kusto
AzureDiagnostics
| where TimeGenerated > ago(24h)
| where _ResourceId =~ "<your-foundry-resource-id>"
| where Category == "AzureOpenAIRequestUsage"
| extend P = parse_json(properties_s)
| project
    TimeGenerated,
    CorrelationId,
    ModelDeploymentName = tostring(P.modelDeploymentName),
    ModelName = tostring(P.modelName),
    PromptTokens = P.promptTokens,
    CachedTokens = P.cachedTokens,
    GeneratedTokens = P.generatedTokens,
    TimeToFirstTokenMs = todouble(P.timeToFirstTokenMs),
    TimeToLastTokenMs = todouble(P.timeToLastTokenMs)
| order by TimeGenerated desc
| take 100
```

Diagnostic records are evidence for cost, performance, and caller context. They are not authorization or DLP enforcement. Test retention, caller context, and record visibility before relying on them for chargeback or compliance.

Public references:

- [Enable diagnostic logging for Microsoft Foundry](https://learn.microsoft.com/en-us/azure/foundry/how-to/diagnostic-logging)
- [Monitoring data reference for Azure OpenAI](https://learn.microsoft.com/en-us/azure/foundry/openai/monitor-openai-reference)
- [Monitor model deployments in Microsoft Foundry Models](https://learn.microsoft.com/en-us/azure/foundry/foundry-models/how-to/monitor-models)

## 1. Select an agent approach

- **Prompt agent:** define instructions, a model, and tools in the portal or SDK; Foundry hosts the agent. Start here when declarative behavior meets the need.
- **Hosted agent:** bring custom code and a supported framework in a container when specialized orchestration or execution control is needed. This increases engineering and operational design responsibilities; check current hosted-agent availability and networking support.
- **Model call without an agent:** use a direct model API if the application does not need tool selection or agent orchestration.

See the [prompt agent quickstart](https://learn.microsoft.com/en-us/azure/foundry/agents/quickstarts/prompt-agent), [hosted agent quickstart](https://learn.microsoft.com/en-us/azure/foundry/agents/quickstarts/quickstart-hosted-agent), and [model quickstart](https://learn.microsoft.com/en-us/azure/foundry/quickstarts/get-started-code).

## 2. Design a Fabric-grounded agent

For the Atlanta sales example, define an agent that answers sales-performance questions using a governed Fabric data product.

1. **Define the outcome:** answer quarterly revenue questions with a clear metric definition, period, and source. Decide which questions must be declined or escalated.
2. **Choose and deploy a model:** evaluate candidates against representative questions, tool use, latency, cost, region, and data-handling requirements. Do not assume the largest model is the best fit.
3. **Prepare the data:** publish a tested Fabric data agent over the curated data or choose another supported Fabric IQ item. See [Fabric data and MCP](fabric-mcp.md).
4. **Connect the tool:** follow the [Fabric IQ tool guide (preview)](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/fabric-iq), select the right hosted MCP server and connection identity, and attach it to the agent.
5. **Write instructions:** describe the task, tool selection, response format, handling of missing data, and limitations. Instructions guide behavior; they do not enforce security.
6. **Test and evaluate:** compare answers and source queries with an approved baseline, including denied users and ambiguous questions.
7. **Deploy and operate:** integrate the agent into the approved application or channel, monitor the complete path, and promote changes through controlled environments.

### Example agent instructions

```text
You assist authorized sales analysts with questions about historical sales.
For revenue and category questions, use the configured Fabric tool.
Use the data product's defined revenue and date conventions.
When the question is ambiguous, ask for a time period or other missing detail.
If the tool fails or access is denied, say so; do not invent values.
State the period and relevant assumptions in the response.
Do not perform business-system changes.
```

Adapt this example to the real tool description and data contract. A prompt cannot prevent an overprivileged identity from accessing data.

## 3. Understand tools and agent collaboration

| Need | Approach | Important boundary |
| --- | --- | --- |
| Query a Fabric item | Fabric IQ tool selects a supported hosted MCP server. | Currently documented as preview; available operations and authentication depend on the selected server. |
| Connect a different MCP server | Configure a [Foundry MCP tool](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/model-context-protocol) and supported project connection. | Review server trust, exposed tools, credentials, approvals, and network support. |
| Delegate to an A2A-compatible specialist | Configure the [Foundry A2A tool](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/agent-to-agent). | The remote endpoint must implement a supported A2A version and authorize the caller; an MCP endpoint is not automatically an A2A endpoint. |
| Coordinate multiple agents in code | Evaluate [Microsoft Agent Framework workflows](https://learn.microsoft.com/en-us/agent-framework/journey/workflows). | Check the selected orchestration, hosting, state, and approval capabilities. Foundry's earlier visual workflows were scheduled to retire December 1, 2026; see the [migration guidance](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/workflow). |

For new A2A integrations, Microsoft documents the `a2a` tool with protocol version 1.0; the older `a2a_preview` route uses version 0.3. Target capabilities and limitations still matter. Agent collaboration in Copilot Studio or an MCP tool call should not be labeled A2A unless the protocol is actually used.

## 4. Security and governance by design

For a detailed private-network architecture and operational checklist, see [Security architecture](security-architecture.md).

1. **Map identities:** document the end user, application, agent runtime, and identity used for each downstream connection. Choose delegated or shared access intentionally; verify what is supported for the specific tool.
2. **Apply least privilege:** grant only required Foundry roles and Fabric access. Check both the data-agent/item and its underlying sources, including relevant row- and column-level restrictions. Run positive and negative access tests.
3. **Test RLS by effective identity:** configure row-level security in the actual Fabric semantic model or supported data service. Compare allowed and denied synthetic users through the report, MCP tool, and agent answer. Do not claim RLS propagation or use a prompt to enforce it when the connection is shared.
4. **Protect secrets:** use supported project connections and managed credential practices instead of embedding secrets or bearer tokens in code, prompts, or logs. Review [MCP authentication](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/mcp-authentication).
5. **Protect the network:** determine whether endpoints are public or private, which DNS and network paths are required, and whether the selected tool and Fabric item support the intended private configuration. A private endpoint in one service does not automatically secure the whole path.
6. **Manage data boundaries:** review data classification, model/provider terms, geography, retention, trace contents, and whether results may leave Fabric's compliance boundary. Apply organizational policies before sending real data to any client.
7. **Control tool risk:** allow only trusted servers and necessary operations. Treat retrieved content and tool output as untrusted; test prompt injection and require approval for consequential actions.

### APIM managed identity and Purview end-user tracking

An APIM managed identity authenticates the gateway to Foundry or Azure. It is not a user identity. If Purview or security operations must correlate activity to an end user, configure both sides of the identity design:

- Authenticate the user in Entra and validate the access token or claims at the application/APIM boundary.
- Use managed identity only for the APIM-to-Foundry or other Azure backend connection.
- Preserve a privacy-approved end-user identifier or pseudonymous correlation key and one request/session ID across application, APIM, Foundry, MCP/Fabric, and Purview traces.
- Confirm which Purview for AI, Foundry trace, Fabric audit, Defender, and Sentinel fields are actually supported and licensed.
- Minimize prompt/response/claim retention, redact sensitive data, and never log raw tokens.

Do not present APIM managed identity as proof of end-user attribution. Test allowed and denied users and compare the identities and correlation IDs in each supported audit or monitoring record.

## 5. Foundry Evals

Foundry Evals can score existing query/response datasets, generate and evaluate model or agent responses, evaluate individual deployed interactions or complete conversations, and evaluate production traces where supported. Choose turn-level or conversation-level evaluation to match what the agent is expected to do. Check the current [evaluation overview](https://learn.microsoft.com/en-us/azure/foundry/concepts/evaluation-overview) for region, permissions, networking, and feature requirements.

Start with a small, versioned dataset of approved questions, expected facts or evidence, and allowed sources. The [synthetic move-exception evaluation dataset](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/evaluations/move-exceptions.jsonl) is a starter example; its `query` field supplies the test input, while `expected_move_ids` and `expected_behavior` can inform a task-specific rubric. Use synthetic or approved data, and review the evaluation service and judge-model data handling before using production traces.

For agents, use a task-specific rubric to score requirements such as correct source/tool use, supported facts, completeness, and read-only behavior. Pair it with relevant built-in quality or content-safety evaluators, and inspect individual examples and tool calls as well as aggregate metrics. Foundry evaluations can be run in the portal or SDK, added to CI/CD, or scheduled for production monitoring; compare candidate versions with a known baseline.

Evaluation measures observed behavior; it does not enforce permissions or prove that access controls work. Test authorized and denied identities separately, verify Fabric source permissions, and treat rubric/LLM-judge scores as signals that require human review. See [agent evaluation guidance](https://learn.microsoft.com/en-us/azure/foundry/observability/how-to/evaluate-agent).

| Dimension | Example check |
| --- | --- |
| Correctness | Compare revenue, date filters, and aggregation with a trusted report or query. |
| Grounding | Verify the relevant tool was used and the response reflects the returned data. |
| Access | Test users with different permissions, including a user who must not see the data. |
| Robustness | Test ambiguous questions, no results, unavailable sources, and timeouts. |
| Safety | Test malicious instructions in source content and attempts to invoke unauthorized tools. |
| Agent behavior | Check task completion, tool selection, refusal of unsupported actions, and handling of missing data. |
| Operations | Measure latency, token and capacity consumption, failure rates, and trace usefulness. |

Set acceptance thresholds with the business owner before testing. Do not copy a generic score threshold without validating it against the task and sample size. Evaluation scores are evidence, not proof of correctness or security. Some Foundry evaluation capabilities have region, permission, and feature requirements; confirm availability in the chosen setup. See [Foundry observability](https://learn.microsoft.com/en-us/azure/foundry/concepts/observability), [evaluation in Foundry](https://learn.microsoft.com/en-us/azure/foundry/concepts/evaluation-overview), and [agent evaluation](https://learn.microsoft.com/en-us/azure/foundry/observability/how-to/evaluate-agent).

## 6. Operate and improve

- Assign owners for the data product, agent, model, connections, application, and incident response.
- Version and review prompts, tool access, data definitions, and model changes; rerun the evaluation set before promotion.
- Monitor model and tool failures, Fabric capacity, latency, quality feedback, and unexpected access patterns; avoid recording unnecessary sensitive data.
- Plan for quota, throttling, timeouts, retries, and rollback. A retry or model fallback is not automatically safe or available.
- Review current pricing separately for Fabric, model inference, Foundry services, networking, and any Copilot Studio or channel usage.

**Next:** [Architecture overview](reference-architecture.md) | [Fabric integration walkthrough](fabric-mcp.md) | [Microsoft Foundry documentation](https://learn.microsoft.com/en-us/azure/foundry/)
