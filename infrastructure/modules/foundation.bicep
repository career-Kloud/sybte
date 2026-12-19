// SYBTE staging only — proposed foundation, not yet deployed.
// Do not deploy until subscription visibility, resource-group access, scope,
// location and a create-only ARM what-if have been confirmed.
targetScope = 'resourceGroup'

@description('Confirm the target region with the Azure administrator before deployment.')
param location string = 'uksouth'

param environment 'staging' | 'production'

var environmentCode = environment == 'staging' ? 'stg' : 'prd'
var suffix = uniqueString(resourceGroup().id, 'sybte-${environmentCode}')
var tags = {
  project: 'SYBTE'
  environment: environment
  managedBy: 'Bicep'
}

resource workspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: 'log-sybte-${environmentCode}-${suffix}'
  location: location
  tags: tags
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
    features: {
      disableLocalAuth: true
      enableLogAccessUsingOnlyResourcePermissions: true
    }
  }
}

resource insights 'Microsoft.Insights/components@2020-02-02' = {
  name: 'appi-sybte-${environmentCode}-${suffix}'
  location: location
  kind: 'web'
  tags: tags
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: workspace.id
    DisableLocalAuth: true
  }
}

// No secrets or access grants are included. Private connectivity and the
// required RBAC data-plane grants must be added before any application uses it.
resource vault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: 'kv-sy-${environmentCode}-${suffix}'
  location: location
  tags: tags
  properties: {
    tenantId: tenant().tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    accessPolicies: []
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: 90
    enablePurgeProtection: true
    publicNetworkAccess: 'Disabled'
    networkAcls: {
      bypass: 'None'
      defaultAction: 'Deny'
      ipRules: []
      virtualNetworkRules: []
    }
  }
}

output workspaceResourceId string = workspace.id
output applicationInsightsResourceId string = insights.id
output keyVaultResourceId string = vault.id
