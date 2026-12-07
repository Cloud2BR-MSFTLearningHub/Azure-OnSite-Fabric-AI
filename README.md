# Azure On-Site: Fabric and AI

### Trusted data foundations, intelligent agents, and practical architecture

**Atlanta, USA** | Cloud2BR OSS - Learning Hub

Turn curated Fabric data into useful, governed AI experiences. This guide helps architects, data teams, makers, and developers choose an approach and explore how Fabric data agents can support Copilot Studio, Microsoft Foundry, and compatible MCP clients.

**[Explore the documentation site](https://cloud2br-msftlearninghub.github.io/Azure-OnSite-Fabric-AI/)** | **[View the reference implementation](https://github.com/Cloud2BR-MSFTLearningHub/Fabric-MCP-Agent2Agent)**

## Explore the guide

| Start here | What you will learn |
| --- | --- |
| [Fabric, Foundry, and AI agents](docs/fabric-foundry-agents.md) | Understand the data foundation, agent platform, integration, and a business scenario. |
| [Ignite 2026 updates](docs/ignite-2026.md) | Connect the latest Microsoft IQ, Fabric, Foundry, and agent governance announcements to this architecture. |
| [Architecture overview](docs/reference-architecture.md) | Follow the journey from data products to agents and client experiences. |
| [Security architecture](docs/security-architecture.md) | Plan private networking, data governance, threat protection, and optional security operations. |
| [Zero Trust demo](docs/zero-trust-demo.md) | Build a read-only Fabric and Foundry use case with explicit identity, network, and data controls. |
| [Choose your platform](docs/platform-selection.md) | Compare Microsoft 365 Copilot, Copilot Studio, Power Platform, and Foundry. |
| [Fabric data and MCP](docs/fabric-mcp.md) | Publish a Fabric data agent and evaluate supported connection paths. |
| [Microsoft Foundry deep dive](docs/foundry-deep-dive.md) | Design, build, evaluate, secure, and operate an AI agent. |
| [Infrastructure templates](docs/infrastructure.md) | Preview and deploy the private Foundry foundation with Bicep or Terraform. |

Terraform configuration is organized under [`terraform-infrastructure/`](terraform-infrastructure/README.md).
Bicep configuration is organized under [`bicep-infrastructure/`](bicep-infrastructure/README.md).

## Documentation

The site is built with [Material for MkDocs](https://squidfunk.github.io/mkdocs-material/) and deployed to GitHub Pages. To build locally, install `mkdocs-material` in a Python environment and run `mkdocs build --strict`; use `mkdocs serve` for local preview.

For official guidance and support, refer to the Microsoft documentation linked throughout the guides.
