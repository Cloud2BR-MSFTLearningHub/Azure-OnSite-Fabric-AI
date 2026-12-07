targetScope = 'resourceGroup'

@description('Azure region for the Foundry account and network.')
param location string = resourceGroup().location

@description('Address space for the new virtual network. Confirm it does not overlap connected networks.')
param vnetAddressPrefix string = '10.80.0.0/16'

@description('Subnet for optional Foundry agent network injection; minimum /27.')
param agentSubnetPrefix string = '10.80.0.0/24'

@description('Subnet for the Foundry private endpoint.')
param privateEndpointSubnetPrefix string = '10.80.1.0/24'

var suffix = uniqueString(subscription().id, resourceGroup().id)
var foundryName = 'fa-${suffix}'
var projectName = 'fabric-ai-${suffix}'
var vnetName = 'vnet-foundry-${suffix}'
var privateEndpointName = 'pe-foundry-${suffix}'
var privateDnsZoneNames = [
  'privatelink.cognitiveservices.azure.com'
  'privatelink.openai.azure.com'
  'privatelink.services.ai.azure.com'
]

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
    publicNetworkAccess: 'Disabled'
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

output foundryAccountId string = foundry.id
output foundryAccountName string = foundry.name
output foundryProjectId string = project.id
output virtualNetworkId string = vnet.id
output agentRuntimeSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, 'agent-runtime')
output privateEndpointId string = privateEndpoint.id
