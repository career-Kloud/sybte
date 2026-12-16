param location string = 'uksouth'


targetScope = 'resourceGroup'
module plans '../modules/sybte-staging-appservice-plans.bicep' = {
  name: 'staging-appservice-plans'
  params: {
    location: location
    frontendSku: 'P1v3'
    backendSku: 'P1v3'
    ideaEngineSku: 'P1v3'
  }
}


module vnet '../modules/sybte-staging-network-v2.bicep' = {
  name: 'staging-vnet'
  params: {
    location: location
    apimIntegrationSubnetPrefix: '10.10.0.0/24'
    backendSubnetPrefix: '10.10.1.0/24'
    frontendSubnetPrefix: '10.10.2.0/24'
    ideaEngineSubnetPrefix: '10.10.3.0/24'
    privateEndpointsSubnetPrefix: '10.10.4.0/24'
    vnetAddressPrefix: '10.10.0.0/16'
  }
}

