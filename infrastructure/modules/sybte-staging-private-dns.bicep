// SYBTE staging only. Deploy only after network and DNS administrator approval.
// Do not create duplicate zones if centrally managed zones are approved instead.
// Requires sybte-staging-network deployed in this resource group.
targetScope = 'resourceGroup'

var suffix = uniqueString(resourceGroup().id, 'sybte-stg')
var zoneNames = [
  'privatelink.vaultcore.azure.net'
  'privatelink.postgres.database.azure.com'
  'privatelink.azurecr.io'
]
var tags = {
  project: 'SYBTE'
  environment: 'staging'
  managedBy: 'Bicep'
}

resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' existing = {
  name: 'vnet-sybte-stg-${suffix}'
}

resource zones 'Microsoft.Network/privateDnsZones@2020-06-01' = [for zoneName in zoneNames: {
  name: zoneName
  location: 'global'
  tags: tags
  properties: {}
}]

resource links 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = [for i in range(0, length(zoneNames)): {
  parent: zones[i]
  name: 'link-sybte-stg-${suffix}'
  location: 'global'
  tags: tags
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: vnet.id
    }
  }
}]

output keyVaultPrivateDnsZoneId string = zones[0].id
output postgresPrivateDnsZoneId string = zones[1].id
output acrPrivateDnsZoneId string = zones[2].id
