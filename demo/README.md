# Fabric MCP workshop demonstration

This demonstration connects to a **published Microsoft Fabric data agent MCP endpoint** or runs in synthetic mock mode for presentation rehearsal.

## Requirements

- Python 3.10 or later
- Azure CLI for live Fabric mode
- A published Fabric data agent on a supported paid capacity
- Workspace and data-agent IDs
- Permission to the agent and underlying data sources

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

## Live Fabric MCP mode

```bash
az login
az account set --subscription <subscription-id>

python demo/query_fabric_mcp.py \
  --workspace-id <workspace-id> \
  --data-agent-id <data-agent-id> \
  --question "Which moves need attention today?"
```

The script requests a bearer token for `https://api.fabric.microsoft.com/.default`, initializes an MCP session, lists tools, and calls the first question-capable tool.

## Safety

- Do not commit credentials or tokens.
- Use approved sample or synthetic data for workshops.
- Test authorized and denied identities.
- Verify the published data agent, tenant, region, capacity, and permissions before presenting.
- MCP responses can leave Fabric's compliance boundary or geographic region depending on the client and applicable terms.
