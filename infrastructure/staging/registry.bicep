targetScope = 'resourceGroup'

param location string = 'uksouth'
param acrPrivateDnsZoneId string

module registry '../modules/acr.bicep' = {
  name: 'staging-acr'
  params: {
    environment: 'staging'
    location: location
    acrPrivateDnsZoneId: acrPrivateDnsZoneId
  }
}

output registryLoginServer string = registry.outputs.registryLoginServer


// param identityName string

