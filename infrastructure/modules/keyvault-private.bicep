// SYBTE staging only - draft; no deployment before authorization and What-If.
// Requires the deployed staging foundation and network templates in this RG.
// Administrator must approve the DNS zone and arrange its staging VNet link.
// This creates neither a DNS zone nor a VNet link, and grants no secret access.
targetScope = 'resourceGroup'

@description('Approved staging region. Must match the existing staging VNet location.')
param location string

@description('Full ARM resource ID of the approved privatelink.vaultcore.azure.net private DNS zone, linked to the staging VNet. No default.')
@minLength(1)
param keyVaultPrivateDnsZoneId string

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
resource vault 'Microsoft.KeyVault/vaults@2023-07-01' existing = {
  name: 'kv-sy-${environmentCode}-${suffix}'
}


// resource keyVaultSecretsUserAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
//   name: guid(
//     vault.id,
//     managedIdentity.properties.principalId,
//     keyVaultSecretsUserRoleId
//   )

//   scope: vault

//   properties: {
//     roleDefinitionId: subscriptionResourceId(
//       'Microsoft.Authorization/roleDefinitions',
//       keyVaultSecretsUserRoleId
//     )
//     principalId: managedIdentity.properties.principalId
//     principalType: 'ServicePrincipal'
//   }
// }


resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' existing = {
  name: 'vnet-sybte-${environmentCode}-${suffix}'
}

resource endpointSubnet 'Microsoft.Network/virtualNetworks/subnets@2024-05-01' existing = {
  parent: vnet
  name: 'snet-private-endpoints'
}

resource vaultEndpoint 'Microsoft.Network/privateEndpoints@2024-05-01' = {
  name: 'pe-sybte-${environmentCode}-kv-${suffix}'
  location: location
  tags: tags
  properties: {
    subnet: {
      id: endpointSubnet.id
    }
    privateLinkServiceConnections: [
      {
        name: 'sybte-${environmentCode}-vault'
        properties: {
          privateLinkServiceId: vault.id
          groupIds: [
            'vault'
          ]
        }
      }
    ]
  }
}

// The zone group maintains the endpoint DNS record in the approved zone.
// The deployer needs permission to associate that zone with this endpoint.
resource zoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-05-01' = {
  parent: vaultEndpoint
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'keyvault'
        properties: {
          privateDnsZoneId: keyVaultPrivateDnsZoneId
        }
      }
    ]
  }
}

output privateEndpointResourceId string = vaultEndpoint.id
output privateDnsZoneGroupResourceId string = zoneGroup.id
