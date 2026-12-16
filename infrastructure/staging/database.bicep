targetScope = 'resourceGroup'

param location string = 'uksouth'
param workload 'backend' | 'idea-engine'
param skuName string
param storageSizeGB int
param administratorLogin string
param postgresPrivateDnsZoneId string

@secure()
param administratorLoginPassword string

module database '../modules/postgresql.bicep' = {
  name: 'staging-postgresql-${workload}'
  params: {
    environment: 'staging'
    location: location
    workload: workload
    skuName: skuName
    storageSizeGB: storageSizeGB
    administratorLogin: administratorLogin
    administratorLoginPassword: administratorLoginPassword
    postgresPrivateDnsZoneId: postgresPrivateDnsZoneId
  }
}

output serverFqdn string = database.outputs.serverFqdn
