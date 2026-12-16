// SYBTE staging only. Apply after target resources exist and categories
// have been confirmed with az monitor diagnostic-settings categories list.
// No subscription-wide logging; no request/response bodies, secrets or PII.
// Select only approved resource log categories; log ingestion incurs cost.
// This configures resource logs and baseline HTTP 5xx alerts, not application
// instrumentation. Application Insights SDK/Entra ingestion is a separate task.
targetScope = 'resourceGroup'

@minLength(1)
@description('Approved operations mailbox for staging alerts. Confirm before creation.')
param alertEmail string

@minValue(1)
@description('Approved number of HTTP 5xx responses in five minutes that triggers the alert.')
param http5xxThreshold int

@description('Explicit supported, privacy-reviewed categories common to all three App Services.')
param appLogCategories array

@description('Explicit supported, privacy-reviewed categories for both PostgreSQL servers.')
param postgresLogCategories array

@description('Explicit supported, privacy-reviewed Key Vault diagnostic log categories.')
param keyVaultLogCategories array

@description('Explicit supported, privacy-reviewed ACR diagnostic log categories.')
param acrLogCategories array

@description('Set true only after APIM exists; otherwise defer its diagnostics.')
param includeApim bool = false

@description('Explicit supported, privacy-reviewed APIM resource log categories. No payload tracing.')
param apimLogCategories array = []

var suffix = uniqueString(resourceGroup().id, 'sybte-stg')
var tags = {
  project: 'SYBTE'
  environment: 'staging'
  managedBy: 'Bicep'
}
var appWorkloads = [
  'frontend'
  'backend'
  'idea-engine'
]
var postgresWorkloads = [
  'backend'
  'idea-engine'
]

resource workspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' existing = {
  name: 'log-sybte-stg-${suffix}'
}
resource apps 'Microsoft.Web/sites@2024-04-01' existing = [for workload in appWorkloads: {
  name: 'app-sybte-stg-${workload}-${suffix}'
}]
resource postgres 'Microsoft.DBforPostgreSQL/flexibleServers@2024-08-01' existing = [for workload in postgresWorkloads: {
  name: 'psql-sybte-stg-${workload}-${suffix}'
}]
resource vault 'Microsoft.KeyVault/vaults@2023-07-01' existing = {
  name: 'kv-sy-stg-${suffix}'
}
resource registry 'Microsoft.ContainerRegistry/registries@2023-07-01' existing = {
  name: 'acrsybtestg${suffix}'
}
resource apim 'Microsoft.ApiManagement/service@2024-05-01' existing = {
  name: 'apim-sybte-stg-${suffix}'
}

// Empty arrays intentionally omit log collection for that resource type.
// Platform metrics remain available in Metrics Explorer without export.
var appLogs = [for category in appLogCategories: {
  category: category
  enabled: true
}]
var postgresLogs = [for category in postgresLogCategories: {
  category: category
  enabled: true
}]
var vaultLogs = [for category in keyVaultLogCategories: {
  category: category
  enabled: true
}]
var acrLogs = [for category in acrLogCategories: {
  category: category
  enabled: true
}]
var apimLogs = [for category in apimLogCategories: {
  category: category
  enabled: true
}]

resource appDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [for i in range(0, length(appWorkloads)): if (!empty(appLogCategories)) {
  name: 'diag-sybte-stg'
  scope: apps[i]
  properties: {
    workspaceId: workspace.id
    logs: appLogs
  }
}]
resource postgresDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [for i in range(0, length(postgresWorkloads)): if (!empty(postgresLogCategories)) {
  name: 'diag-sybte-stg'
  scope: postgres[i]
  properties: {
    workspaceId: workspace.id
    logs: postgresLogs
  }
}]
resource vaultDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = if (!empty(keyVaultLogCategories)) {
  name: 'diag-sybte-stg'
  scope: vault
  properties: {
    workspaceId: workspace.id
    logs: vaultLogs
  }
}
resource acrDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = if (!empty(acrLogCategories)) {
  name: 'diag-sybte-stg'
  scope: registry
  properties: {
    workspaceId: workspace.id
    logs: acrLogs
  }
}
resource apimDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = if (includeApim && !empty(apimLogCategories)) {
  name: 'diag-sybte-stg'
  scope: apim
  properties: {
    workspaceId: workspace.id
    logs: apimLogs
  }
}

resource actionGroup 'Microsoft.Insights/actionGroups@2023-01-01' = {
  name: 'ag-sybte-stg-${suffix}'
  location: 'global'
  tags: tags
  properties: {
    groupShortName: 'SYBTE-STG'
    enabled: true
    emailReceivers: [
      {
        name: 'staging-operations'
        emailAddress: alertEmail
        useCommonAlertSchema: true
      }
    ]
  }
}

resource httpAlerts 'Microsoft.Insights/metricAlerts@2018-03-01' = [for (workload, i) in appWorkloads: {
  name: 'alert-sybte-stg-${workload}-http5xx-${suffix}'
  location: 'global'
  tags: tags
  properties: {
    description: 'SYBTE staging ${workload} HTTP server errors'
    severity: 2
    enabled: true
    scopes: [
      apps[i].id
    ]
    evaluationFrequency: 'PT1M'
    windowSize: 'PT5M'
    autoMitigate: true
    criteria: {
      'odata.type': 'Microsoft.Azure.Monitor.SingleResourceMultipleMetricCriteria'
      allOf: [
        {
          name: 'HttpServerErrors'
          criterionType: 'StaticThresholdCriterion'
          metricNamespace: 'Microsoft.Web/sites'
          metricName: 'Http5xx'
          operator: 'GreaterThanOrEqual'
          threshold: http5xxThreshold
          timeAggregation: 'Total'
          dimensions: []
          skipMetricValidation: false
        }
      ]
    }
    actions: [
      {
        actionGroupId: actionGroup.id
      }
    ]
  }
}]

output actionGroupId string = actionGroup.id
