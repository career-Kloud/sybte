// Bootstrap only. Deploy after regional capacity and approval checks.
targetScope = 'resourceGroup'

param location string = 'uksouth'
param publisherName string
param publisherEmail string

module apim '../modules/apim.bicep' = {
  name: 'staging-apim'
  params: {
    environment: 'staging'
    location: location
    publisherName: publisherName
    publisherEmail: publisherEmail
  }
}

output gatewayUrl string = apim.outputs.gatewayUrl
