// SYBTE staging only. Requires the staging VNet and network/DNS approval.
// Do not deploy a duplicate zone if the administrator specifies a shared zone.
targetScope = 'resourceGroup'

var suffix = uniqueString(resourceGroup().id, 'sybte-stg')
var tags = {
  project: 'SYBTE'
  environment: 'staging'
  managedBy: 'Bicep'
}

resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' existing = {
  name: 'vnet-sybte-stg-${suffix}'
}

resource zone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: 'privatelink.azurewebsites.net'
  location: 'global'
  tags: tags
  properties: {}
}

resource link 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  parent: zone
  name: 'link-sybte-stg-${suffix}'
  location: 'global'
  tags: tags
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: vnet.id
    }
  }
}

output appPrivateDnsZoneId string = zone.id
