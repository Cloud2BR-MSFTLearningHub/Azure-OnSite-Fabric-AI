param(
  [string] $SubscriptionId = $env:AZURE_SUBSCRIPTION_ID,
  [string] $WorkspaceName = 'Fabric AI Demo',
  [switch] $RunNotebook
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if ([string]::IsNullOrWhiteSpace($SubscriptionId)) {
  throw 'Set AZURE_SUBSCRIPTION_ID or pass -SubscriptionId.'
}

$azPath = 'C:\Program Files\Microsoft SDKs\Azure\CLI2\wbin\az.cmd'
if (-not (Test-Path -LiteralPath $azPath)) {
  $azCommand = Get-Command az -ErrorAction SilentlyContinue
  if (-not $azCommand) {
    throw 'Azure CLI was not found.'
  }
  $azPath = $azCommand.Source
}

$account = & $azPath account show --subscription $SubscriptionId --output json 2>$null | ConvertFrom-Json
if ($LASTEXITCODE -ne 0) {
  throw 'Azure CLI authentication or subscription access failed.'
}

$token = & $azPath account get-access-token --resource https://api.fabric.microsoft.com --subscription $SubscriptionId --query accessToken --output tsv
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($token)) {
  throw 'Unable to obtain a Fabric REST API token.'
}

$headers = @{
  Authorization = "Bearer $token"
  'Content-Type' = 'application/json'
}

$workspaces = Invoke-RestMethod -Uri 'https://api.fabric.microsoft.com/v1/workspaces' -Headers $headers -Method Get
$workspace = @($workspaces.value | Where-Object { $_.displayName -eq $WorkspaceName } | Select-Object -First 1)
if ($workspace.Count -eq 0) {
  throw "Fabric workspace '$WorkspaceName' was not found. Create and assign the selected Fabric capacity first."
}
$workspaceId = $workspace[0].id
Write-Output "Using workspace '$WorkspaceName' [$workspaceId]."

$items = Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/items" -Headers $headers -Method Get
$itemsByName = @{}
foreach ($item in $items.value) {
  $itemsByName[$item.displayName] = $item
}

function Ensure-CoreItem {
  param(
    [string] $DisplayName,
    [string] $Type,
    [string] $Description
  )
  if ($itemsByName.ContainsKey($DisplayName)) {
    Write-Host "Exists: $DisplayName ($($itemsByName[$DisplayName].type))"
    return $itemsByName[$DisplayName]
  }
  $body = @{ displayName = $DisplayName; type = $Type; description = $Description } | ConvertTo-Json -Compress
  $item = Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/items" -Headers $headers -Method Post -Body $body
  $itemsByName[$DisplayName] = $item
  Write-Host "Created: $DisplayName ($Type)"
  return $item
}

$lakehouses = @(
  @{ Name = 'Bronze'; Description = 'Synthetic raw Bronze medallion data' },
  @{ Name = 'Silver'; Description = 'Validated and standardized Silver medallion data' },
  @{ Name = 'Gold'; Description = 'Curated Gold medallion and ML feature data' }
)

foreach ($lakehouse in $lakehouses) {
  if ($itemsByName.ContainsKey($lakehouse.Name)) {
    Write-Output "Exists: $($lakehouse.Name) (Lakehouse)"
  }
  else {
    $body = @{
      displayName = $lakehouse.Name
      description = $lakehouse.Description
      creationPayload = @{ enableSchemas = $true }
    } | ConvertTo-Json -Compress -Depth 4
    $item = Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/lakehouses" -Headers $headers -Method Post -Body $body
    $itemsByName[$lakehouse.Name] = $item
    Write-Output "Created: $($lakehouse.Name) (Lakehouse)"
  }
}

$environment = Ensure-CoreItem -DisplayName 'Fabric AI Environment' -Type 'Environment' -Description 'Python and Spark environment for the medallion and ML notebook'
$notebook = Ensure-CoreItem -DisplayName 'Fabric AI Medallion ML' -Type 'Notebook' -Description 'Isolation Forest ML notebook for synthetic move exceptions'

if (-not $itemsByName.ContainsKey('MoveExceptionExperiment')) {
  $body = @{ displayName = 'MoveExceptionExperiment'; description = 'Isolation Forest experiment for synthetic move exceptions' } | ConvertTo-Json -Compress
  $experiment = Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/mlExperiments" -Headers $headers -Method Post -Body $body
  $itemsByName['MoveExceptionExperiment'] = $experiment
  Write-Output 'Created: MoveExceptionExperiment (MLExperiment)'
}
else {
  Write-Output 'Exists: MoveExceptionExperiment (MLExperiment)'
}

if (-not $itemsByName.ContainsKey('IsolationForest')) {
  $body = @{ displayName = 'IsolationForest'; description = 'Isolation Forest model for synthetic move exceptions' } | ConvertTo-Json -Compress
  $model = Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/mlModels" -Headers $headers -Method Post -Body $body
  $itemsByName['IsolationForest'] = $model
  Write-Output 'Created: IsolationForest (MLModel)'
}
else {
  Write-Output 'Exists: IsolationForest (MLModel)'
}

$notebookPath = Join-Path (Split-Path $PSScriptRoot -Parent) 'demo\fabric_medallion_ml.ipynb'
$notebookBytes = [IO.File]::ReadAllBytes($notebookPath)
$notebookPayload = [Convert]::ToBase64String($notebookBytes)
$definitionBody = @{
  definition = @{
    format = 'ipynb'
    parts = @(
      @{
        path = 'notebook-content.ipynb'
        payload = $notebookPayload
        payloadType = 'InlineBase64'
      }
    )
  }
} | ConvertTo-Json -Compress -Depth 8

Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/notebooks/$($notebook.id)/updateDefinition?updateMetadata=false" -Headers $headers -Method Post -Body $definitionBody
Write-Output 'Uploaded: Fabric AI Medallion ML notebook definition'

if ($RunNotebook) {
  $runBody = @{
    executionData = @{
      compute = 'Spark'
      computeConfiguration = @{
        highConcurrencyModeOptions = @{ enabled = $false }
      }
    }
  } | ConvertTo-Json -Compress -Depth 8

  $runResponse = Invoke-WebRequest -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/notebooks/$($notebook.id)/jobs/execute/instances?beta=false&jobType=RunNotebook" -Headers $headers -Method Post -Body $runBody
  $jobId = $runResponse.Headers.'x-ms-job-id'
  Write-Output "Started notebook job: $jobId"

  do {
    $retryAfter = 60
    if ($runResponse.Headers.'Retry-After') {
      $retryAfter = [int]$runResponse.Headers.'Retry-After'
    }
    Start-Sleep -Seconds $retryAfter
    $status = Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/items/$($notebook.id)/jobs/instances/$jobId" -Headers $headers -Method Get
  } while ($status.status -in @('NotStarted', 'InProgress', 'Running'))

  Write-Output "Notebook status: $($status.status)"
  if ($status.status -ne 'Completed') {
    throw "Notebook failed: $($status.failureReason)"
  }
}
