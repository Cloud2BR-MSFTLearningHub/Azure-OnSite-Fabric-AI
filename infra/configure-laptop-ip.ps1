[CmdletBinding()]
param(
  [Parameter(Mandatory)]
  [string] $SubscriptionId,

  [Parameter(Mandatory)]
  [string] $ResourceGroupName,

  [string] $ClientIpAddress
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if ([string]::IsNullOrWhiteSpace($ClientIpAddress)) {
  try {
    $ClientIpAddress = (Invoke-RestMethod -Uri 'https://api.ipify.org' -UseBasicParsing).Trim()
  }
  catch {
    throw "Unable to detect the active public IPv4 address. Pass -ClientIpAddress explicitly."
  }
}

$octets = $ClientIpAddress.Split('.')
if ($octets.Count -ne 4 -or $octets.Where({ $_ -notmatch '^\d{1,3}$' -or [int]$_ -gt 255 }).Count -ne 0) {
  throw "Invalid IPv4 address '$ClientIpAddress'."
}

$azCommand = Get-Command az -ErrorAction SilentlyContinue
if ($azCommand) {
  $azPath = $azCommand.Source
}
else {
  $azPath = Join-Path $env:ProgramFiles 'Microsoft SDKs\Azure\CLI2\wbin\az.cmd'
  if (-not (Test-Path -LiteralPath $azPath)) {
    throw 'Azure CLI was not found.'
  }
}

& $azPath account set --subscription $SubscriptionId
if ($LASTEXITCODE -ne 0) {
  throw 'Unable to select the deployment subscription.'
}

function Invoke-ArmPatch {
  param(
    [Parameter(Mandatory)][string] $ResourceId,
    [Parameter(Mandatory)][string] $ApiVersion,
    [Parameter(Mandatory)][hashtable] $Properties
  )

  $body = @{ properties = $Properties } | ConvertTo-Json -Depth 12 -Compress
  $bodyPath = [System.IO.Path]::GetTempFileName()
  try {
    [System.IO.File]::WriteAllText($bodyPath, $body, [System.Text.UTF8Encoding]::new($false))
    for ($attempt = 1; $attempt -le 3; $attempt++) {
      & $azPath rest --method patch --uri "${ResourceId}?api-version=$ApiVersion" --headers 'Content-Type=application/json' --body "@$bodyPath" --output none
      if ($LASTEXITCODE -eq 0) {
        return
      }
      if ($attempt -lt 3) {
        Start-Sleep -Seconds 30
      }
    }
    throw "Azure resource update failed after retries for '$ResourceId'."
  }
  finally {
    Remove-Item -LiteralPath $bodyPath -Force -ErrorAction SilentlyContinue
  }
}

$resources = & $azPath resource list --resource-group $ResourceGroupName --subscription $SubscriptionId --output json | ConvertFrom-Json
if ($LASTEXITCODE -ne 0) {
  throw 'Unable to list deployed Azure resources.'
}

$updated = [System.Collections.Generic.List[string]]::new()

foreach ($resource in $resources) {
  switch -Wildcard ($resource.type) {
    'Microsoft.CognitiveServices/accounts' {
      Invoke-ArmPatch `
        -ResourceId $resource.id `
        -ApiVersion '2025-06-01' `
        -Properties @{
          publicNetworkAccess = 'Enabled'
          networkAcls = @{
            defaultAction = 'Deny'
            ipRules = @(@{ value = $ClientIpAddress })
          }
        }
      $updated.Add("Foundry/Cognitive Services: $($resource.name)")
    }
    'Microsoft.Storage/storageAccounts' {
      & $azPath storage account update `
        --name $resource.name `
        --resource-group $ResourceGroupName `
        --subscription $SubscriptionId `
        --public-network-access Enabled `
        --default-action Deny `
        --bypass AzureServices `
        --output none
      if ($LASTEXITCODE -ne 0) {
        throw "Unable to enable public access for Storage account '$($resource.name)'."
      }
      & $azPath storage account network-rule add `
        --account-name $resource.name `
        --resource-group $ResourceGroupName `
        --subscription $SubscriptionId `
        --ip-address $ClientIpAddress `
        --output none
      if ($LASTEXITCODE -ne 0) {
        throw "Unable to add the laptop IP rule for Storage account '$($resource.name)'."
      }
      $updated.Add("Storage: $($resource.name)")
    }
    'Microsoft.Search/searchServices' {
      Invoke-ArmPatch `
        -ResourceId $resource.id `
        -ApiVersion '2023-11-01' `
        -Properties @{
          publicNetworkAccess = 'Enabled'
          networkRuleSet = @{
            ipRules = @(@{ value = $ClientIpAddress })
          }
        }
      $updated.Add("Azure AI Search: $($resource.name)")
    }
    'Microsoft.DocumentDB/databaseAccounts' {
      try {
        Invoke-ArmPatch `
          -ResourceId $resource.id `
          -ApiVersion '2024-05-15' `
          -Properties @{
            publicNetworkAccess = 'Enabled'
            ipRules = @(@{ ipAddressOrRange = $ClientIpAddress })
          }
        $updated.Add("Cosmos DB: $($resource.name)")
      }
      catch {
        Write-Warning "Cosmos DB '$($resource.name)' remains private because Azure reported an exclusive update lock: $($_.Exception.Message)"
      }
    }
    'Microsoft.KeyVault/vaults' {
      Invoke-ArmPatch `
        -ResourceId $resource.id `
        -ApiVersion '2023-07-01' `
        -Properties @{
          publicNetworkAccess = 'Enabled'
          networkAcls = @{
            bypass = 'AzureServices'
            defaultAction = 'Deny'
            ipRules = @(@{ value = $ClientIpAddress })
            virtualNetworkRules = @()
          }
        }
      $updated.Add("Key Vault: $($resource.name)")
    }
  }
}

Write-Host "Active public IPv4 allowlist address: $ClientIpAddress"
foreach ($item in $updated) {
  Write-Host "Updated: $item"
}
if ($updated.Count -eq 0) {
  Write-Warning 'No supported public-network resource was found in the resource group.'
}
