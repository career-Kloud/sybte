targetScope = 'resourceGroup'

param location string = 'uksouth'
param workload 'frontend' | 'backend' | 'idea-engine'
param imageRepositoryTag string
param healthCheckPath string
param allowedOrigins string
param appPrivateDnsZoneId string

@secure()
param workloadSettings object

module application '../modules/apps.bicep' = {
  name: 'staging-${workload}'
  params: {
    environment: 'staging'
    location: location
    workload: workload
    imageRepositoryTag: imageRepositoryTag
    healthCheckPath: healthCheckPath
    allowedOrigins: allowedOrigins
    appPrivateDnsZoneId: appPrivateDnsZoneId
    workloadSettings: workloadSettings
  }
}

output hostname string = application.outputs.hostname
