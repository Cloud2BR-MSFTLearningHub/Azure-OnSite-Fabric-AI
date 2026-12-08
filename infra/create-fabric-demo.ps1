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

$goldLakehouse = $itemsByName['Gold']
$semanticModels = @($items.value | Where-Object { $_.type -eq 'SemanticModel' })
$semanticModel = $null
if ($semanticModels.Count -gt 0) {
  $semanticModel = $semanticModels[0]
  Write-Host "Exists: $($semanticModel.displayName) (SemanticModel)"
}
else {
  $goldTableUrl = "https://onelake.dfs.fabric.microsoft.com/$workspaceId/$($goldLakehouse.id)/Tables/dbo/goldmovesummary"
  $semanticBody = @{
    displayName = 'FabricAIMedallionSemanticModel'
    description = 'Direct Lake semantic model for the synthetic Gold move-exception data'
    creationPayload = @{ oneLakeTables = @($goldTableUrl) }
  } | ConvertTo-Json -Compress -Depth 8
  $semanticOperation = Invoke-WebRequest -UseBasicParsing -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/semanticModels" -Headers $headers -Method Post -Body $semanticBody
  $operationId = $semanticOperation.Headers.'x-ms-operation-id'
  if ($operationId) {
    do {
      Start-Sleep -Seconds 20
      $operation = Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/operations/$operationId" -Headers $headers -Method Get
    } while ($operation.status -in @('NotStarted', 'Running'))
    if ($operation.status -ne 'Succeeded') {
      Write-Warning "Semantic model provisioning is pending: $($operation.error.message)"
      $items = Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/items" -Headers $headers -Method Get
      $foundSemanticModels = @($items.value | Where-Object { $_.type -eq 'SemanticModel' })
      $semanticModel = if ($foundSemanticModels.Count -gt 0) { $foundSemanticModels[0] } else { $null }
    }
  }
  if (-not $semanticModel) {
    $items = Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/items" -Headers $headers -Method Get
    $foundSemanticModels = @($items.value | Where-Object { $_.type -eq 'SemanticModel' })
    $semanticModel = if ($foundSemanticModels.Count -gt 0) { $foundSemanticModels[0] } else { $null }
  }
  if (-not $semanticModel) {
    Write-Warning 'Semantic model is not yet available; populate the Gold lakehouse table by running the notebook, then rerun this script.'
  }
  else {
    Write-Host "Created: $($semanticModel.displayName) (SemanticModel)"
  }
}

if ($semanticModel) {
$reports = @($items.value | Where-Object { $_.type -eq 'Report' })
$report = $reports | Where-Object { $_.displayName -eq 'Fabric Move Exception Report' } | Select-Object -First 1
if ($report) {
  Write-Host "Exists: $($report.displayName) (Report)"
}
else {
  $reportBody = @{
    displayName = 'Fabric Move Exception Report'
    description = 'Executive Direct Lake report for the synthetic Gold move-exception semantic model'
    creationPayload = @{
      semanticModelReference = @{
        referenceType = 'ById'
        itemId = $semanticModel.id
        workspaceId = $workspaceId
      }
    }
  } | ConvertTo-Json -Compress -Depth 8
  $reportOperation = Invoke-WebRequest -UseBasicParsing -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/reports" -Headers $headers -Method Post -Body $reportBody
  $operationId = $reportOperation.Headers.'x-ms-operation-id'
  if ($operationId) {
    do {
      Start-Sleep -Seconds 20
      $operation = Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/operations/$operationId" -Headers $headers -Method Get
    } while ($operation.status -in @('NotStarted', 'Running'))
    if ($operation.status -ne 'Succeeded') {
      throw "Report provisioning failed: $($operation.error.message)"
    }
  }
  $items = Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/items" -Headers $headers -Method Get
  $report = @($items.value | Where-Object { $_.type -eq 'Report' -and $_.displayName -eq 'Fabric Move Exception Report' } | Select-Object -First 1)[0]
  if (-not $report) {
    throw 'Report provisioning completed but the item was not found.'
  }
  Write-Host "Created: $($report.displayName) (Report)"
}

$dataAgents = @($items.value | Where-Object { $_.type -eq 'DataAgent' })
$dataAgent = $null
if ($dataAgents.Count -gt 0) {
  $dataAgent = $dataAgents[0]
  Write-Host "Exists: $($dataAgent.displayName) (DataAgent)"
}
else {
  $dataAgentBody = @{
    displayName = 'FabricAIMedallionDataAgent'
    description = 'Read-only data agent for the synthetic medallion sales and move-exception demo'
  } | ConvertTo-Json -Compress
  $dataAgent = Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/dataAgents" -Headers $headers -Method Post -Body $dataAgentBody
  Write-Host "Created: $($dataAgent.displayName) (DataAgent)"
}

$dataAgentJson = @{ '$schema' = '2.1.0' } | ConvertTo-Json -Compress
$stageJson = @{
  '$schema' = '1.0.0'
  aiInstructions = 'Answer only from the approved Fabric semantic model and Gold data. State assumptions and filters. Never claim values that are not returned by the data source. Reject denied or ambiguous access.'
} | ConvertTo-Json -Compress -Depth 8
$datasourceJson = @{
  '$schema' = '1.0.0'
  artifactId = $semanticModel.id
  workspaceId = $workspaceId
  displayName = $semanticModel.displayName
  type = 'semantic_model'
  userDescription = 'Synthetic Gold move-exception semantic model'
  elements = @(
    @{
      id = [guid]::NewGuid().ToString()
      is_selected = $true
      display_name = 'goldmovesummary'
      type = 'semantic_model.table'
      data_type = 'table'
      description = 'Synthetic Gold move-exception summary'
    }
  )
} | ConvertTo-Json -Compress -Depth 8
$fewShotsJson = @{
  '$schema' = '1.0.0'
  fewShots = @(
    @{ id = [guid]::NewGuid().ToString(); question = 'How many move records are in the synthetic data?'; query = 'Count move_count in GoldMoveSummary' },
    @{ id = [guid]::NewGuid().ToString(); question = 'Which regions have move exceptions?'; query = 'Group exception_count by region' }
  )
} | ConvertTo-Json -Compress -Depth 8

$parts = @(
  @{ path = 'Files/Config/data_agent.json'; payload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($dataAgentJson)); payloadType = 'InlineBase64' },
  @{ path = 'Files/Config/draft/stage_config.json'; payload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($stageJson)); payloadType = 'InlineBase64' },
  @{ path = 'Files/Config/draft/semantic_model-FabricAIMedallionSemanticModel/datasource.json'; payload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($datasourceJson)); payloadType = 'InlineBase64' },
  @{ path = 'Files/Config/draft/semantic_model-FabricAIMedallionSemanticModel/fewshots.json'; payload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($fewShotsJson)); payloadType = 'InlineBase64' }
)
$definitionBody = @{ definition = @{ parts = $parts } } | ConvertTo-Json -Compress -Depth 12
try {
  Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/dataAgents/$($dataAgent.id)/updateDefinition?updateMetadata=false" -Headers $headers -Method Post -Body $definitionBody
  Write-Host 'Updated: FabricAIMedallionDataAgent definition'
  $publishBody = @{
    publishedDescription = 'Read-only data agent for the synthetic Gold move-exception semantic model'
  } | ConvertTo-Json -Compress
  Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/dataAgents/$($dataAgent.id)/staging/publish" -Headers $headers -Method Post -Body $publishBody
  Write-Host 'Published: FabricAIMedallionDataAgent'
}
catch {
  Write-Host "Data Agent definition update warning: $($_.Exception.Message)"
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

try {
  Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/notebooks/$($notebook.id)/updateDefinition?updateMetadata=false" -Headers $headers -Method Post -Body $definitionBody
  Write-Output 'Uploaded: Fabric AI Medallion ML notebook definition'
}
catch {
  Write-Host "Notebook definition update warning: $($_.Exception.Message)"
}

if ($RunNotebook) {
  $runBody = @{
    executionData = @{
      compute = 'Spark'
      computeConfiguration = @{
        highConcurrencyModeOptions = @{ enabled = $false }
      }
    }
  } | ConvertTo-Json -Compress -Depth 8

  $runResponse = Invoke-WebRequest -UseBasicParsing -Uri "https://api.fabric.microsoft.com/v1/workspaces/$workspaceId/notebooks/$($notebook.id)/jobs/execute/instances?beta=false&jobType=RunNotebook" -Headers $headers -Method Post -Body $runBody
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
