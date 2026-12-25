// SYBTE staging only. No admin user, no public access, no role assignments.
// Requires approved private DNS, VNet, provider registration and Premium cost.
// Before deploy, confirm private-network CI/build agent and role assignment plan.
targetScope = 'resourceGroup'

@description('Approved staging region, matching the staging VNet.')
param location string

@minLength(1)
@description('Full ID of the approved privatelink.azurecr.io DNS zone linked to the staging VNet.')
param acrPrivateDnsZoneId string

param environment 'staging' | 'production'

var environmentCode = environment == 'staging' ? 'stg' : 'prd'
var suffix = uniqueString(resourceGroup().id, 'sybte-${environmentCode}')
var tags = {
  project: 'SYBTE'
  environment: environment
  managedBy: 'Bicep'
}

resource managedIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' existing = {
//   name: uniqueString(resourceGroup().id,'sybte-identityName-${environmentCode}' )
  name: 'stg-identity-001'
}
// }



resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' existing = {
  name: 'vnet-sybte-${environmentCode}-${suffix}'
}


resource endpointSubnet 'Microsoft.Network/virtualNetworks/subnets@2024-05-01' existing = {
  parent: vnet
  name: 'snet-private-endpoints'
}

resource registry 'Microsoft.ContainerRegistry/registries@2023-07-01' = {
  name: 'acrsybte${environmentCode}${suffix}'
  location: location
  tags: tags
  sku: {
    name: 'Premium'
  }
  // Assign existing User-Assigned Managed Identity
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${managedIdentity.id}': {}
    }
  }
  properties: {
    adminUserEnabled: false
    publicNetworkAccess: 'Disabled'
    networkRuleBypassOptions: 'None'

    networkRuleSet: {
      defaultAction: 'Deny'
      ipRules: []
    }
  }
}

resource privateEndpoint 'Microsoft.Network/privateEndpoints@2024-05-01' = {
  name: 'pe-sybte-${environmentCode}-acr-${suffix}'
  location: location
  tags: tags
  properties: {
    subnet: {
      id: endpointSubnet.id
    }
    privateLinkServiceConnections: [
      {
        name: 'sybte-${environmentCode}-acr'
        properties: {
          privateLinkServiceId: registry.id
          groupIds: [
            'registry'
          ]
        }
      }
    ]
  }
}

resource zoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-05-01' = {
  parent: privateEndpoint
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'registry'
        properties: {
          privateDnsZoneId: acrPrivateDnsZoneId
        }
      }
    ]
  }
}

output registryResourceId string = registry.id
output registryLoginServer string = registry.properties.loginServer
output privateEndpointResourceId string = privateEndpoint.id
output privateDnsZoneGroupResourceId string = zoneGroup.id
