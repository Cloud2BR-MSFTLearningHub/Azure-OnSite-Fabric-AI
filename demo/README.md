# Fabric MCP workshop demonstration

This demonstration connects to a **published Microsoft Fabric data agent MCP endpoint** or runs against the included synthetic move data. The live path is read-only and requires a separately configured Fabric workspace and identity.

## Requirements

- Python 3.10 or later
- Azure CLI for live Fabric mode
- A published Fabric data agent on a supported paid capacity
- Workspace and data-agent IDs
- Permission to the agent and underlying data sources

## Sample use case

The move-exception assistant identifies records that need human review. The [synthetic CSV](data/sample_moves.csv) can be uploaded to a Fabric lakehouse and organized into Bronze, Silver, and Gold layers before building a semantic model or data agent. The rows contain no customer or operational data.

Use the [Foundry agent instructions](foundry-agent-instructions.md) with a read-only agent. Do not attach tools that create, update, cancel, or dispatch records.

## Complete synthetic Fabric assets

- [Fabric medallion ML notebook](fabric_medallion_ml.ipynb) generates synthetic Bronze, Silver, and Gold move data and trains Isolation Forest anomaly detection.
- [Power BI report specification](powerbi/report-spec.json) defines the Executive Overview report layout.
- [Power BI DAX measures](powerbi/measures.dax) define Move Count, Exception Count, Exception Rate, cost, duration, and satisfaction.
- [Synthetic RLS roles](powerbi/rls-roles.dax) provide Executive, Regional, and Restricted role examples.
- [Copilot Studio agent instructions](copilot-studio-agent-instructions.md) define read-only tool and response boundaries.

These are repository handoff artifacts. They are not claims that a live Fabric tenant, F16 capacity, workspace, lakehouse, semantic model, report, ontology, data agent, or Copilot Studio agent is already provisioned.

## Foundry Evals

The [synthetic move-exception evaluation dataset](evaluations/move-exceptions.jsonl) is a starter set for evaluating the Foundry agent. Each JSONL row has a `query`, expected move IDs, and a description of the expected behavior. Use these as inputs to a task-specific rubric and inspect both the agent response and relevant tool calls.

Run evaluations only after configuring an agent, model, and evaluator in a Foundry project. The dataset does not represent a completed evaluation run. Test permitted and denied users separately; evaluator scores do not replace Fabric permissions or prove authorization. For supported portal, SDK, CI/CD, and scheduled workflows, see the [Foundry Evals guide](../docs/foundry-deep-dive.md#5-foundry-evals).

## Install

```bash
python -m pip install -r demo/requirements.txt
```

## Mock mode

```bash
python demo/query_fabric_mcp.py --mock \
  --question "Which moves need attention today?"
```

Mock mode never connects to Azure or Fabric.

Run the same tests used for the sample tool-selection safety checks:

```bash
python -m unittest discover -s demo
```

## Live Fabric MCP mode

```bash
az login
az account set --subscription <subscription-id>

python demo/query_fabric_mcp.py \
  --workspace-id <workspace-id> \
  --data-agent-id <data-agent-id> \
  --question "Which moves need attention today?"
```

The script requests a bearer token for `https://api.fabric.microsoft.com/.default`, initializes an MCP session, and calls a tool with a question/query/prompt input. If multiple compatible tools are exposed, select the reviewed read-only tool explicitly with `--tool-name`. It will not guess by calling the first available tool.

For a Zero Trust deployment path, network limitations, and the current resource inventory, see the [Zero Trust Fabric and Foundry demo guide](../docs/zero-trust-demo.md).

## Safety

- Do not commit credentials or tokens.
- Use approved sample or synthetic data for workshops.
- Test authorized and denied identities.
- Verify the published data agent, tenant, region, capacity, and permissions before presenting.
- MCP responses can leave Fabric's compliance boundary or geographic region depending on the client and applicable terms.
