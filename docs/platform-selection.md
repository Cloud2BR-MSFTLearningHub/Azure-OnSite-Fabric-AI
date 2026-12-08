# Choosing Copilot, Copilot Studio, Power Platform, or Foundry

Start with the business outcome, audience, required integrations, and operating team. These products can work together; selecting one does not exclude the others. Here, **Copilot** means Microsoft 365 Copilot unless another product is named.

For Ignite announcements about reusable context and Fabric apps, see [Ignite 2026 updates](ignite-2026.md).

| Choice | Start here when... | Typical owner | Considerations |
| --- | --- | --- | --- |
| **Microsoft 365 Copilot / Agent Builder** | Employees need assistance in Microsoft 365 and a simple agent grounded in approved organizational content. | Business user or maker, with IT governance | Check licensing, knowledge permissions, available agent capabilities, and supported deployment surfaces. |
| **Copilot Studio** | A team needs a managed low-code agent with tools, business processes, and supported channels such as Teams or a website. | Maker and IT team | Choose the appropriate harness, connectors, authentication, environment, channel, and billing model. Some scenarios need developer support. |
| **Power Platform** | The outcome is a business app, workflow, automation, or governed data process rather than only a conversation. | Maker, process owner, and IT team | Power Apps, Power Automate, Dataverse, and Copilot Studio can complement one another. Connector, environment, DLP, and license requirements vary. |
| **Microsoft Foundry** | Developers need model selection, APIs, custom agent code, evaluation, deployment, or Azure-centric control. | Application and AI engineering team | Foundry also supports declarative prompt agents; full-code hosting is optional. Validate model/feature availability, identity, networking, costs, and operational responsibilities. |

Sources: [Agent Builder and Copilot Studio](https://learn.microsoft.com/en-us/microsoft-365/copilot/extensibility/copilot-studio-experience), [Copilot Studio readiness](https://learn.microsoft.com/en-us/microsoft-copilot-studio/guidance/technical-readiness), [What is Foundry?](https://learn.microsoft.com/en-us/azure/foundry/what-is-foundry), and [Power Platform introduction](https://learn.microsoft.com/en-us/power-platform/developer/get-started).

## A practical decision path

1. **Is an existing Microsoft 365 experience enough?** Start with Microsoft 365 Copilot or Agent Builder for an eligible, appropriately licensed workforce scenario.
2. **Does the team need a conversational business process or multiple channels?** Consider Copilot Studio and verify the required harness, connectors, actions, and channels.
3. **Is the primary need a form, application, or workflow?** Consider Power Apps and Power Automate, optionally using an agent where conversation adds value.
4. **Do developers need model choice, custom code, complex integration, or an API-first application?** Consider Foundry.
5. **Need both a managed business experience and specialist engineering?** Consider combining Copilot Studio with an independently governed service or agent. Confirm an actual supported connector, API, or protocol and authentication path; do not assume every pair of agents connects natively.

## Example scenarios

| Business request | Starting point | Fabric role |
| --- | --- | --- |
| Sales managers ask about governed revenue metrics in Teams. | Copilot Studio agent with the documented Fabric IQ Data MCP tool; publish to a supported channel. | A published Fabric data agent answers over authorized curated data. |
| Analysts review a dashboard and need consistent calculations. | Power BI semantic model and report; add a conversational agent only where useful. | A governed semantic model provides shared business measures. |
| A user submits an exception for review and approval. | Power Apps and Power Automate, potentially invoked from an agent. | Fabric provides analytical context; the operational system and approval workflow remain authoritative. |
| An application needs a specialized, evaluated agent with custom code and tool integration. | Foundry prompt or hosted agent, selected by control and operations needs. | Fabric IQ tool can connect to a supported Fabric item or published data agent, subject to preview and configuration. |

## Questions to ask before deciding

- Who is the audience, and where must the experience appear?
- Is the data in Microsoft 365, Fabric, an operational system, or a combination?
- Must results respect each user's permissions, or is an explicitly approved shared identity appropriate?
- Does the solution only answer questions, or can it change business data?
- Who owns model quality, approvals, application operations, compliance, and support?
- Which licenses, capacity, consumption charges, region, and preview restrictions apply to this exact route?

**Next:** [Fabric data and MCP](fabric-mcp.md) | [Foundry deep dive](foundry-deep-dive.md) | [Foundry hosting, IQ, and capacity](foundry-agent-hosting-and-iq.md)
