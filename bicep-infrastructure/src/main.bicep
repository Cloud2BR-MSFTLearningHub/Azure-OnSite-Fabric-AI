targetScope = 'resourceGroup'

@description('Azure region for the Foundry account and network.')
param location string = resourceGroup().location

@description('Address space for the new virtual network. Confirm it does not overlap connected networks.')
param vnetAddressPrefix string = '10.80.0.0/16'

@description('Subnet for optional Foundry agent network injection; minimum /27.')
param agentSubnetPrefix string = '10.80.0.0/24'

@description('Subnet for the Foundry private endpoint.')
param privateEndpointSubnetPrefix string = '10.80.1.0/24'

@description('Deploy customer-managed Storage, Search, Cosmos DB, Key Vault, and private endpoints. These resources can incur recurring charges.')
param deployAgentDependencies bool = false

@description('Azure region for optional Azure AI Search; may differ from the Foundry network region.')
param agentSearchLocation string = 'eastus'

@description('Fabric capacity region; choose a region with available Fabric capacity quota and tenant support.')
param fabricCapacityLocation string = 'centralus'

@description('Deploy an optional Microsoft Fabric capacity. This incurs Fabric capacity charges.')
param deployFabricCapacity bool = false

@description('Microsoft Fabric capacity SKU, for example F2, F4, F8, F16, F32, F64, or another supported F SKU.')
param fabricCapacitySku string = 'F16'

@description('Entra user or service-principal object ID that administers the Fabric capacity.')
param fabricCapacityAdminMember string = ''

@description('Deploy the optional demo Foundry GPT-6 Luna model deployment.')
param deployFoundryModel bool = false

@description('Foundry model deployment name.')
param foundryModelDeploymentName string = 'gpt6luna-demo'

@description('Foundry model name.')
param foundryModelName string = 'gpt-6-luna'

@description('Foundry model version.')
param foundryModelVersion string = '2026-09-22'

@description('Foundry model deployment SKU.')
param foundryModelSku string = 'GlobalStandard'

@description('Foundry model deployment capacity units.')
param foundryModelCapacity int = 1

@description('Deploy the live text-embedding-3-large serverless deployment.')
param deployFoundryEmbedding bool = false

@description('Foundry embedding deployment name.')
param foundryEmbeddingDeploymentName string = 'text-embedding-3-large'

@description('Foundry embedding model name.')
param foundryEmbeddingModelName string = 'text-embedding-3-large'

@description('Foundry embedding model version.')
param foundryEmbeddingModelVersion string = '1'

@description('Deploy an optional Microsoft Purview account for governance handoff.')
param deployPurview bool = false

@description('Enable supported public-network resource firewalls for the laptop used by the deployment.')
param enableLaptopIpAllowlist bool = false

@description('Public IPv4 address of the laptop used by the deployment.')
param laptopPublicIpAddress string = ''

@description('Enable public network access for the simple demo profile. Set false for private-only services.')
param enableDemoPublicAccess bool = true

@description('Microsoft Purview account name. A default name is generated if left empty.')
param purviewAccountName string = ''

var suffix = uniqueString(subscription().id, resourceGroup().id)
var agentDependencySuffix = substring(replace(guid(subscription().id, resourceGroup().id, 'agent-dependencies'), '-', ''), 0, 20)
var foundryName = 'fa-${suffix}'
var projectName = 'fabric-ai-${suffix}'
var vnetName = 'vnet-foundry-${suffix}'
var privateEndpointName = 'pe-foundry-${suffix}'
var storageName = 'st${agentDependencySuffix}'
var searchName = 'search-${agentDependencySuffix}'
var cosmosName = 'cosmos-${agentDependencySuffix}'
var keyVaultName = 'kv-${agentDependencySuffix}'
var fabricCapacityName = 'fabric${suffix}'
var purviewName = empty(purviewAccountName) ? 'pv-${suffix}' : purviewAccountName
var privateDnsZoneNames = [
  'privatelink.cognitiveservices.azure.com'
  'privatelink.openai.azure.com'
  'privatelink.services.ai.azure.com'
]
var agentDependencyDnsZoneNames = [
  'privatelink.blob.${environment().suffixes.storage}'
  'privatelink.search.windows.net'
  'privatelink.documents.azure.com'
  'privatelink.vaultcore.azure.net'
]
var effectiveFabricCapacityAdminMembers = empty(fabricCapacityAdminMember) ? [deployer().objectId] : [fabricCapacityAdminMember]

resource fabricCapacity 'Microsoft.Fabric/capacities@2025-01-15-preview' = if (deployFabricCapacity) {
  name: fabricCapacityName
  location: fabricCapacityLocation
  sku: {
    name: fabricCapacitySku
    tier: 'Fabric'
  }
  properties: {
    administration: {
      members: effectiveFabricCapacityAdminMembers
    }
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: vnetName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        vnetAddressPrefix
      ]
    }
    subnets: [
      {
        name: 'agent-runtime'
        properties: {
          addressPrefix: agentSubnetPrefix
          delegations: [
            {
              name: 'foundry-agent-environment'
              properties: {
                serviceName: 'Microsoft.App/environments'
              }
            }
          ]
        }
      }
      {
        name: 'private-endpoints'
        properties: {
          addressPrefix: privateEndpointSubnetPrefix
          privateEndpointNetworkPolicies: 'Disabled'
        }
      }
    ]
  }
}

resource foundry 'Microsoft.CognitiveServices/accounts@2025-06-01' = {
  name: foundryName
  location: location
  kind: 'AIServices'
  sku: {
    name: 'S0'
  }
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    allowProjectManagement: true
    customSubDomainName: foundryName
    disableLocalAuth: true
    publicNetworkAccess: enableDemoPublicAccess || enableLaptopIpAllowlist ? 'Enabled' : 'Disabled'
    networkAcls: enableDemoPublicAccess ? {
      defaultAction: 'Allow'
      ipRules: []
    } : (enableLaptopIpAllowlist ? {
      defaultAction: 'Deny'
      ipRules: [
        {
          value: laptopPublicIpAddress
        }
      ]
    } : null)
  }
}

resource foundryModel 'Microsoft.CognitiveServices/accounts/deployments@2024-10-01' = if (deployFoundryModel) {
  parent: foundry
  name: foundryModelDeploymentName
  sku: {
    name: foundryModelSku
    capacity: foundryModelCapacity
  }
  properties: {
    model: {
      format: 'OpenAI'
      name: foundryModelName
      version: foundryModelVersion
    }
  }
}

resource foundryEmbedding 'Microsoft.CognitiveServices/accounts/deployments@2024-10-01' = if (deployFoundryEmbedding) {
  parent: foundry
  name: foundryEmbeddingDeploymentName
  sku: {
    name: 'Standard'
    capacity: 1
  }
  properties: {
    model: {
      format: 'OpenAI'
      name: foundryEmbeddingModelName
      version: foundryEmbeddingModelVersion
    }
  }
}

resource purviewAccount 'Microsoft.Purview/accounts@2021-12-01' = if (deployPurview) {
  name: purviewName
  location: location
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    publicNetworkAccess: enableDemoPublicAccess ? 'Enabled' : 'Disabled'
  }
}

resource project 'Microsoft.CognitiveServices/accounts/projects@2026-07-01' = {
  parent: foundry
  name: projectName
  location: location
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    displayName: 'Fabric AI project'
    description: 'Private Foundry project foundation for Fabric and agent integration.'
  }
}

resource privateDnsZones 'Microsoft.Network/privateDnsZones@2020-06-01' = [for zoneName in privateDnsZoneNames: {
  name: zoneName
  location: 'global'
}]

resource privateDnsLinks 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = [for (zoneName, index) in privateDnsZoneNames: {
  parent: privateDnsZones[index]
  name: 'link-${suffix}'
  location: 'global'
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: vnet.id
    }
  }
}]

resource privateEndpoint 'Microsoft.Network/privateEndpoints@2024-05-01' = {
  name: privateEndpointName
  location: location
  dependsOn: [
    vnet
  ]
  properties: {
    subnet: {
      id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, 'private-endpoints')
    }
    privateLinkServiceConnections: [
      {
        name: 'foundry-account'
        properties: {
          privateLinkServiceId: foundry.id
          groupIds: [
            'account'
          ]
        }
      }
    ]
  }
}

resource privateEndpointDnsGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-05-01' = {
  parent: privateEndpoint
  name: 'foundry-dns'
  properties: {
    privateDnsZoneConfigs: [for (zoneName, index) in privateDnsZoneNames: {
      name: replace(zoneName, '.', '-')
      properties: {
        privateDnsZoneId: privateDnsZones[index].id
      }
    }]
  }
}

resource agentDependencyDnsZones 'Microsoft.Network/privateDnsZones@2020-06-01' = [for zoneName in agentDependencyDnsZoneNames: if (deployAgentDependencies) {
  name: zoneName
  location: 'global'
}]

resource agentDependencyDnsLinks 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = [for (zoneName, index) in agentDependencyDnsZoneNames: if (deployAgentDependencies) {
  parent: agentDependencyDnsZones[index]
  name: 'link-${suffix}'
  location: 'global'
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: vnet.id
    }
  }
}]

resource agentStorage 'Microsoft.Storage/storageAccounts@2023-05-01' = if (deployAgentDependencies) {
  name: storageName
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
  properties: {
    accessTier: 'Hot'
    allowBlobPublicAccess: false
    allowCrossTenantReplication: false
    allowSharedKeyAccess: false
    defaultToOAuthAuthentication: true
    minimumTlsVersion: 'TLS1_2'
    publicNetworkAccess: enableDemoPublicAccess || enableLaptopIpAllowlist ? 'Enabled' : 'Disabled'
    supportsHttpsTrafficOnly: true
    networkAcls: {
      bypass: enableDemoPublicAccess || enableLaptopIpAllowlist ? 'AzureServices' : 'None'
      defaultAction: enableDemoPublicAccess ? 'Allow' : 'Deny'
      ipRules: enableLaptopIpAllowlist && !enableDemoPublicAccess ? [
        {
          value: laptopPublicIpAddress
          action: 'Allow'
        }
      ] : []
      virtualNetworkRules: []
    }
  }
}

resource agentSearch 'Microsoft.Search/searchServices@2023-11-01' = if (deployAgentDependencies) {
  name: searchName
  location: agentSearchLocation
  sku: {
    name: 'basic'
  }
  properties: {
    hostingMode: 'default'
    partitionCount: 1
    replicaCount: 1
    publicNetworkAccess: enableDemoPublicAccess || enableLaptopIpAllowlist ? 'enabled' : 'disabled'
    disableLocalAuth: true
    networkRuleSet: enableLaptopIpAllowlist && !enableDemoPublicAccess ? {
      ipRules: [
        {
          value: laptopPublicIpAddress
        }
      ]
    } : null
  }
}

resource agentCosmos 'Microsoft.DocumentDB/databaseAccounts@2024-05-15' = if (deployAgentDependencies) {
  name: cosmosName
  location: location
  kind: 'GlobalDocumentDB'
  properties: {
    databaseAccountOfferType: 'Standard'
    locations: [
      {
        locationName: location
        failoverPriority: 0
        isZoneRedundant: false
      }
    ]
    consistencyPolicy: {
      defaultConsistencyLevel: 'Session'
    }
    capabilities: [
      {
        name: 'EnableServerless'
      }
    ]
    publicNetworkAccess: enableDemoPublicAccess || enableLaptopIpAllowlist ? 'Enabled' : 'Disabled'
    ipRules: enableLaptopIpAllowlist && !enableDemoPublicAccess ? [
      {
        ipAddressOrRange: laptopPublicIpAddress
      }
    ] : []
    disableLocalAuth: true
    enableAutomaticFailover: false
  }
}

resource agentKeyVault 'Microsoft.KeyVault/vaults@2023-07-01' = if (deployAgentDependencies) {
  name: keyVaultName
  location: location
  properties: {
    tenantId: subscription().tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    enableRbacAuthorization: true
    enablePurgeProtection: true
    softDeleteRetentionInDays: 90
    publicNetworkAccess: enableDemoPublicAccess || enableLaptopIpAllowlist ? 'Enabled' : 'Disabled'
    networkAcls: {
      bypass: enableDemoPublicAccess || enableLaptopIpAllowlist ? 'AzureServices' : 'None'
      defaultAction: enableDemoPublicAccess ? 'Allow' : 'Deny'
      ipRules: enableLaptopIpAllowlist && !enableDemoPublicAccess ? [
        {
          value: laptopPublicIpAddress
        }
      ] : []
      virtualNetworkRules: []
    }
  }
}

resource storagePrivateEndpoint 'Microsoft.Network/privateEndpoints@2024-05-01' = if (deployAgentDependencies) {
  name: 'pe-storage-${suffix}'
  location: location
  properties: {
    subnet: {
      id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, 'private-endpoints')
    }
    privateLinkServiceConnections: [
      {
        name: 'storage-blob'
        properties: {
          privateLinkServiceId: agentStorage.id
          groupIds: [
            'blob'
          ]
        }
      }
    ]
  }
}

resource storagePrivateDnsGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-05-01' = if (deployAgentDependencies) {
  parent: storagePrivateEndpoint
  name: 'blob-dns'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'blob'
        properties: {
          privateDnsZoneId: agentDependencyDnsZones[0].id
        }
      }
    ]
  }
}

resource searchPrivateEndpoint 'Microsoft.Network/privateEndpoints@2024-05-01' = if (deployAgentDependencies) {
  name: 'pe-search-${suffix}'
  location: location
  properties: {
    subnet: {
      id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, 'private-endpoints')
    }
    privateLinkServiceConnections: [
      {
        name: 'search-service'
        properties: {
          privateLinkServiceId: agentSearch.id
          groupIds: [
            'searchService'
          ]
        }
      }
    ]
  }
}

resource searchPrivateDnsGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-05-01' = if (deployAgentDependencies) {
  parent: searchPrivateEndpoint
  name: 'search-dns'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'search'
        properties: {
          privateDnsZoneId: agentDependencyDnsZones[1].id
        }
      }
    ]
  }
}

resource cosmosPrivateEndpoint 'Microsoft.Network/privateEndpoints@2024-05-01' = if (deployAgentDependencies) {
  name: 'pe-cosmos-${suffix}'
  location: location
  properties: {
    subnet: {
      id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, 'private-endpoints')
    }
    privateLinkServiceConnections: [
      {
        name: 'cosmos-nosql'
        properties: {
          privateLinkServiceId: agentCosmos.id
          groupIds: [
            'Sql'
          ]
        }
      }
    ]
  }
}

resource cosmosPrivateDnsGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-05-01' = if (deployAgentDependencies) {
  parent: cosmosPrivateEndpoint
  name: 'cosmos-dns'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'cosmos'
        properties: {
          privateDnsZoneId: agentDependencyDnsZones[2].id
        }
      }
    ]
  }
}

resource keyVaultPrivateEndpoint 'Microsoft.Network/privateEndpoints@2024-05-01' = if (deployAgentDependencies) {
  name: 'pe-keyvault-${suffix}'
  location: location
  properties: {
    subnet: {
      id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, 'private-endpoints')
    }
    privateLinkServiceConnections: [
      {
        name: 'key-vault'
        properties: {
          privateLinkServiceId: agentKeyVault.id
          groupIds: [
            'vault'
          ]
        }
      }
    ]
  }
}

resource keyVaultPrivateDnsGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-05-01' = if (deployAgentDependencies) {
  parent: keyVaultPrivateEndpoint
  name: 'keyvault-dns'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'vault'
        properties: {
          privateDnsZoneId: agentDependencyDnsZones[3].id
        }
      }
    ]
  }
}

output foundryAccountId string = foundry.id
output foundryAccountName string = foundry.name
output foundryProjectId string = project.id
output virtualNetworkId string = vnet.id
output agentRuntimeSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, 'agent-runtime')
output privateEndpointId string = privateEndpoint.id
output agentDependenciesEnabled bool = deployAgentDependencies
