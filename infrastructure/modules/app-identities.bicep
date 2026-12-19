// SYBTE staging only. Create identities before granting access or creating apps.
// No role assignments are included. An authorized RBAC administrator must grant
// registry pull and least-privilege access to each app's own Key Vault secrets.
targetScope = 'resourceGroup'

@description('Approved staging region.')
param location string

param environment 'staging' | 'production'

var environmentCode = environment == 'staging' ? 'stg' : 'prd'
var suffix = uniqueString(resourceGroup().id, 'sybte-${environmentCode}')
var workloads = [
  'frontend'
  'backend'
  'idea-engine'
]

resource identities 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = [for workload in workloads: {
  name: 'id-sybte-${environmentCode}-${workload}-${suffix}'
  location: location
  tags: {
    project: 'SYBTE'
    environment: environment
    managedBy: 'Bicep'
    workload: workload
  }
}]

output identityResourceIds array = [for i in range(0, length(workloads)): identities[i].id]
output identityPrincipalIds array = [for i in range(0, length(workloads)): identities[i].properties.principalId]
