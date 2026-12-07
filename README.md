# Azure On-Site: Fabric and AI

### Trusted data foundations, intelligent agents, and practical architecture

**Atlanta, USA** | Cloud2BR OSS - Learning Hub

Turn curated Fabric data into useful, governed AI experiences. This guide helps architects, data teams, makers, and developers choose an approach and explore how Fabric data agents can support Copilot Studio, Microsoft Foundry, and compatible MCP clients.

**[Explore the documentation site](https://cloud2br-msftlearninghub.github.io/Azure-OnSite-Fabric-AI/)** | **[View the reference implementation](https://github.com/Cloud2BR-MSFTLearningHub/Fabric-MCP-Agent2Agent)**

## Explore the guide

| Start here | What you will learn |
| --- | --- |
| [Fabric, Foundry, and AI agents](docs/fabric-foundry-agents.md) | Understand the data foundation, agent platform, integration, and a business scenario. |
| [Architecture overview](docs/reference-architecture.md) | Follow the journey from data products to agents and client experiences. |
| [Choose your platform](docs/platform-selection.md) | Compare Microsoft 365 Copilot, Copilot Studio, Power Platform, and Foundry. |
| [Fabric data and MCP](docs/fabric-mcp.md) | Publish a Fabric data agent and evaluate supported connection paths. |
| [Microsoft Foundry deep dive](docs/foundry-deep-dive.md) | Design, build, evaluate, secure, and operate an AI agent. |

## Important considerations

This repository is an educational architecture guide, not a deployed solution or an official support commitment. Feature availability, preview status, licensing, regional availability, and interfaces change; confirm the linked product documentation and your tenant configuration. Validate identity, permissions, network access, data handling, and cost before using organizational data.

The original workshop illustrations are conceptual. In particular, agent collaboration does not automatically mean that the Agent2Agent (A2A) protocol is used, and a client does not automatically gain access just because an MCP endpoint exists.

## Documentation

The site is built with [Material for MkDocs](https://squidfunk.github.io/mkdocs-material/) and deployed to GitHub Pages. To build locally, install `mkdocs-material` in a Python environment and run `mkdocs build --strict`; use `mkdocs serve` for local preview.

For official guidance and support, refer to the Microsoft documentation linked throughout the guides.
