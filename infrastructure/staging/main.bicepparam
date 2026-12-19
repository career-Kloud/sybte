using './main.bicep'

param location = 'uksouth'
param vnetAddressPrefix = readEnvironmentVariable('VNET_PREFIX')
param frontendSubnetPrefix = readEnvironmentVariable('FRONTEND_SUBNET')
param backendSubnetPrefix = readEnvironmentVariable('BACKEND_SUBNET')
param ideaEngineSubnetPrefix = readEnvironmentVariable('IDEA_ENGINE_SUBNET')
param privateEndpointsSubnetPrefix = readEnvironmentVariable('PRIVATE_ENDPOINTS_SUBNET')
param apimIntegrationSubnetPrefix = readEnvironmentVariable('APIM_SUBNET')
