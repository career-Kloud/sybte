// SYBTE staging only - draft. Deploy only after approval and provider What-If.
// Paid Linux plans only; no apps, deployment slots, routes or production changes.
// Keep capacity at one per plan until scheduled jobs and scaling are reviewed.
targetScope = 'resourceGroup'

@description('Approved staging region; must match the staging VNet region.')
param location string

@description('Approved Linux App Service SKU for frontend; check regional availability and quota.')
param frontendSku string

@description('Approved Linux App Service SKU for backend; check regional availability and quota.')
param backendSku string

@description('Approved Linux App Service SKU for Idea Engine; check regional availability and quota.')
param ideaEngineSku string

param environment 'staging' | 'production'

var environmentCode = environment == 'staging' ? 'stg' : 'prd'
var suffix = uniqueString(resourceGroup().id, 'sybte-${environmentCode}')

var workloads = [
  {
    name: 'frontend'
    sku: frontendSku
  }
  {
    name: 'backend'
    sku: backendSku
  }
  {
    name: 'idea-engine'
    sku: ideaEngineSku
  }
]

resource plans 'Microsoft.Web/serverfarms@2024-04-01' = [for workload in workloads: {
  name: 'asp-sybte-${environmentCode}-${workload.name}-${suffix}'
  location: location
  kind: 'linux'
  tags: {
    project: 'SYBTE'
    environment: environment
    managedBy: 'Bicep'
    workload: workload.name
  }
  sku: {
    name: workload.sku
    capacity: 1
  }
  properties: {
    reserved: true
    zoneRedundant: false
    perSiteScaling: false
  }
}]

output frontendPlanId string = plans[0].id
output backendPlanId string = plans[1].id
output ideaEnginePlanId string = plans[2].id
