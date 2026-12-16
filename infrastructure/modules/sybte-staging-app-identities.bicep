// SYBTE staging only. Create identities before granting access or creating apps.
// No role assignments are included. An authorized RBAC administrator must grant
// registry pull and least-privilege access to each app's own Key Vault secrets.
targetScope = 'resourceGroup'

@description('Approved staging region.')
param location string

var suffix = uniqueString(resourceGroup().id, 'sybte-stg')
var workloads = [
  'frontend'
  'backend'
  'idea-engine'
]

resource identities 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = [for workload in workloads: {
  name: 'id-sybte-stg-${workload}-${suffix}'
  location: location
  tags: {
    project: 'SYBTE'
    environment: 'staging'
    managedBy: 'Bicep'
    workload: workload
  }
}]

output identityResourceIds array = [for i in range(0, length(workloads)): identities[i].id]
output identityPrincipalIds array = [for i in range(0, length(workloads)): identities[i].properties.principalId]
