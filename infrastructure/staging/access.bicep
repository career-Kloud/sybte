targetScope = 'resourceGroup'

@description('Microsoft Entra principal ID of the existing frontend managed identity.')
param frontendPrincipalId string

@description('Microsoft Entra principal ID of the existing backend managed identity.')
param backendPrincipalId string

@description('Microsoft Entra principal ID of the existing Idea Engine managed identity.')
param ideaEnginePrincipalId string

@description('Explicitly enable approved registry pull role assignments.')
param grantRegistryPull bool = false

@description('Approved frontend secret names.')
param frontendSecretNames string[] = []

@description('Approved backend secret names.')
param backendSecretNames string[] = []

@description('Approved Idea Engine secret names.')
param ideaEngineSecretNames string[] = []

var suffix = uniqueString(resourceGroup().id, 'sybte-stg')

var workloads = [
  'frontend'
  'backend'
  'idea-engine'
]

var principalIdsByWorkload = {
  frontend: frontendPrincipalId
  backend: backendPrincipalId
  'idea-engine': ideaEnginePrincipalId
}

var secretNamesByWorkload = {
  frontend: frontendSecretNames
  backend: backendSecretNames
  'idea-engine': ideaEngineSecretNames
}

module workloadAccess '../modules/workload-access.bicep' = [for workload in workloads: {
  name: 'staging-${workload}-access'
  params: {
    registryName: 'acrsybtestg${suffix}'
    vaultName: 'kv-sy-stg-${suffix}'
    principalId: principalIdsByWorkload[workload]
    grantRegistryPull: grantRegistryPull
    secretNames: secretNamesByWorkload[workload]
  }
}]
