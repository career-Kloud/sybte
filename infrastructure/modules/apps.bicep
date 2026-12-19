// SYBTE staging only; one deployment per workload.
// Deploy only after approved images are published, database migrations are
// reviewed and completed, private DNS works, and identities have access.
// No public ingress, production DNS, production credentials or role assignments.
// A private test client/runner is required; use approved staging endpoints.
// Review EVERY app setting and image build-time variable before deployment.
// App settings are a complete desired state; preserve them on later deployments.
targetScope = 'resourceGroup'

@description('Approved staging region matching the VNet, plan and identity.')
param location string

@allowed([
  'frontend'
  'backend'
  'idea-engine'
])
param workload string

@minLength(1)
@description('Approved registry repository and immutable version tag, e.g. sybte-backend:stg-<commit>. No registry hostname or localhost.')
param imageRepositoryTag string

@minLength(1)
@description('Verified unauthenticated health endpoint returning HTTP 200-299. Do not assume the backend has one yet.')
param healthCheckPath string

@minLength(1)
@description('Approved comma-separated staging browser origins. Required for backend and Idea Engine; ignored for frontend.')
param allowedOrigins string

@secure()
@description('Complete reviewed workload-specific string-valued settings. Secrets must be Key Vault references, not literal values.')
param workloadSettings object

@minLength(1)
@description('Approved privatelink.azurewebsites.net zone resource ID linked to staging VNet.')
param appPrivateDnsZoneId string

@allowed(['staging'])
param environment string

var environmentCode = environment == 'staging' ? 'stg' : 'prd'
var suffix = uniqueString(resourceGroup().id, 'sybte-${environmentCode}')
var tags = {
  project: 'SYBTE'
  environment: environment
  managedBy: 'Bicep'
  workload: workload
}
var ports = {
  frontend: '3000'
  backend: '4000'
  'idea-engine': '8000'
}
var port = ports[workload]

resource plan 'Microsoft.Web/serverfarms@2024-04-01' existing = {
  name: 'asp-sybte-${environmentCode}-${workload}-${suffix}'
}
resource identity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' existing = {
  name: 'id-sybte-${environmentCode}-${workload}-${suffix}'
}
resource registry 'Microsoft.ContainerRegistry/registries@2023-07-01' existing = {
  name: 'acrsybte${environmentCode}${suffix}'
}
resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' existing = {
  name: 'vnet-sybte-${environmentCode}-${suffix}'
}
resource integration 'Microsoft.Network/virtualNetworks/subnets@2024-05-01' existing = {
  parent: vnet
  name: 'snet-${workload}-integration'
}
resource endpointSubnet 'Microsoft.Network/virtualNetworks/subnets@2024-05-01' existing = {
  parent: vnet
  name: 'snet-private-endpoints'
}

var baseSettings = {
  ENVIRONMENT: environment
  PORT: port
  WEBSITES_PORT: port
  WEBSITES_ENABLE_APP_SERVICE_STORAGE: 'false'
}
var backendSafety = workload == 'backend' ? {
  SYBTE_STAGING_MODE: 'true'
  BILLING_CHECKOUT_PAUSED: 'true'
  ACCELERATOR_RETENTION_ENABLED: 'false'
  GEOIP_ENABLED: 'false'
} : {}
var corsSettings = workload != 'frontend' ? {
  ALLOWED_ORIGINS: allowedOrigins
} : {}
var nodeSettings = workload != 'idea-engine' ? {
  NODE_ENV: 'production'
} : {}
var frontendSettings = workload == 'frontend' ? {
  NEXT_TELEMETRY_DISABLED: '1'
} : {}
// Required safety settings override conflicting entries in workloadSettings.
var settings = union(workloadSettings, baseSettings, backendSafety, corsSettings, nodeSettings, frontendSettings)

resource app 'Microsoft.Web/sites@2024-04-01' = {
  name: 'app-sybte-${environmentCode}-${workload}-${suffix}'
  location: location
  kind: 'app,linux,container'
  tags: tags
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${identity.id}': {}
    }
  }
  properties: {
    serverFarmId: plan.id
    reserved: true
    httpsOnly: true
    publicNetworkAccess: 'Disabled'
    virtualNetworkSubnetId: integration.id
    vnetImagePullEnabled: true
    vnetRouteAllEnabled: true
    keyVaultReferenceIdentity: identity.id
    clientAffinityEnabled: false
    siteConfig: {
      linuxFxVersion: 'DOCKER|${registry.properties.loginServer}/${imageRepositoryTag}'
      acrUseManagedIdentityCreds: true
      acrUserManagedIdentityID: identity.properties.clientId
      alwaysOn: true
      ftpsState: 'Disabled'
      minTlsVersion: '1.2'
      scmMinTlsVersion: '1.2'
      http20Enabled: true
      webSocketsEnabled: workload == 'backend'
      healthCheckPath: healthCheckPath
      appSettings: [for entry in items(settings): {
        name: entry.key
        value: string(entry.value)
      }]
    }
  }
}

resource ftpPolicy 'Microsoft.Web/sites/basicPublishingCredentialsPolicies@2024-04-01' = {
  parent: app
  name: 'ftp'
  properties: {
    allow: false
  }
}
resource scmPolicy 'Microsoft.Web/sites/basicPublishingCredentialsPolicies@2024-04-01' = {
  parent: app
  name: 'scm'
  properties: {
    allow: false
  }
}

resource endpoint 'Microsoft.Network/privateEndpoints@2024-05-01' = {
  name: 'pe-sybte-${environmentCode}-app-${workload}-${suffix}'
  location: location
  tags: tags
  properties: {
    subnet: {
      id: endpointSubnet.id
    }
    privateLinkServiceConnections: [
      {
        name: 'sybte-${environmentCode}-app-${workload}'
        properties: {
          privateLinkServiceId: app.id
          groupIds: [
            'sites'
          ]
        }
      }
    ]
  }
}
resource zoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-05-01' = {
  parent: endpoint
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'app-service'
        properties: {
          privateDnsZoneId: appPrivateDnsZoneId
        }
      }
    ]
  }
}

output appId string = app.id
output hostname string = app.properties.defaultHostName
output privateEndpointId string = endpoint.id
