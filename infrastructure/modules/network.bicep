// SYBTE virtual network and integration subnets.
// Use only this version for initial provisioning after approval,
// subscription inventory, RBAC, policy, non-overlapping CIDRs and What-If.
// Manage subnets as independent child resources.
// Adds a dedicated APIM Standard v2 integration subnet and NSG.
// No peering, private endpoints, DNS zones, routes or apps are created.
// NSG defaults permit outbound Internet; review egress requirements before deployment.
targetScope = 'resourceGroup'

@description('Approved staging region; must match the App Service integration region.')
param location string

@description('Approved RFC1918 IPv4 CIDR for the staging VNet; allow space for future subnets.')
param vnetAddressPrefix string

@description('Approved frontend App Service integration CIDR; recommend /26 or larger.')
param frontendSubnetPrefix string

@description('Approved NestJS backend App Service integration CIDR; recommend /26 or larger.')
param backendSubnetPrefix string

@description('Approved Idea Engine App Service integration CIDR; recommend /26 or larger.')
param ideaEngineSubnetPrefix string

@description('Approved private endpoint subnet CIDR; sized for planned endpoints and growth.')
param privateEndpointsSubnetPrefix string

@description('Approved dedicated APIM Standard v2 subnet CIDR; /24 recommended. No other workloads.')
param apimIntegrationSubnetPrefix string

param environment 'staging' | 'production'

var environmentCode = environment == 'staging' ? 'stg' : 'prd'
var suffix = uniqueString(resourceGroup().id, 'sybte-${environmentCode}')
var tags = {
  project: 'SYBTE'
  environment: environment
  managedBy: 'Bicep'
}
var appSubnets = [
  {
    name: 'snet-frontend-integration'
    prefix: frontendSubnetPrefix
  }
  {
    name: 'snet-backend-integration'
    prefix: backendSubnetPrefix
  }
  {
    name: 'snet-idea-engine-integration'
    prefix: ideaEngineSubnetPrefix
  }
]

resource apimNsg 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: 'nsg-sybte-${environmentCode}-apim-${suffix}'
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'AllowAzureKeyVaultHttps'
        properties: {
          priority: 100
          direction: 'Outbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          destinationAddressPrefix: 'AzureKeyVault'
          destinationPortRange: '443'
        }
      }
    ]
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: 'vnet-sybte-${environmentCode}-${suffix}'
  location: location
  tags: tags
  properties: {
    privateEndpointVNetPolicies: 'Disabled'
    addressSpace: {
      addressPrefixes: [
        vnetAddressPrefix
      ]
    }
  }
}

resource integrationSubnets 'Microsoft.Network/virtualNetworks/subnets@2024-05-01' = [for subnet in appSubnets: {
  parent: vnet
  name: subnet.name
  properties: {
    addressPrefix: subnet.prefix
    privateEndpointNetworkPolicies: 'Disabled'
    delegations: [
      {
        name: 'app-service-integration'
        properties: {
          serviceName: 'Microsoft.Web/serverFarms'
        }
      }
    ]
  }
}]

resource apimSubnet 'Microsoft.Network/virtualNetworks/subnets@2024-05-01' = {
  parent: vnet
  name: 'snet-apim-integration'
  properties: {
    addressPrefix: apimIntegrationSubnetPrefix
    privateEndpointNetworkPolicies: 'Disabled'
    networkSecurityGroup: {
      id: apimNsg.id
    }
    delegations: [
      {
        name: 'apim-standard-v2-integration'
        properties: {
          serviceName: 'Microsoft.Web/serverFarms'
        }
      }
    ]
  }
}

resource endpointSubnet 'Microsoft.Network/virtualNetworks/subnets@2024-05-01' = {
  parent: vnet
  name: 'snet-private-endpoints'
  properties: {
    addressPrefix: privateEndpointsSubnetPrefix
    privateEndpointNetworkPolicies: 'Enabled'
  }
}

output vnetResourceId string = vnet.id
output frontendIntegrationSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnet.name, 'snet-frontend-integration')
output backendIntegrationSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnet.name, 'snet-backend-integration')
output ideaEngineIntegrationSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnet.name, 'snet-idea-engine-integration')
output privateEndpointsSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnet.name, 'snet-private-endpoints')
output apimIntegrationSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnet.name, 'snet-apim-integration')
