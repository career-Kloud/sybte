targetScope = 'resourceGroup'

param alertEmail string
param http5xxThreshold int
param appLogCategories array
param postgresLogCategories array
param keyVaultLogCategories array
param acrLogCategories array
param includeApim bool = false
param apimLogCategories array = []

module monitoring '../modules/monitoring.bicep' = {
  name: 'staging-monitoring'
  params: {
    environment: 'staging'
    alertEmail: alertEmail
    http5xxThreshold: http5xxThreshold
    appLogCategories: appLogCategories
    postgresLogCategories: postgresLogCategories
    keyVaultLogCategories: keyVaultLogCategories
    acrLogCategories: acrLogCategories
    includeApim: includeApim
    apimLogCategories: apimLogCategories
  }
}

output actionGroupId string = monitoring.outputs.actionGroupId
