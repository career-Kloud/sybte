
targetScope = 'resourceGroup'

@description('Existing Azure Container Registry name.')
param registryName string

@description('Existing Key Vault name.')
param vaultName string

@description('Microsoft Entra principal ID of the workload identity.')
param principalId string

@description('Grant image pull access to the registry.')
param grantRegistryPull bool

@description('Approved existing secret names for this workload.')
param secretNames string[] = []

var uniqueSecretNames = union(secretNames, secretNames)

resource registry 'Microsoft.ContainerRegistry/registries@2023-07-01' existing = {
  name: registryName
}

resource vault 'Microsoft.KeyVault/vaults@2023-07-01' existing = {
  name: vaultName
}

resource acrPullRole 'Microsoft.Authorization/roleDefinitions@2022-04-01' existing = {
  scope: subscription()
  name: '7f951dda-4ed3-4680-a7ca-43fe172d538d'
}

resource secretsUserRole 'Microsoft.Authorization/roleDefinitions@2022-04-01' existing = {
  scope: subscription()
  name: '4633458b-17de-408a-b874-0445c86b69e6'
}

resource registryAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (grantRegistryPull) {
  name: guid(registry.id, principalId, acrPullRole.id)
  scope: registry
  properties: {
    roleDefinitionId: acrPullRole.id
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

resource secrets 'Microsoft.KeyVault/vaults/secrets@2023-07-01' existing = [for secretName in uniqueSecretNames: {
  parent: vault
  name: secretName
}]

resource secretAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = [for i in range(0, length(uniqueSecretNames)): {
  name: guid(secrets[i].id, principalId, secretsUserRole.id)
  scope: secrets[i]
  properties: {
    roleDefinitionId: secretsUserRole.id
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}]
