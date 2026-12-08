# Terraform infrastructure

The Terraform root module lives in `src/`. Use `infra/deploy.ps1 -Engine terraform` from the repository root to preview or deploy it. The wrapper supplies deployment values at runtime and keeps the Terraform state under `%LOCALAPPDATA%\TerraformState\Azure-OnSite-Fabric-AI\terraform.tfstate`.

## Layout

```text
terraform-infrastructure/
├── README.md
└── src/
    ├── main.tf
    ├── variables.tf
    ├── provider.tf
    ├── terraform.tfvars.example
    ├── optional/
    │   └── remote-storage.tf
    └── outputs.tf
```

Create `src/terraform.tfvars` from the example only when running Terraform directly. The root `.gitignore` excludes `*.tfvars` and Terraform state; the local `.gitignore` here excludes `.terraform.lock.hcl` as requested. The lock file is normally committed to pin exact provider selections; ignoring it means each fresh `terraform init` can select a newer compatible provider version.

The file under `src/optional/` is deliberately separate from the root module: Terraform only loads `.tf` files from the selected working directory, not its subdirectories. Keep remote-state bootstrap separate from the workload state it will store; configure private connectivity, identity-based access, and migration before enabling an Azure Storage backend.

By default, the module deploys only the private Foundry/network foundation. Pass `-IncludeAgentDependencies` to the deployment wrapper to also create private Azure Storage, Azure AI Search Basic, serverless Cosmos DB for NoSQL, Key Vault, and their private endpoints and DNS zones. Search Basic and private endpoints have recurring costs; Cosmos DB usage and storage are billable. These resources are not connected to the Foundry project and do not create capability hosts, resource connections, a model deployment, or a working agent. See [the infrastructure guide](../docs/infrastructure.md) before opting in.

## Prerequisites

- Terraform 1.5 or later and Azure CLI.
- `az login --tenant <tenant-id>` with access to the target subscription.
- An existing or explicitly created resource group.
- Provider registration and permissions for Foundry/Cognitive Services, networking, private DNS, and any opt-in resources.
- Azure regions, VNet address ranges, Fabric SKU, model, quota, and license availability confirmed for the target subscription.

Set the target subscription before running the wrapper:

```powershell
$env:AZURE_SUBSCRIPTION_ID = '<subscription-id>'
az account set --subscription $env:AZURE_SUBSCRIPTION_ID
```

## Recommended wrapper deployment

From the repository root, preview the base private Foundry foundation:

```powershell
.\infra\deploy.ps1 `
  -Engine terraform `
  -SubscriptionId $env:AZURE_SUBSCRIPTION_ID `
  -ResourceGroupName rg-fabric-ai-foundry `
  -Location eastus2
```

Review the Terraform plan. If the resource group does not exist, preview mode intentionally stops before creating it. Apply the base foundation with:

```powershell
.\infra\deploy.ps1 `
  -Engine terraform `
  -SubscriptionId $env:AZURE_SUBSCRIPTION_ID `
  -ResourceGroupName rg-fabric-ai-foundry `
  -Location eastus2 `
  -Apply
```

Opt into dependencies and SaaS/Azure features only when approved:

```powershell
# Private Storage, Search, Cosmos DB, Key Vault, and private endpoints
.\infra\deploy.ps1 -Engine terraform -IncludeAgentDependencies -Apply

# Fabric F16 capacity and, only after tenant entitlement is verified, a Fabric workspace
.\infra\deploy.ps1 -Engine terraform -IncludeFabricCapacity -FabricCapacitySku F16 -FabricCapacityLocation centralus -IncludeFabricWorkspace -FabricWorkspaceName "Fabric AI Demo" -Apply

# Foundry model deployment
.\infra\deploy.ps1 -Engine terraform -IncludeFoundryModel -Apply

# Purview account
.\infra\deploy.ps1 -Engine terraform -IncludePurview -Apply

# Deploy the prompt agent after the Foundry model and project are available
.\infra\deploy.ps1 -Engine terraform -IncludeFoundryModel -IncludeFoundryAgent -Apply

# Detect the active laptop public IPv4 and add it to supported Azure resource firewalls
.\infra\deploy.ps1 -Engine terraform -IncludeClientIpAllowlist -Apply

# Create or verify the Fabric workspace demo, semantic model, report, and data agent
.\infra\deploy.ps1 -Engine terraform -IncludeFabricWorkspace -IncludeFabricDemo -Apply
```

The wrapper verifies the subscription and resource group, creates the resource group only with `-Apply`, keeps Terraform state under `%LOCALAPPDATA%\TerraformState\Azure-OnSite-Fabric-AI\terraform.tfstate`, and displays a preview unless `-Apply` is supplied. Never commit state or plan files.

## Direct Terraform use

Create or select the resource group, copy the example variables, and replace the placeholder values:

```powershell
az group create --name rg-fabric-ai-foundry --location eastus2 --subscription $env:AZURE_SUBSCRIPTION_ID
Copy-Item terraform-infrastructure/src/terraform.tfvars.example terraform-infrastructure/src/terraform.tfvars
Set-Location terraform-infrastructure/src
```

Initialize Terraform with the same protected local state path used by the wrapper:

```powershell
$statePath = Join-Path $env:LOCALAPPDATA 'TerraformState\Azure-OnSite-Fabric-AI\terraform.tfstate'
terraform init -input=false -backend-config="path=$statePath"
terraform plan -input=false -var-file=terraform.tfvars
terraform apply -input=false -var-file=terraform.tfvars
Set-Location ../../
```

`terraform apply` changes Azure resources. Review `terraform plan` and remove or protect `terraform.tfvars` and state before sharing a clone.
## Optional Microsoft Fabric capacity

Set `deploy_fabric_capacity=true` and `fabric_capacity_sku` to create a Microsoft Fabric capacity in the target resource group. F16 is only the default/current live example. Select F2/F4/F8/F16/F32/F64 or another currently supported F SKU according to workload, concurrency, data/refresh volume, Spark use, latency, region quotas, and cost. The capacity is opt-in because it incurs recurring Fabric capacity charges. Administrators default to the Terraform identity's Entra object ID; set `fabric_capacity_admin_members` to an explicit list of Entra user or service-principal object IDs.

The Terraform module follows the proven AzureAD/Fabric Terraform provider pattern. F16 `fabric4de67ff8b9f58` is the current live example in Central US and is imported into state. The module can create a workspace through `microsoft/fabric` when `deploy_fabric_workspace=true`, after active Fabric entitlement is confirmed. The module does not create medallion/lakehouse/warehouse items, semantic models, RLS, ontology, or data-agent endpoints. Configure those separately after workspace creation.

Use `fabric_capacity_location` to select a region and `fabric_capacity_sku` to select the capacity size. Recommended candidate order for constrained subscriptions is Central US, East US, East US 2, West US 2, and West US 3. Treat SKU support, quota, and regional availability as separate checks, and stop when an existing active selected SKU is found instead of creating duplicate capacities.

## Optional Foundry model deployment

Set `deploy_foundry_model=true` or use `-IncludeFoundryModel` to manage the demo model deployment. The default is `gpt6luna-demo` using `gpt-6-luna`, version `2026-09-22`, `GlobalStandard`, and capacity `1`. Model inference and capacity can incur charges.

Set `deploy_foundry_embedding=true` or use `-IncludeFoundryEmbedding` to manage the live `text-embedding-3-large` deployment. The default deployment name and model name are `text-embedding-3-large`, version `1`, with Standard SKU and capacity `1`. Confirm region and embedding quota before applying.

The Terraform demo profile defaults `enable_demo_public_access=true` for simple Foundry and service access. Set it to `false` for private-only deployment. Azure tenant policy or service restrictions can still keep Purview, Storage, Cosmos DB, or Key Vault private; the private endpoints and DNS zones remain available.
