// SYBTE staging only. Deploy separately for backend and idea-engine.
// No production data, public firewall rules, app credentials or migrations.
// Requires approved region, SKU, quota, staging VNet and linked private DNS zone.
// Supply bootstrap credentials through an approved secure deployment process.
targetScope = 'resourceGroup'

@description('Approved staging region, matching the staging VNet.')
param location string

@allowed([
  'backend'
  'idea-engine'
])
param workload string

@description('Approved PostgreSQL General Purpose compute SKU, validated in the target region.')
param skuName string

@description('Approved storage size in GiB.')
@minValue(32)
param storageSizeGB int

@description('Staging-only PostgreSQL administrator login; never use an application login.')
param administratorLogin string

@secure()
@description('Unique staging-only administrator password. Do not include in source control, logs or command history.')
param administratorLoginPassword string

@minLength(1)
@description('Full ID of the approved privatelink.postgres.database.azure.com zone, linked to the staging VNet.')
param postgresPrivateDnsZoneId string

param environment 'staging' | 'production'

var environmentCode = environment == 'staging' ? 'stg' : 'prd'
var suffix = uniqueString(resourceGroup().id, 'sybte-${environmentCode}')
var tags = {
  project: 'SYBTE'
  environment: environment
  managedBy: 'Bicep'
  workload: workload
}
var databaseName = workload == 'backend' ? 'sybte_backend_${environment}' : 'sybte_ideas_${environment}'

resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' existing = {
  name: 'vnet-sybte-${environmentCode}-${suffix}'
}

resource endpointSubnet 'Microsoft.Network/virtualNetworks/subnets@2024-05-01' existing = {
  parent: vnet
  name: 'snet-private-endpoints'
}

resource server 'Microsoft.DBforPostgreSQL/flexibleServers@2024-08-01' = {
  name: 'psql-sybte-${environmentCode}-${workload}-${suffix}'
  location: location
  tags: tags
  sku: {
    name: skuName
    tier: 'GeneralPurpose'
  }
  properties: {
    version: '16'
    createMode: 'Create'
    administratorLogin: administratorLogin
    administratorLoginPassword: administratorLoginPassword
    storage: {
      storageSizeGB: storageSizeGB
      autoGrow: 'Enabled'
    }
    network: {
      publicNetworkAccess: 'Disabled'
    }
    backup: {
      backupRetentionDays: 14
      geoRedundantBackup: 'Disabled'
    }
    highAvailability: {
      mode: 'Disabled'
    }
  }
}

resource database 'Microsoft.DBforPostgreSQL/flexibleServers/databases@2024-08-01' = {
  parent: server
  name: databaseName
  properties: {
    charset: 'UTF8'
    collation: 'en_US.utf8'
  }
}

resource privateEndpoint 'Microsoft.Network/privateEndpoints@2024-05-01' = {
  name: 'pe-sybte-${environmentCode}-psql-${workload}-${suffix}'
  location: location
  tags: tags
  properties: {
    subnet: {
      id: endpointSubnet.id
    }
    privateLinkServiceConnections: [
      {
        name: 'sybte-${environmentCode}-postgres-${workload}'
        properties: {
          privateLinkServiceId: server.id
          groupIds: [
            'postgresqlServer'
          ]
        }
      }
    ]
  }
}

resource zoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-05-01' = {
  parent: privateEndpoint
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'postgres'
        properties: {
          privateDnsZoneId: postgresPrivateDnsZoneId
        }
      }
    ]
  }
}

output serverResourceId string = server.id
output serverFqdn string = server.properties.fullyQualifiedDomainName
output databaseResourceId string = database.id
output privateEndpointResourceId string = privateEndpoint.id
output privateDnsZoneGroupResourceId string = zoneGroup.id
