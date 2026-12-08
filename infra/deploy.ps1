[CmdletBinding()]
param(
  [ValidateSet('bicep', 'terraform')]
  [string] $Engine = 'bicep',

  [string] $SubscriptionId = $env:AZURE_SUBSCRIPTION_ID,

  [string] $ResourceGroupName = 'rg-fabric-ai-foundry',

  [string] $Location = 'eastus2',

  [string] $AgentSearchLocation = 'eastus',

  [string] $FabricCapacityLocation,

  [ValidatePattern('^F[0-9]+$')]
  [string] $FabricCapacitySku = 'F16',

  [string[]] $FabricCapacityLocations = @('centralus', 'eastus', 'eastus2', 'westus2', 'westus3'),

  [string] $VnetAddressPrefix = '10.80.0.0/16',

  [string] $AgentSubnetPrefix = '10.80.0.0/24',

  [string] $PrivateEndpointSubnetPrefix = '10.80.1.0/24',

  [switch] $IncludeAgentDependencies,

  [switch] $IncludeFabricCapacity,

  [switch] $IncludeFabricWorkspace,

  [switch] $IncludeFoundryModel,

  [switch] $IncludeFoundryEmbedding,

  [switch] $IncludeFoundryAgent,

  [switch] $IncludePurview,

  [string] $FabricCapacityAdminMember,

  [string] $FabricWorkspaceName,

  [switch] $IncludeClientIpAllowlist,

  [switch] $IncludeFabricDemo,

  [string] $ClientIpAddress,

  [bool] $EnableDemoPublicAccess = $true,

  [switch] $Apply
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$FabricCapacitySku = $FabricCapacitySku.ToUpperInvariant()

function Invoke-CheckedCommand {
  param(
    [Parameter(Mandatory)]
    [string] $Command,

    [Parameter(Mandatory)]
    [string[]] $Arguments
  )

  & $Command @Arguments
  if ($LASTEXITCODE -ne 0) {
    throw "$Command failed with exit code $LASTEXITCODE."
  }
}

function Register-ProviderIfNeeded {
  param(
    [Parameter(Mandatory)]
    [string] $Namespace
  )

  $registrationState = & $azPath provider show --namespace $Namespace --subscription $SubscriptionId --query registrationState --output tsv
  if ($LASTEXITCODE -ne 0) {
    throw "Unable to inspect resource provider '$Namespace'."
  }
  if ($registrationState -ne 'Registered') {
    Write-Output "Registering resource provider '$Namespace'..."
    Invoke-CheckedCommand -Command $azPath -Arguments @(
      'provider', 'register',
      '--namespace', $Namespace,
      '--subscription', $SubscriptionId,
      '--wait',
      '--output', 'none'
    )
  }
}

function Assert-FabricWorkspaceEntitlement {
  $signedInUser = & $azPath ad signed-in-user show --query '{Id:id,UPN:userPrincipalName}' --output json 2>$null
  if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($signedInUser)) {
    throw 'Unable to verify the signed-in Fabric identity. Sign in with `az login --tenant <tenant-id>` and verify access to the selected tenant.'
  }

  $identity = $signedInUser | ConvertFrom-Json
  $tenantId = & $azPath account show --subscription $SubscriptionId --query tenantId --output tsv 2>$null
  if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($tenantId)) {
    throw "Unable to verify the tenant for subscription '$SubscriptionId'."
  }
  $licenseResponse = & $azPath rest --method get `
    --url 'https://graph.microsoft.com/v1.0/me?$select=id,userPrincipalName,assignedLicenses' `
    --output json 2>$null
  if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($licenseResponse)) {
    throw "Unable to verify Microsoft 365/Fabric licenses for '$($identity.UPN)'. Grant Microsoft Graph read access or verify the user in the tenant admin center."
  }

  $licenseData = $licenseResponse | ConvertFrom-Json
  $assignedLicenseCount = @($licenseData.assignedLicenses).Count
  if ($assignedLicenseCount -eq 0) {
    throw "Fabric workspace creation is blocked: '$($identity.UPN)' has no assigned Microsoft 365 or Fabric licenses in tenant '$tenantId'. Sign in to https://app.fabric.microsoft.com with the licensed profile and complete Fabric signup, or ask the tenant administrator to assign a supported Fabric/Microsoft 365 license to '$($identity.UPN)'. Azure CLI identity remains '$($identity.UPN)'; the capacity administrator or Azure subscription identity may differ."
  }

  Write-Output "Verified $assignedLicenseCount assigned tenant license(s) for '$($identity.UPN)' before Fabric workspace creation."
}

if ([string]::IsNullOrWhiteSpace($SubscriptionId)) {
  throw 'Set AZURE_SUBSCRIPTION_ID or pass -SubscriptionId. The subscription ID is not stored in this repository.'
}

$azCommand = Get-Command az -ErrorAction SilentlyContinue
if ($azCommand) {
  $azPath = $azCommand.Source
}
else {
  $azPath = Join-Path $env:ProgramFiles 'Microsoft SDKs\Azure\CLI2\wbin\az.cmd'
  if (-not (Test-Path -LiteralPath $azPath)) {
    throw 'Azure CLI was not found. Install it from https://learn.microsoft.com/cli/azure/install-azure-cli-windows and open a new PowerShell session.'
  }
}

$azDirectory = Split-Path -Parent $azPath
if (-not ($env:PATH -split ';' | Where-Object { $_ -ieq $azDirectory })) {
  $env:PATH = "$azDirectory;$env:PATH"
}

Push-Location $PSScriptRoot
try {
  $accountId = & $azPath account show --subscription $SubscriptionId --query id --output tsv
  if ($LASTEXITCODE -ne 0) {
    throw 'Azure CLI authentication or subscription access failed. Sign in with `az login` and verify the selected subscription.'
  }
  if ($accountId -ne $SubscriptionId) {
    throw 'Azure CLI returned a different subscription than the one requested.'
  }

  if ($IncludeClientIpAllowlist.IsPresent -and [string]::IsNullOrWhiteSpace($ClientIpAddress)) {
    try {
      $ClientIpAddress = (Invoke-RestMethod -Uri 'https://api.ipify.org' -UseBasicParsing).Trim()
    }
    catch {
      throw 'Unable to detect the deployment laptop public IPv4 address. Pass -ClientIpAddress explicitly.'
    }
  }
  if ($IncludeClientIpAllowlist.IsPresent) {
    $octets = $ClientIpAddress.Split('.')
    if ($octets.Count -ne 4 -or $octets.Where({ $_ -notmatch '^\d{1,3}$' -or [int]$_ -gt 255 }).Count -ne 0) {
      throw "Invalid deployment laptop IPv4 address '$ClientIpAddress'."
    }
    Write-Host "Deployment laptop public IPv4 allowlist: $ClientIpAddress"
  }

  if ($IncludeFabricWorkspace.IsPresent) {
    Assert-FabricWorkspaceEntitlement
  }

  if ($Apply) {
    Register-ProviderIfNeeded -Namespace 'Microsoft.CognitiveServices'
    Register-ProviderIfNeeded -Namespace 'Microsoft.Network'
    if ($IncludeAgentDependencies.IsPresent) {
      Register-ProviderIfNeeded -Namespace 'Microsoft.Storage'
      Register-ProviderIfNeeded -Namespace 'Microsoft.Search'
      Register-ProviderIfNeeded -Namespace 'Microsoft.DocumentDB'
      Register-ProviderIfNeeded -Namespace 'Microsoft.KeyVault'
    }
    if ($IncludeFabricCapacity.IsPresent) {
      Register-ProviderIfNeeded -Namespace 'Microsoft.Fabric'
    }
    if ($IncludePurview.IsPresent) {
      Register-ProviderIfNeeded -Namespace 'Microsoft.Purview'
    }
  }

  $groupExists = & $azPath group exists --name $ResourceGroupName --subscription $SubscriptionId --output tsv
  if ($LASTEXITCODE -ne 0) {
    throw 'Unable to check resource-group access; no resource group or infrastructure was changed.'
  }

  if ($groupExists -ne 'true') {
    if (-not $Apply) {
      throw "Resource group '$ResourceGroupName' does not exist. Preview did not create it. Re-run with -Apply to create the group and deploy."
    }
    Invoke-CheckedCommand -Command $azPath -Arguments @(
      'group', 'create',
      '--name', $ResourceGroupName,
      '--location', $Location,
      '--subscription', $SubscriptionId,
      '--output', 'none'
    )
  }
  else {
    Write-Output "Reusing existing resource group '$ResourceGroupName'."
  }

  if ($Engine -eq 'bicep') {
    if ($IncludeFabricCapacity.IsPresent -and [string]::IsNullOrWhiteSpace($FabricCapacityAdminMember)) {
      $FabricCapacityAdminMember = & $azPath ad signed-in-user show --query id --output tsv 2>$null
      if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($FabricCapacityAdminMember)) {
        throw 'Fabric capacity creation requires an Entra user or service-principal object ID. Pass -FabricCapacityAdminMember explicitly.'
      }
    }

    if ($Apply) {
      $stateDirectory = Join-Path $env:LOCALAPPDATA 'TerraformState\Azure-OnSite-Fabric-AI'
      $statePath = Join-Path $stateDirectory 'terraform.tfstate'
      if ((Test-Path -LiteralPath $statePath) -and
          ((Get-Content -LiteralPath $statePath -Raw) -match [regex]::Escape($ResourceGroupName))) {
        throw "This resource group is Terraform-managed in the local state. Use -Engine terraform or a separate resource group for Bicep; the script prevented a duplicate Bicep deployment."
      }
    }

    $repositoryRoot = Split-Path $PSScriptRoot -Parent
    $template = Join-Path $repositoryRoot 'bicep-infrastructure\src\main.bicep'
    $parameters = @(
      'deployment', 'group', 'what-if',
      '--name', 'fabric-ai-preview',
      '--resource-group', $ResourceGroupName,
      '--subscription', $SubscriptionId,
      '--template-file', $template,
      '--parameters', "location=$Location",
      '--parameters', "agentSearchLocation=$AgentSearchLocation",
      '--parameters', "fabricCapacityLocation=$FabricCapacityLocation",
      '--parameters', "fabricCapacitySku=$FabricCapacitySku",
      '--parameters', "vnetAddressPrefix=$VnetAddressPrefix",
      '--parameters', "agentSubnetPrefix=$AgentSubnetPrefix",
      '--parameters', "privateEndpointSubnetPrefix=$PrivateEndpointSubnetPrefix",
      '--parameters', "deployAgentDependencies=$($IncludeAgentDependencies.IsPresent.ToString().ToLowerInvariant())",
      '--parameters', "deployFabricCapacity=$($IncludeFabricCapacity.IsPresent.ToString().ToLowerInvariant())",
      '--parameters', "deployFoundryModel=$($IncludeFoundryModel.IsPresent.ToString().ToLowerInvariant())",
      '--parameters', "deployFoundryEmbedding=$($IncludeFoundryEmbedding.IsPresent.ToString().ToLowerInvariant())",
      '--parameters', "enableLaptopIpAllowlist=$($IncludeClientIpAllowlist.IsPresent.ToString().ToLowerInvariant())",
      '--parameters', "laptopPublicIpAddress=$ClientIpAddress",
      '--parameters', "enableDemoPublicAccess=$($EnableDemoPublicAccess.ToString().ToLowerInvariant())",
      '--parameters', "deployPurview=$($IncludePurview.IsPresent.ToString().ToLowerInvariant())",
      '--parameters', "fabricCapacityAdminMember=$FabricCapacityAdminMember"
    )
    Invoke-CheckedCommand -Command $azPath -Arguments $parameters

    if ($Apply) {
      $parameters[2] = 'create'
      $parameters[4] = 'fabric-ai-deploy'
      Invoke-CheckedCommand -Command $azPath -Arguments $parameters
    }
  }
  else {
    $terraform = Get-Command terraform -ErrorAction SilentlyContinue
    if (-not $terraform) {
      $terraformRoot = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages'
      $terraformPath = Get-ChildItem -LiteralPath $terraformRoot -Filter terraform.exe -File -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
      if ($terraformPath) {
        $terraformCommand = $terraformPath.FullName
      }
      else {
        throw 'Terraform was not found. Install Terraform and open a new PowerShell session.'
      }
    }
    else {
      $terraformCommand = $terraform.Source
    }

    $repositoryRoot = Split-Path $PSScriptRoot -Parent
    $workingDirectory = Join-Path $repositoryRoot 'terraform-infrastructure\src'
    Push-Location $workingDirectory
    try {
      $stateDirectory = Join-Path $env:LOCALAPPDATA 'TerraformState\Azure-OnSite-Fabric-AI'
      $statePath = Join-Path $stateDirectory 'terraform.tfstate'
      New-Item -ItemType Directory -Path $stateDirectory -Force | Out-Null

      Invoke-CheckedCommand -Command $terraformCommand -Arguments @(
        'init', '-input=false', '-migrate-state', '-force-copy',
        "-backend-config=path=$statePath"
      )

      $planPath = Join-Path $workingDirectory 'deployment.tfplan'
      $capacityFallbackApplied = $false
      $fabricCapacityLocationForPlan = 'eastus'

      if ($IncludeFabricCapacity.IsPresent) {
        $liveCapacityJson = & $azPath resource list `
          --resource-group $ResourceGroupName `
          --resource-type Microsoft.Fabric/capacities `
          --subscription $SubscriptionId `
          --query '[].{location:location,sku:sku.name}' `
          --output json

        if ($LASTEXITCODE -ne 0) {
          $liveCapacityJson = '[]'
        }

        $liveCapacityMatches = @($liveCapacityJson | ConvertFrom-Json | Where-Object {
          $skuProperty = $_.PSObject.Properties['sku']
          $skuValue = if ($skuProperty) { [string]$skuProperty.Value } else { '' }
          $skuValue.ToUpperInvariant() -eq $FabricCapacitySku.ToUpperInvariant()
        })

        if ($liveCapacityMatches.Count -gt 0) {
          $liveLocationDisplay = ([string]$liveCapacityMatches[0].location).Trim()
          $normalizedLiveLocation = switch ($liveLocationDisplay.ToLowerInvariant()) {
            'east us' { 'eastus' }
            'east us 2' { 'eastus2' }
            'central us' { 'centralus' }
            'west us 2' { 'westus2' }
            'west us 3' { 'westus3' }
            default { $liveLocationDisplay.ToLowerInvariant().Replace(' ', '') }
          }
          $fabricCapacityLocationForPlan = $normalizedLiveLocation
        }

        if (-not [string]::IsNullOrWhiteSpace($FabricCapacityLocation)) {
          $explicitLocation = $FabricCapacityLocation.Trim().ToLowerInvariant()
          $fabricCapacityLocationForPlan = switch ($explicitLocation) {
            'east us' { 'eastus' }
            'east us 2' { 'eastus2' }
            'central us' { 'centralus' }
            'west us 2' { 'westus2' }
            'west us 3' { 'westus3' }
            default { $explicitLocation.Replace(' ', '') }
          }
        }

        if ($Apply -and $liveCapacityMatches.Count -eq 0) {
          $candidateLocations = @($FabricCapacityLocations)
          if (-not [string]::IsNullOrWhiteSpace($FabricCapacityLocation)) {
            $candidateLocations = @($FabricCapacityLocation)
          }

          foreach ($candidateLocation in $candidateLocations) {
            if ([string]::IsNullOrWhiteSpace($candidateLocation)) {
              continue
            }

            Write-Output "Trying Microsoft Fabric $FabricCapacitySku in region '$candidateLocation'..."
            $candidatePlanArguments = @(
              'plan', '-input=false', "-out=$planPath",
              "-var=subscription_id=$SubscriptionId",
              "-var=resource_group_name=$ResourceGroupName",
              "-var=location=$Location",
              "-var=agent_search_location=$AgentSearchLocation",
              "-var=vnet_address_prefix=$VnetAddressPrefix",
              "-var=agent_subnet_prefix=$AgentSubnetPrefix",
              "-var=private_endpoint_subnet_prefix=$PrivateEndpointSubnetPrefix",
              "-var=deploy_agent_dependencies=$($IncludeAgentDependencies.IsPresent.ToString().ToLowerInvariant())",
              '-var=deploy_fabric_capacity=true',
              "-var=deploy_fabric_workspace=$($IncludeFabricWorkspace.IsPresent.ToString().ToLowerInvariant())",
              "-var=deploy_foundry_model=$($IncludeFoundryModel.IsPresent.ToString().ToLowerInvariant())",
              "-var=deploy_foundry_embedding=$($IncludeFoundryEmbedding.IsPresent.ToString().ToLowerInvariant())",
              "-var=enable_laptop_ip_allowlist=$($IncludeClientIpAllowlist.IsPresent.ToString().ToLowerInvariant())",
              "-var=laptop_public_ip_address=$ClientIpAddress",
              "-var=enable_demo_public_access=$($EnableDemoPublicAccess.ToString().ToLowerInvariant())",
              "-var=deploy_purview=$($IncludePurview.IsPresent.ToString().ToLowerInvariant())",
              "-var=fabric_capacity_location=$candidateLocation",
              "-var=fabric_capacity_sku=$FabricCapacitySku",
              "-var=fabric_workspace_name=$FabricWorkspaceName"
            )

            if (-not [string]::IsNullOrWhiteSpace($FabricCapacityAdminMember)) {
              $fabricCapacityVarsPath = Join-Path $stateDirectory 'fabric-capacity-admin.tfvars.json'
              [IO.File]::WriteAllText(
                $fabricCapacityVarsPath,
                (ConvertTo-Json @{ fabric_capacity_admin_members = @($FabricCapacityAdminMember) } -Compress),
                (New-Object System.Text.UTF8Encoding($false))
              )
              $candidatePlanArguments += "-var-file=$fabricCapacityVarsPath"
            }

            & $terraformCommand @candidatePlanArguments
            if ($LASTEXITCODE -eq 0) {
              & $terraformCommand apply '-input=false' '-auto-approve' $planPath
              $applyExitCode = $LASTEXITCODE
              $createdCapacity = & $azPath resource list `
                --resource-group $ResourceGroupName `
                --resource-type Microsoft.Fabric/capacities `
                --subscription $SubscriptionId `
                --query '[].location' `
                --output tsv
              if ($applyExitCode -eq 0 -or $createdCapacity) {
                $fabricCapacityLocationForPlan = $candidateLocation
                $capacityFallbackApplied = $true
                Write-Output "Microsoft Fabric $FabricCapacitySku is available in region '$candidateLocation'."
                break
              }
            }
          }

          if (-not $capacityFallbackApplied) {
            throw "Microsoft Fabric $FabricCapacitySku could not be created in the configured fallback regions. Verify regional quota, SKU support, and tenant eligibility, then retry with -FabricCapacityLocation and -FabricCapacitySku."
          }
        }
      }

      $planArguments = @(
        'plan', '-input=false', "-out=$planPath",
        "-var=subscription_id=$SubscriptionId",
        "-var=resource_group_name=$ResourceGroupName",
        "-var=location=$Location",
        "-var=agent_search_location=$AgentSearchLocation",
        "-var=vnet_address_prefix=$VnetAddressPrefix",
        "-var=agent_subnet_prefix=$AgentSubnetPrefix",
        "-var=private_endpoint_subnet_prefix=$PrivateEndpointSubnetPrefix",
        "-var=deploy_agent_dependencies=$($IncludeAgentDependencies.IsPresent.ToString().ToLowerInvariant())",
        "-var=deploy_fabric_capacity=$($IncludeFabricCapacity.IsPresent.ToString().ToLowerInvariant())",
        "-var=deploy_fabric_workspace=$($IncludeFabricWorkspace.IsPresent.ToString().ToLowerInvariant())",
        "-var=deploy_foundry_model=$($IncludeFoundryModel.IsPresent.ToString().ToLowerInvariant())",
        "-var=deploy_foundry_embedding=$($IncludeFoundryEmbedding.IsPresent.ToString().ToLowerInvariant())",
        "-var=enable_laptop_ip_allowlist=$($IncludeClientIpAllowlist.IsPresent.ToString().ToLowerInvariant())",
        "-var=laptop_public_ip_address=$ClientIpAddress",
        "-var=enable_demo_public_access=$($EnableDemoPublicAccess.ToString().ToLowerInvariant())",
        "-var=deploy_purview=$($IncludePurview.IsPresent.ToString().ToLowerInvariant())",
        "-var=fabric_capacity_location=$fabricCapacityLocationForPlan",
        "-var=fabric_capacity_sku=$FabricCapacitySku",
        "-var=fabric_workspace_name=$FabricWorkspaceName"
      )
      if (-not [string]::IsNullOrWhiteSpace($FabricCapacityAdminMember)) {
        $fabricCapacityVarsPath = Join-Path $stateDirectory 'fabric-capacity-admin.tfvars.json'
        [IO.File]::WriteAllText(
          $fabricCapacityVarsPath,
          (ConvertTo-Json @{ fabric_capacity_admin_members = @($FabricCapacityAdminMember) } -Compress),
          (New-Object System.Text.UTF8Encoding($false))
        )
        $planArguments += "-var-file=$fabricCapacityVarsPath"
      }

      Invoke-CheckedCommand -Command $terraformCommand -Arguments $planArguments

      if ($Apply -and -not $capacityFallbackApplied) {
        Invoke-CheckedCommand -Command $terraformCommand -Arguments @('apply', '-input=false', '-auto-approve', $planPath)
      }

      if (Test-Path -LiteralPath $planPath) {
        Remove-Item -LiteralPath $planPath -Force
      }
    }
    finally {
      if (Test-Path -LiteralPath (Join-Path $stateDirectory 'fabric-capacity-admin.tfvars.json')) {
        Remove-Item -LiteralPath (Join-Path $stateDirectory 'fabric-capacity-admin.tfvars.json') -Force
      }
      Pop-Location
    }
  }

  if ($Apply -and $IncludeFoundryAgent.IsPresent) {
    & (Join-Path $PSScriptRoot 'create-foundry-agent.ps1') `
      -SubscriptionId $SubscriptionId `
      -ResourceGroupName $ResourceGroupName
  }

  if ($Apply -and $IncludeFabricDemo.IsPresent) {
    & (Join-Path $PSScriptRoot 'create-fabric-demo.ps1') `
      -SubscriptionId $SubscriptionId `
      -WorkspaceName $(if ([string]::IsNullOrWhiteSpace($FabricWorkspaceName)) { 'Fabric AI Demo' } else { $FabricWorkspaceName })
  }

  if ($Apply -and $IncludeClientIpAllowlist.IsPresent) {
    $allowListArguments = @{
      SubscriptionId = $SubscriptionId
      ResourceGroupName = $ResourceGroupName
    }
    if (-not [string]::IsNullOrWhiteSpace($ClientIpAddress)) {
      $allowListArguments.ClientIpAddress = $ClientIpAddress
    }
    & (Join-Path $PSScriptRoot 'configure-laptop-ip.ps1') @allowListArguments
  }

  if (-not $Apply) {
    Write-Output 'Preview only: no Foundry resources were created. Review the plan, then re-run with -Apply to deploy.'
  }
}
finally {
  Pop-Location
}
