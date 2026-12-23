targetScope = 'resourceGroup'

@description('User Assigned Managed Identity name')
param identityName string

@description('Azure region')
param location string = resourceGroup().location

@description('Environment')
param environment string = 'dev'

param tags object = {
  environment: environment
  managedBy: 'bicep'
  project: 'azure-platform'
}
// --------------------------------------------------
// 1. Create User Assigned Managed Identity
// --------------------------------------------------

resource managedIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: identityName
  location: location
  tags: tags
}

// --------------------------------------------------
// 2. Azure Built-in Role Definitions
// --------------------------------------------------

// var acrContributorRole = '3bc748fc-213d-45c1-8d91-9da5725539b9'
var acrContributorRole = '2efddaa5-3f1f-4df3-97df-af3f13818f4c'
 // Container Registry Repository Contributor
// b24988ac-6180-42a0-ab88-20f7382dd24c -- Container Registry Repository Contributor -- 2efddaa5-3f1f-4df3-97df-af3f13818f4c
// var keyVaultContributorRole = 'f25e0fa2-a7c8-4377-a976-54943a77a395'
// var websiteContributorRole = 'de139f84-1756-47ae-9be6-808fbbe84772'

// var webPlanContributorRole = '2cc479cb-7b4d-49a8-b449-8c00fd0f0a4b'

// var managedIdentityOperatorRole = 'f1a07417-d97a-45cb-824c-7a7467783830'

// --------------------------------------------------
// 3. ACR Contributor
// Create and manage Azure Container Registries
// --------------------------------------------------

// resource acrRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
//   name: guid(resourceGroup().id, identityName, acrContributorRole)
//   properties: {
//     roleDefinitionId: subscriptionResourceId(
//       'Microsoft.Authorization/roleDefinitions',
//       acrContributorRole
//     )
//     principalId: managedIdentity.properties.principalId
//     principalType: 'ServicePrincipal'
//   }
// }

// // --------------------------------------------------
// // 4. Key Vault Contributor
// // Create and manage Key Vault resources
// // --------------------------------------------------

// resource keyVaultRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
//   name: guid(resourceGroup().id, identityName, keyVaultContributorRole)
//   properties: {
//     roleDefinitionId: subscriptionResourceId(
//       'Microsoft.Authorization/roleDefinitions',
//       keyVaultContributorRole
//     )
//     principalId: managedIdentity.properties.principalId
//     principalType: 'ServicePrincipal'
//   }
// }

// // --------------------------------------------------
// // 5. Website Contributor
// // Create and manage Web Apps
// // --------------------------------------------------

// resource websiteRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
//   name: guid(resourceGroup().id, identityName, websiteContributorRole)
//   properties: {
//     roleDefinitionId: subscriptionResourceId(
//       'Microsoft.Authorization/roleDefinitions',
//       websiteContributorRole
//     )
//     principalId: managedIdentity.properties.principalId
//     principalType: 'ServicePrincipal'
//   }
// }

// // --------------------------------------------------
// // 6. Web Plan Contributor
// // Create and manage App Service Plans
// // --------------------------------------------------

// resource webPlanRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
//   name: guid(resourceGroup().id, identityName, webPlanContributorRole)
//   properties: {
//     roleDefinitionId: subscriptionResourceId(
//       'Microsoft.Authorization/roleDefinitions',
//       webPlanContributorRole
//     )
//     principalId: managedIdentity.properties.principalId
//     principalType: 'ServicePrincipal'
//   }
// }

// // --------------------------------------------------
// // 7. Managed Identity Operator
// // Allows assigning this UAMI to Azure resources
// // --------------------------------------------------

// resource identityOperatorAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
//   name: guid(managedIdentity.id, identityName, managedIdentityOperatorRole)
//   scope: managedIdentity
//   properties: {
//     roleDefinitionId: subscriptionResourceId(
//       'Microsoft.Authorization/roleDefinitions',
//       managedIdentityOperatorRole
//     )
//     principalId: managedIdentity.properties.principalId
//     principalType: 'ServicePrincipal'
//   }
// }

// // --------------------------------------------------
// // 8. Outputs
// // --------------------------------------------------

// output identityName string = managedIdentity.name
// output identityResourceId string = managedIdentity.id
// output identityClientId string = managedIdentity.properties.clientId
// output identityPrincipalId string = managedIdentity.properties.principalId
// output identityTenantId string = managedIdentity.properties.tenantId
