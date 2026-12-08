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

## Direct Terraform use

From `terraform-infrastructure/src`, initialize the same protected local state backend used by the wrapper:

```powershell
$statePath = Join-Path $env:LOCALAPPDATA 'TerraformState\Azure-OnSite-Fabric-AI\terraform.tfstate'
terraform init -input=false -backend-config="path=$statePath"
terraform plan -var-file=terraform.tfvars
```

For deployments, prefer the repository wrapper so it verifies the subscription and resource group, previews changes, and applies only when `-Apply` is supplied. Add `-IncludeAgentDependencies` to opt in to the additional private resources. See [the infrastructure guide](../docs/infrastructure.md).
## Optional Microsoft Fabric capacity

Set `deploy_fabric_capacity=true` and `fabric_capacity_sku` to create a Microsoft Fabric capacity in the target resource group. F16 is only the default/current live example. Select F2/F4/F8/F16/F32/F64 or another currently supported F SKU according to workload, concurrency, data/refresh volume, Spark use, latency, region quotas, and cost. The capacity is opt-in because it incurs recurring Fabric capacity charges. Administrators default to the Terraform identity's Entra object ID; set `fabric_capacity_admin_members` to an explicit list of Entra user or service-principal object IDs.

The Terraform module follows the proven AzureAD/Fabric Terraform provider pattern. F16 `fabric4de67ff8b9f58` is the current live example in Central US and is imported into state. The module can create a workspace through `microsoft/fabric` when `deploy_fabric_workspace=true`, after active Fabric entitlement is confirmed. The module does not create medallion/lakehouse/warehouse items, semantic models, RLS, ontology, or data-agent endpoints. Configure those separately after workspace creation.

Use `fabric_capacity_location` to select a region and `fabric_capacity_sku` to select the capacity size. Recommended candidate order for constrained subscriptions is Central US, East US, East US 2, West US 2, and West US 3. Treat SKU support, quota, and regional availability as separate checks, and stop when an existing active selected SKU is found instead of creating duplicate capacities.

## Optional Foundry model deployment

Set `deploy_foundry_model=true` or use `-IncludeFoundryModel` to manage the demo model deployment. The default is `gpt41mini-demo` using `gpt-4.1-mini`, `GlobalStandard`, capacity `1`, and `Microsoft.DefaultV2`. Model inference and capacity can incur charges. The live deployment is imported into Terraform state and can be previewed or updated without recreating the existing Foundry account/project.
