# Foundry Autopilot: code samples and deployment

An [Autopilot](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/autopilot-overview) is an organizational agent with an Entra agent identity **and an agent user account**. You build a reusable hosted-agent blueprint; after publication and administrator approval, teams create separate instances with their own identities and scoped access. Autonomy alone does not make an agent an Autopilot.

```mermaid
flowchart LR
  C[Python code] --> H[Foundry hosted agent]
  H --> B[Publish blueprint]
  B --> A[Admin approval]
  A --> T[Teams instance]
```

## Microsoft Learn quickstart: choose C# or Python

The [Build your first autopilot quickstart](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/agent-365#choose-a-code-sample) uses either of these equivalent language choices:

| Quickstart sample | Where to start | What to customize |
| --- | --- | --- |
| **C#** | [Foundry Autopilot agent for C#](https://github.com/microsoft-foundry/foundry-samples/tree/main/samples/csharp/foundry-autopilot-agent) | Agent instructions and tool manifest in the sample's `src` directory. |
| **Python** | [Foundry Autopilot agent for Python](https://github.com/microsoft-foundry/foundry-samples/tree/main/samples/python/foundry-autopilot-agent) | Agent instructions, tool manifest, and the sample's Foundry Toolbox configuration. |

Both samples include code, infrastructure, and scripts to build a containerized hosted agent and publish its blueprint. Choose your team's language and follow **that sample's** README. These are different samples from the direct-code Python Hello World walkthrough below: do not mix their deployment commands, hooks, requirements, or cleanup instructions.

### Prerequisites and ownership

- **Tenant and licenses:** Enroll in [Frontier](https://learn.microsoft.com/en-us/microsoft-agent-365/frontier), accept the Agent 365 terms, and verify an available Agent 365 Frontier seat before hiring. The quickstart describes a 25-seat preview subscription for eligible enrolled tenants and one seat per instance. The Frontier enrollment page and quickstart describe qualifying licenses differently, so have an administrator confirm current tenant eligibility and seat availability.
- **Tools and region:** Install Azure CLI, Azure Developer CLI, and Docker with its engine running. Check each sample's language prerequisites and use a [region supporting hosted agents](https://learn.microsoft.com/en-us/azure/foundry/agents/concepts/hosted-agents#region-availability), model availability, and quota.
- **Azure permissions:** The quickstart specifies Owner, or Contributor plus Role Based Access Control Administrator, at resource-group scope for provisioning and role assignments; Foundry User at project scope and registry push permissions for building; and Foundry User for publishing. The sample READMEs can specify broader access, so confirm the actual template and effective permissions before deployment.
- **Microsoft 365 permissions:** A Global Administrator or AI Administrator approves the blueprint. A user must be included in the administrator's hiring scope to create an instance. A published blueprint is not yet an approved or hired agent.

### Provision, approve, and hire

1. Obtain the [Foundry samples repository](https://github.com/microsoft-foundry/foundry-samples) and open **either** `samples\csharp\foundry-autopilot-agent` **or** `samples\python\foundry-autopilot-agent` in a terminal. Read its `azure.yaml`, infrastructure, scripts, tool permissions, and README before running anything.
2. Authenticate both CLIs and preview the planned infrastructure:

    ```powershell
    az login --tenant <tenant-id>
    azd auth login --tenant <tenant-id>
    azd provision --preview
    ```

    Replace `<tenant-id>` with the intended tenant. Confirm the subscription, region, resource group, costs, and role assignments. The quickstart's provisioning also runs hooks that build and publish the blueprint; a preview of infrastructure is not a substitute for reviewing those scripts and their side effects.
3. If approved, run `azd provision` from that sample folder. The quickstart describes provisioning a Foundry account and project, model deployment, container registry, Application Insights, Log Analytics, and role assignments, followed by building the agent image and submitting publication. Check the sample's current templates for additional resources and costs. Run `azd env get-values` to inspect deployment identifiers; treat environment output as potentially sensitive.
4. An administrator opens the [Microsoft 365 admin center requests](https://admin.cloud.microsoft/?#/agents/all/requested), selects the pending blueprint, reviews the publish audience and hiring scope, applies a policy template, reviews requested permissions and grants consent, then publishes. Confirm the blueprint is **Available** in the registry. Consent to a tool's permissions does not itself grant access to a team's data.
5. A user in the hiring scope opens Teams **Apps > Agents for your team**, selects the blueprint, and creates an instance with a name, alias, domain, and manager. Creation is asynchronous. Each instance has its own agent identity and agent user account, consumes a seat, and should be tested with only approved access and synthetic data.

If publication or hiring fails, check tenant enrollment, free seats, administrator approval, hiring scope, registry push permissions, Docker, and region support. Azure resources may remain after a partial failure; inspect them rather than retrying blindly. Do not run `azd down` on shared environments such as `rg-fabric-ai-foundry`: it can remove resources. Deleting Azure resources also does not retire already-hired instances or the blueprint.

### What publishing means

The quickstart's [publish API](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/agent-365#the-publish-api) uses `publishAsAutopilot: true` and `publishScope: "Tenant"` to submit a tenant blueprint, along with required display and developer metadata. This is different from publishing a regular agent to an agent store. The sample scripts handle the call; for custom automation, follow the current preview API schema and never store tokens or secrets in publication metadata.

The blueprint defines the code and available capabilities; each approved instance has separate identity and access. An agent version updates runtime behavior, while publishing manages the blueprint and user-facing metadata. Review versions, consent, policies, and downstream authorization separately. This workflow does not automatically grant Fabric access or configure Purview end-user attribution.

## Choose an official Python sample

| Sample | What it demonstrates |
| --- | --- |
| [Hello World](https://github.com/microsoft-foundry/foundry-samples/tree/main/samples/python/autopilot-agents/hello-world) | Respond to Teams direct messages, group chats, and tagged channel messages using a Foundry model. Start here. |
| [Foundry Toolbox](https://github.com/microsoft-foundry/foundry-samples/tree/main/samples/python/autopilot-agents/foundry-toolbox) | Use Microsoft Learn MCP and Bing-backed Web Search through one Toolbox. Use public inputs only and review web-search charges and data boundaries. |
| [Meeting Assistant](https://github.com/microsoft-foundry/foundry-samples/tree/main/samples/python/autopilot-agents/meeting-assistant) | Agenda reminders and transcript-grounded closure reports. |
| [Routines](https://github.com/microsoft-foundry/foundry-samples/tree/main/samples/python/autopilot-agents/routines) | Timers and recurring reminders in a personal Teams chat. |
| [Calendar Assistant](https://github.com/microsoft-foundry/foundry-samples/tree/main/samples/python/autopilot-agents/calendar-assistant) | Find and schedule meeting times with an explicit approval step. |

The [sample collection](https://github.com/microsoft-foundry/foundry-samples/tree/main/samples/python/autopilot-agents) contains the actual Python source, configuration, and shared scripts. The following walkthrough uses that source rather than a partial standalone substitute.

## Run the Hello World sample

**Prerequisites:** PowerShell 7, Azure CLI 2.80+, Azure Developer CLI (`azd`) 1.32+, Python 3.11+ locally, and the `azure.ai.agents` extension 1.0.0-beta.16+. The sample's hosted runtime uses Python 3.13. You also need a supported Foundry hosted-agent region, a Responses-compatible model and quota, Agent 365 and qualifying Microsoft 365 licensing, and the permissions listed in the [sample prerequisites](https://github.com/microsoft-foundry/foundry-samples/tree/main/samples/python/autopilot-agents/hello-world#step-1-install-the-prerequisites).

Provisioning requires resource-management permissions; deploying requires Foundry project permissions. Publication, blueprint approval, and Teams instance creation have separate license, role, and tenant-policy requirements. Check pricing and region support first. Provisioning can create billable resources; review the sample and target environment before running it.

1. Obtain the [Foundry samples repository](https://github.com/microsoft-foundry/foundry-samples) and retain the whole `samples\python\autopilot-agents` directory, including its shared `scripts` directory. From that directory:

    ```powershell
    Set-Location .\hello-world
    azd ext install azure.ai.agents
    az login --tenant <tenant-id>
    azd auth login --tenant-id <tenant-id>
    azd env new my-hello-world
    ```

    Replace `<tenant-id>` with the intended tenant. Both sign-ins are required. If the extension is already installed, use `azd ext upgrade azure.ai.agents`.

2. Provision and deploy:

    ```powershell
    azd provision
    azd deploy
    azd ai agent show
    ```

    During provisioning, select the intended subscription, resource group, Foundry resource, project, and model deployment. The sample can create or reuse them. For this repository's environment, use `rg-fabric-ai-foundry` only after verifying access and that the existing project, model, networking, region, and quota support the sample; an existing resource is not proof of compatibility. A newly created deployment can incur charges. Do not run `azd down` against an environment using shared resources.

3. Review the `activity.publish` metadata in the sample's `azure.yaml`, including the organization, privacy, and terms URLs. Then publish:

    ```powershell
    azd ai agent publish
    ```

    Publishing submits a blueprint; it does **not** make a Teams instance available. An AI Administrator or Global Administrator must approve it in the Microsoft 365 admin center. A licensed user then creates an instance in Teams under **Apps > Agents for your team**, subject to tenant app policies.

4. Send a synthetic test message in a direct chat. Test a group chat and a tagged channel message as needed. Verify the response, agent identity, allowed users, permissions, and appropriate Foundry/Agent 365 telemetry. The sample logs message text, so do not submit sensitive content.

### Understand the code

Read the sample's [Python host and handlers](https://github.com/microsoft-foundry/foundry-samples/blob/main/samples/python/autopilot-agents/hello-world/agent/app.py) together with its [routing](https://github.com/microsoft-foundry/foundry-samples/tree/main/samples/python/autopilot-agents/hello-world/agent). The host uses `ActivityAgentServerHost` with `digital_worker=True`; handlers receive Teams activities, call a Foundry model through the project client, and send a reply. This sample handles each message without conversation history. The deployed agent and its instance permissions are not the same as the signed-in user's delegated permissions.

For example, the model-call portion of a handler can be structured like this. It is an illustrative function, not a complete Teams host; use the official sample for routing and deployment:

```python
import os

from azure.ai.projects.aio import AIProjectClient
from azure.identity.aio import DefaultAzureCredential


async def answer_message(message: str) -> str:
    async with DefaultAzureCredential() as credential:
        async with AIProjectClient(
            endpoint=os.environ["FOUNDRY_PROJECT_ENDPOINT"],
            credential=credential,
        ) as project:
            response = await project.get_openai_client().responses.create(
                model=os.environ["AZURE_AI_MODEL_DEPLOYMENT_NAME"],
                input=message,
            )
            return response.output_text
```

The host supplies the endpoint, deployment, and identity in the sample's environment. Restrict prompts and tools to approved data, and handle errors and response delivery in the host.

After code changes, run `azd deploy` and use the sample's shared session-stop script to move later invocations to the new deployment. Republish when publication metadata changes, not for code-only updates. See the [sample update instructions](https://github.com/microsoft-foundry/foundry-samples/tree/main/samples/python/autopilot-agents/hello-world#optional-change-the-agents-code-and-behavior).

## Extend with Toolbox

The [Foundry Toolbox walkthrough](https://github.com/microsoft-foundry/foundry-samples/tree/main/samples/python/autopilot-agents/foundry-toolbox) adds the `azure.ai.toolboxes` extension and a project Toolbox with Microsoft Learn MCP and Web Search. Follow its separate provision, Toolbox creation, deploy, publish, approval, and Teams steps. Model and Toolbox access must be granted to the relevant hosted identity. Web Search can process data outside Foundry's compliance and geographic boundaries and incurs additional charges. These public, read-only tools do not grant access to Fabric.

To ground an Autopilot in Fabric, separately design and test a supported data-agent/tool connection, effective identity, workspace and item permissions, and RLS; adding a tool or blueprint never automatically grants access. See [Fabric and MCP](fabric-mcp.md) and [APIM, Foundry, and Purview identity](foundry-purview-identity.md).

**Status:** These are learning and deployment instructions. This repository does not claim that an Autopilot, Teams instance, model, or Toolbox has been deployed.
