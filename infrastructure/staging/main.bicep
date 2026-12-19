targetScope = 'resourceGroup'

param location string = 'uksouth'
param vnetAddressPrefix string
param frontendSubnetPrefix string
param backendSubnetPrefix string
param ideaEngineSubnetPrefix string
param privateEndpointsSubnetPrefix string
param apimIntegrationSubnetPrefix string

var environment = 'staging'

module plans '../modules/appservice-plans.bicep' = {
  name: 'staging-appservice-plans'
  params: {
    environment: environment
    location: location
    frontendSku: 'P1v3'
    backendSku: 'P1v3'
    ideaEngineSku: 'P1v3'
  }
}

module vnet '../modules/network.bicep' = {
  name: 'staging-vnet'
  params: {
    environment: environment
    location: location
    vnetAddressPrefix: vnetAddressPrefix
    frontendSubnetPrefix: frontendSubnetPrefix
    backendSubnetPrefix: backendSubnetPrefix
    ideaEngineSubnetPrefix: ideaEngineSubnetPrefix
    privateEndpointsSubnetPrefix: privateEndpointsSubnetPrefix
    apimIntegrationSubnetPrefix: apimIntegrationSubnetPrefix
  }
}

module foundation '../modules/foundation.bicep' = {
  name: 'staging-foundation'
  params: {
    environment: environment
    location: location
  }
}

module identities '../modules/app-identities.bicep' = {
  name: 'staging-identities'
  params: {
    environment: environment
    location: location
  }
}

module dns '../modules/private-dns.bicep' = {
  name: 'staging-private-dns'
  params: {
    environment: environment
  }
  dependsOn: [
    vnet
  ]
}

module appDns '../modules/app-private-dns.bicep' = {
  name: 'staging-app-private-dns'
  params: {
    environment: environment
  }
  dependsOn: [
    vnet
  ]
}

module vaultEndpoint '../modules/keyvault-private.bicep' = {
  name: 'staging-keyvault-private'
  params: {
    environment: environment
    location: location
    keyVaultPrivateDnsZoneId: dns.outputs.keyVaultPrivateDnsZoneId
  }
  dependsOn: [
    foundation
  ]
}
