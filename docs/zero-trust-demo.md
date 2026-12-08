# Zero Trust demo: Fabric and Foundry

**Atlanta, USA** | Read-only AI use case

This guide turns the private Foundry foundation into a staged Zero Trust demonstration using **synthetic move-exception data**. Zero Trust means verifying identity and authorization at every hop, granting only required access, and assuming that network location alone is not trust. A private endpoint is a network path, not authorization.

## Use case: move exception assistant

An operations user asks, “Which moves need attention today?” A Foundry agent queries a published, read-only Fabric data agent over the approved connection, summarizes the returned status and evidence, and flags missing or stale data for human review. The agent cannot update, cancel, dispatch, or otherwise change a move.

The sample data is in [`demo/data/sample_moves.csv`](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/data/sample_moves.csv). It is synthetic and safe to use when rehearsing the workflow. The Foundry agent instructions are in [`demo/foundry-agent-instructions.md`](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/foundry-agent-instructions.md).

The same Zero Trust pattern can be adapted to distinct business data and decisions across multiple sectors. See the [industry applications](fabric-foundry-agents.md#industry-applications) for a varied set of examples without repeating them here.

## Current environment snapshot

Read-only inspection on **December 7, 2026** found the Azure demo resource group contains the private Foundry foundation: a Foundry account and project, a VNet with an agent-runtime and private-endpoint subnet, a Foundry private endpoint, private DNS zones and links, and its network interface. The Foundry account has public network access and local key authentication disabled.

The inspected resource group does **not** contain a deployed model, configured agent network injection, Foundry IQ/Search, the Standard Agent supporting Storage/Cosmos DB/Key Vault, or Fabric capacity/workspace/items. The Terraform and Bicep templates currently create the Foundry/network foundation only. This snapshot covers that resource group, not every resource or Fabric workspace in the tenant.

## Target architecture

![Zero Trust architecture for a Fabric and Foundry AI use case](assets/images/zero-trust-fabric-foundry.png)

The preferred private route for this demonstration is:

1. The user authenticates to an approved client with Microsoft Entra ID. Apply the tenant's MFA, Conditional Access, device, and application-access policies.
2. The client reaches Foundry through the existing Foundry private endpoint from an approved connected network. The inbound endpoint does not secure the agent's outbound calls.
3. Configure the Foundry agent runtime for VNet injection into a dedicated subnet. The current `/24` delegated subnet is groundwork; the templates do not enable network injection.
4. Route the agent's read-only Fabric data-agent MCP call through Foundry's injected network to the Fabric workspace-specific private endpoint, using the documented delegated user/OBO connection where required. Fabric still enforces the user's workspace, item, and source permissions.
5. Add Foundry IQ only if the use case needs knowledge-base retrieval. Connect a configured knowledge base to approved sources; if using the Fabric Ontology knowledge source, treat it as a preview and validate its identity, network, residency, and data-processing boundaries independently.
6. Return the cited or source-grounded result to the user. A human makes any operational decision.

The VNet, Foundry resource, and Fabric workspace are separate trust boundaries. Confirm DNS and reachability from the **injected agent runtime**, not only from an administrator workstation.

## Fabric paths: choose deliberately

| Route | What it provides | Zero Trust caveat |
| --- | --- | --- |
| **Fabric data agent over workspace Private Link** | A supported data-agent MCP route from Foundry to a private Fabric workspace. | Requires network injection, the correct workspace-specific endpoint, DNS, a supported delegated identity, and permission checks at the data agent and source. Verify the current support matrix before disabling public access. |
| **Fabric IQ semantic-model tool** | Business metrics and semantics from a supported Power BI semantic model. | Microsoft's current guide documents this semantic-model path as **public network access only**. Entra and Power BI authorization still matter, but this is not an all-private path. Do not describe it as private-only. |
| **Foundry IQ with Fabric Ontology source** | Knowledge-base retrieval grounded in business entities and relationships. | The Fabric Ontology knowledge source is **preview**, performs live retrieval using an end-user OBO token, requires the same Entra tenant, and has separate processing and network considerations. Validate the specific path before use. |

These are different integrations. In particular, the Fabric IQ tool is not Foundry IQ, and the Foundry IQ Fabric Ontology source is not an MCP endpoint. Check current feature status, region, licensing, authentication, and network support against Microsoft's [Fabric IQ](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/tools/fabric-iq), [Fabric Ontology source for Foundry IQ](https://learn.microsoft.com/en-us/azure/search/agentic-knowledge-source-how-to-fabric-ontology), and [Foundry IQ network security](https://learn.microsoft.com/en-us/azure/search/agentic-retrieval-network-security) guidance.

## Zero Trust controls and acceptance checks

| Principle | Apply it to this demo | Verify before presenting |
| --- | --- | --- |
| **Verify explicitly** | Entra authentication for the user and application; delegated/OBO access for Fabric where supported; managed identities for Azure dependencies. Keep deployment and runtime identities separate. | Confirm the effective identity at each hop. Test users with and without Fabric access. |
| **Use least privilege** | Grant the agent only read access to the data agent and approved source. Scope Azure RBAC roles to required services. Do not attach write tools. | Confirm there is no path for the agent to change operational data. Validate item, source, row, and column restrictions where supported. |
| **Assume breach** | Disable public access only after private paths are verified. Configure each required private endpoint, private DNS zone/link, egress rule, and supported subnet separately. | From the injected subnet, verify private name resolution and HTTPS reachability. Test that an unapproved network is denied. |
| **Protect data** | Use synthetic records, Fabric permissions, Purview labels/DLP/audit where supported, and approved retention. Treat prompts and retrieved content as data. | Check the selected model and service processing locations, logs, retention, and any cross-boundary movement. |
| **Detect and respond** | Enable applicable Defender coverage and audit sources. Add Sentinel only if security operations needs cross-service correlation and has approved the cost and data flow. | Generate approved test events and verify that the expected owner can investigate and respond. |
| **Track end-user identity** | Preserve the validated Entra user context and request correlation separately from APIM, Foundry, and Fabric service identities. | Confirm the approved Purview/trace integration actually records the expected user or privacy-approved correlation. APIM managed identity is gateway authentication, not end-user identity. |

### Row-level security test

Configure RLS in the actual Fabric semantic model or supported data service. Record whether the MCP or tool connection uses a delegated/OBO identity or a shared identity. The agent prompt must not be used as a row filter.

- Test an allowed synthetic identity and a denied or limited synthetic identity through the report, MCP tool, and final agent answer.
- Compare the returned rows with the underlying semantic-model or source query.
- Verify RLS, workspace and item permissions, and object/column controls together. RLS alone does not protect tables or objects outside the rule.
- Recheck cached and gateway responses, because APIM or an application cache must not return rows the current identity cannot see.
- Require human review before any operational decision based on retrieved rows.

Read the [security architecture guide](security-architecture.md) before configuring tenant-level or workspace-level Fabric Private Link. Fabric outbound access protection and managed private endpoints are separate controls and are workload-specific.

## Build sequence

1. **Approve prerequisites and cost.** Confirm Fabric capacity/licensing, Foundry model and quota, Foundry IQ/Search tier, Cosmos DB, Storage, Key Vault, and Defender/Purview requirements. These services can incur ongoing charges. Check region and tenant policy.
2. **Prepare Fabric.** Create an approved non-production workspace and capacity. Upload the synthetic CSV, curate it through Bronze/Silver/Gold layers, define the semantic model, and publish a read-only Fabric data agent. Create an ontology only if the tenant and preview terms are approved.
3. **Complete Foundry.** Deploy an approved model, create the read-only agent with [`demo/foundry-agent-instructions.md`](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/foundry-agent-instructions.md), and configure only the selected Fabric connection. For Standard Agent with VNet injection, configure the required BYO Storage, Foundry IQ/Search, Cosmos DB, and Key Vault capability settings and their private access before creating the agent.
4. **Configure private paths.** Enable Foundry network injection using a dedicated delegated subnet; establish Fabric workspace Private Link for the selected data-agent route; configure private DNS and allowed egress. Keep the existing Foundry inbound private endpoint as a separate control.
5. **Authorize and test.** Assign the least-privileged connection identity, verify the agent and every source permission, and test positive, denied, stale-data, tool-error, and prompt-injection cases using synthetic records.
6. **Operate safely.** Review traces and audit evidence, cost, data handling, and response ownership. Require a human for any downstream action.

## What is and is not deployed

The existing Terraform and Bicep entry points provision the Foundry/network foundation and optional Fabric, workspace, and model resources. The live demo also has `gpt6luna-demo` and `text-embedding-3-large` Foundry deployments. They do not automatically create semantic models, reports, ontology items, Fabric IQ/Foundry IQ knowledge bases, Purview policies, Copilot Studio agents, or Defender/Sentinel onboarding.

Run the safe local sample and tool-selection checks from the repository root:

```powershell
python demo/query_fabric_mcp.py --mock --question "Which moves need attention today?"
python -m unittest discover -s demo
```

For a live connection, follow the [Fabric MCP demo guide](https://github.com/Cloud2BR-MSFTLearningHub/Azure-OnSite-Fabric-AI/blob/main/demo/README.md). Live Fabric use requires a published data agent, permission to its sources, and the correct tenant/network path; the mock mode is not a live AI agent.

## Screenshots and sensitive information

The diagram above is conceptual, not a screenshot of a connected tenant. Do not present it as proof of deployment. When an approved environment is available, capture only non-production screens with synthetic data. Use opaque redaction (not blur) for subscription/tenant/workspace IDs, user names, endpoints, IPs, credentials, and record-level data, then inspect the exported images at full resolution.

## Microsoft references

- [Zero Trust guidance](https://learn.microsoft.com/en-us/security/zero-trust/)
- [Foundry Agent Service private networking](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/virtual-networks)
- [Foundry Standard Agent setup](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/standard-agent-setup)
- [Fabric workspace-level Private Link](https://learn.microsoft.com/en-us/fabric/security/security-workspace-level-private-links-overview)
- [Fabric workspace outbound access protection](https://learn.microsoft.com/en-us/fabric/security/workspace-outbound-access-protection-overview)
