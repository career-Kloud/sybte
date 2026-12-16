// SYBTE staging only: Standard v2, one unit, private outbound integration.
// Approval required for SKU/cost, network, DNS and temporary public bootstrap.
// UK South Standard v2 new-instance capacity is currently restricted per Learn.
// Hold this deployment until availability is verified or architecture revised.
// This template creates a gateway with NO application APIs, then a private
// endpoint. Azure requires public access to be disabled AFTER PE approval.
// Immediately disable public access on the service after verifying the PE;
// do not publish APIs, products, routes or developer portal before that.
// Do not redeploy this bootstrap template after public access is disabled.
targetScope = 'resourceGroup'

@description('Approved region matching the dedicated APIM integration VNet.')
param location string

@minLength(1)
@description('Approved organisation publisher name.')
param publisherName string

@minLength(1)
@description('Approved operational publisher email; no personal placeholder.')
param publisherEmail string

@allowed(['staging'])
param environment string

var environmentCode = environment == 'staging' ? 'stg' : 'prd'
var suffix = uniqueString(resourceGroup().id, 'sybte-${environmentCode}')
var tags = {
  project: 'SYBTE'
  environment: environment
  managedBy: 'Bicep'
}

resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' existing = {
  name: 'vnet-sybte-${environmentCode}-${suffix}'
}
resource apimSubnet 'Microsoft.Network/virtualNetworks/subnets@2024-05-01' existing = {
  parent: vnet
  name: 'snet-apim-integration'
}
resource endpointSubnet 'Microsoft.Network/virtualNetworks/subnets@2024-05-01' existing = {
  parent: vnet
  name: 'snet-private-endpoints'
}

resource apim 'Microsoft.ApiManagement/service@2024-05-01' = {
  name: 'apim-sybte-${environmentCode}-${suffix}'
  location: location
  tags: tags
  sku: {
    name: 'StandardV2'
    capacity: 1
  }
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    publisherName: publisherName
    publisherEmail: publisherEmail
    virtualNetworkType: 'External'
    virtualNetworkConfiguration: {
      subnetResourceId: apimSubnet.id
    }
    publicNetworkAccess: 'Enabled'
  }
}

// Defence in depth during bootstrap; not a substitute for private access.
// Replace only after reviewed authentication, explicit routes and tests.
resource bootstrapPolicy 'Microsoft.ApiManagement/service/policies@2024-05-01' = {
  parent: apim
  name: 'policy'
  properties: {
    format: 'rawxml'
    value: '''
<policies>
  <inbound>
    <return-response>
      <set-status code="503" reason="Staging API not enabled" />
    </return-response>
  </inbound>
  <backend>
    <forward-request />
  </backend>
  <outbound />
  <on-error />
</policies>
'''
  }
}

// Create this staging DNS zone only if the network administrator approves
// a dedicated zone. If central DNS is required, revise before deployment.
resource zone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: 'privatelink.azure-api.net'
  location: 'global'
  tags: tags
  properties: {}
}
resource link 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  parent: zone
  name: 'link-sybte-${environmentCode}-${suffix}'
  location: 'global'
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: vnet.id
    }
  }
}

resource endpoint 'Microsoft.Network/privateEndpoints@2024-05-01' = {
  name: 'pe-sybte-${environmentCode}-apim-${suffix}'
  location: location
  tags: tags
  properties: {
    subnet: {
      id: endpointSubnet.id
    }
    privateLinkServiceConnections: [
      {
        name: 'sybte-${environmentCode}-apim'
        properties: {
          privateLinkServiceId: apim.id
          groupIds: [
            'Gateway'
          ]
        }
      }
    ]
  }
  dependsOn: [
    bootstrapPolicy
  ]
}
resource zoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-05-01' = {
  parent: endpoint
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'apim'
        properties: {
          privateDnsZoneId: zone.id
        }
      }
    ]
  }
  dependsOn: [
    link
  ]
}

output apimResourceId string = apim.id
output gatewayUrl string = apim.properties.gatewayUrl
output privateEndpointResourceId string = endpoint.id
