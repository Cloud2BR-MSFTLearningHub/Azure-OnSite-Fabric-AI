param(
  [Parameter(Mandatory)]
  [string] $SubscriptionId,

  [Parameter(Mandatory)]
  [string] $ResourceGroupName,

  [string] $FoundryAccountName = 'fa-4de67ff8b9f58',
  [string] $FoundryProjectName = 'fabric-ai-4de67ff8b9f58',
  [string] $AgentName = 'FabricAIMedallionDemo',
  [string] $ModelDeploymentName = 'gpt6luna-demo'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$azPath = 'C:\Program Files\Microsoft SDKs\Azure\CLI2\wbin\az.cmd'
$accountId = & $azPath account show --subscription $SubscriptionId --query id --output tsv
if ($LASTEXITCODE -ne 0 -or $accountId -ne $SubscriptionId) {
  throw 'Azure CLI authentication or subscription access failed.'
}

$accountIdResource = "/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroupName/providers/Microsoft.CognitiveServices/accounts/$FoundryAccountName"
$projectEndpoint = "https://$FoundryAccountName.services.ai.azure.com/api/projects/$FoundryProjectName"

try {
  & $azPath resource update --ids $accountIdResource --set properties.publicNetworkAccess=Enabled --output none
  if ($LASTEXITCODE -ne 0) {
    throw 'Unable to temporarily enable Foundry public network access.'
  }
  Start-Sleep -Seconds 30

  $token = & $azPath account get-access-token --scope https://ai.azure.com/.default --query accessToken --output tsv
  if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($token)) {
    throw 'Unable to obtain a Foundry project access token.'
  }

  $headers = @{
    Authorization = "Bearer $token"
    'Content-Type' = 'application/json'
  }

  $getUri = "$projectEndpoint/agents/${AgentName}?api-version=v1"
  $agent = $null
  try {
    $agent = Invoke-RestMethod -Uri $getUri -Headers $headers -Method Get -TimeoutSec 120
  }
  catch {
    $agent = $null
  }

  $currentModel = $null
  if ($agent -and $agent.versions -and $agent.versions.latest -and $agent.versions.latest.definition) {
    $currentModel = $agent.versions.latest.definition.model
  }
  if ($currentModel -and $currentModel -ne $ModelDeploymentName) {
    Write-Host "Replacing agent version model '$currentModel' with '$ModelDeploymentName'."
    try {
      Invoke-RestMethod -Uri $getUri -Headers $headers -Method Delete -TimeoutSec 120
      $agent = $null
    }
    catch {
      throw "Unable to replace agent '$AgentName' from model '$currentModel' to '$ModelDeploymentName': $($_.Exception.Message)"
    }
  }

  if (-not $agent) {
    $body = @{
      name = $AgentName
      definition = @{
        kind = 'prompt'
        model = $ModelDeploymentName
        instructions = 'You are a read-only Fabric and Microsoft Foundry demo assistant. Explain the live medallion architecture, Direct Lake semantic model, published Fabric Data Agent, Purview governance, and model deployment. Never claim that a Power BI report, ontology, Purview DLP policy, Copilot Studio agent, or Foundry tool/agent publication is live unless explicitly listed in the current workspace context.'
      }
    } | ConvertTo-Json -Compress -Depth 8
    $agent = Invoke-RestMethod -Uri "$projectEndpoint/agents?api-version=v1" -Headers $headers -Method Post -Body $body -TimeoutSec 120
  }

  $testBody = @{
    input = 'Explain the Fabric AI demo in three short bullets: data foundation, semantic model and data agent, governance.'
  } | ConvertTo-Json -Compress
  $testUri = "$projectEndpoint/agents/${AgentName}/endpoint/protocols/openai/responses?api-version=v1"
  $testResult = Invoke-RestMethod -Uri $testUri -Headers $headers -Method Post -Body $testBody -TimeoutSec 120
  $outputText = ($testResult.output | Where-Object { $_.type -eq 'message' } | ForEach-Object { $_.content | Where-Object { $_.type -eq 'output_text' } | ForEach-Object { $_.text } }) -join "`n"

  Write-Host "Agent: $($agent.name)"
  Write-Host "Agent ID: $($agent.id)"
  Write-Host "Model: $($agent.versions.latest.definition.model)"
  if (-not [string]::IsNullOrWhiteSpace($outputText)) {
    Write-Host "Test response: $outputText"
  }
}
finally {
  & $azPath resource update --ids $accountIdResource --set properties.publicNetworkAccess=Enabled --output none
  if ($LASTEXITCODE -ne 0) {
    throw 'Agent deployment completed but Foundry public network access could not be restored to enabled.'
  }
  Write-Host 'Foundry public network access restored to Enabled for the demo profile.'
}
