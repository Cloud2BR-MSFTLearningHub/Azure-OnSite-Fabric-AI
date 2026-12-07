<div class="hero" markdown>

# Azure On-Site: Fabric and AI

**Atlanta, USA** | Cloud2BR OSS - Learning Hub

From trusted data products to AI experiences: an architecture and workshop guide for data teams, makers, developers, and architects.

</div>

## Follow the data, choose the experience

```mermaid
flowchart LR
    S["Operational sources"] --> D["Fabric: ingest and curate"]
    D --> G["Governed data products"]
    G --> A["Published Fabric data agent"]
    A --> M["MCP endpoint or supported integration"]
    M --> C["Copilot Studio agent"]
    M --> F["Foundry agent"]
    M --> X["Compatible MCP client"]
    C --> U["Supported user channels"]
    F --> U
```

The arrows represent **alternative integration paths**, not a guarantee of interoperability or a single mandatory chain. Fabric permissions, connection identity, client compatibility, product licensing, and network configuration must be checked for each path.

<div class="grid cards" markdown>

-   **Fabric, Foundry, and AI agents**

    ---

    Understand each platform, how they work together, and a practical business scenario.

    [Start the session guide](fabric-foundry-agents.md)

-   **Architecture overview**

    ---

    Explore the medallion foundation, data products, MCP, and agent collaboration.

    [View architecture](reference-architecture.md)

-   **Choose your platform**

    ---

    Compare Microsoft 365 Copilot, Copilot Studio, Power Platform, and Foundry.

    [Make a choice](platform-selection.md)

-   **Fabric data and MCP**

    ---

    Prepare a data agent, connect supported clients, and test authorization.

    [Follow the integration guide](fabric-mcp.md)

-   **Microsoft Foundry deep dive**

    ---

    Design, build, evaluate, secure, and operate an AI agent.

    [Explore Foundry](foundry-deep-dive.md)

</div>

## How to use this guide

1. Start with a business question and a data product owner.
2. Select the user experience and delivery platform that match the audience and skills.
3. Use the architecture and hands-on checklist to plan a small, read-only pilot.
4. Validate results and security with real tenant settings before considering production.

!!! note "Scope and currency"
    This is an educational guide, not a deployed solution. Reviewed December 7, 2026. Features, interfaces, licensing, regional availability, and preview status can change. Follow the linked product documentation and validate the specific configuration in your tenant. Preview capabilities have separate terms and may not be suitable for production.

**Next:** [Architecture overview](reference-architecture.md) | [Fabric MCP Agent-to-Agent reference repository](https://github.com/Cloud2BR-MSFTLearningHub/Fabric-MCP-Agent2Agent)
