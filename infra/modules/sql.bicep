// Logical SQL server (Entra ID only auth) with free-offer serverless databases.
// Free offer: up to 10 DBs per subscription, all in one region, 100k vCore seconds
// and 32 GB each per month. AutoPause means a DB pauses instead of billing you
// when its monthly allowance runs out.

param serverName string
param location string
param tags object = {}

@description('Database names to create on this server, each using the free offer.')
param databases array

@description('Display name for the Entra admin (your UPN is fine).')
param entraAdminLogin string

@description('Object ID of the Entra admin user.')
param entraAdminObjectId string

@description('Optional public IP allowed through the firewall, so you can connect from SSMS or VS Code.')
param clientIpAddress string = ''

resource server 'Microsoft.Sql/servers@2023-08-01-preview' = {
  name: serverName
  location: location
  tags: tags
  properties: {
    minimalTlsVersion: '1.2'
    publicNetworkAccess: 'Enabled'
    administrators: {
      administratorType: 'ActiveDirectory'
      principalType: 'User'
      login: entraAdminLogin
      sid: entraAdminObjectId
      tenantId: subscription().tenantId
      azureADOnlyAuthentication: true // no SQL logins at all
    }
  }
}

// 0.0.0.0 - 0.0.0.0 is the special "allow Azure services" rule, needed for the
// ADF Azure integration runtime. Broad but standard; tighten it in a later phase.
resource allowAzure 'Microsoft.Sql/servers/firewallRules@2023-08-01-preview' = {
  parent: server
  name: 'AllowAllWindowsAzureIps'
  properties: {
    startIpAddress: '0.0.0.0'
    endIpAddress: '0.0.0.0'
  }
}

resource allowClient 'Microsoft.Sql/servers/firewallRules@2023-08-01-preview' = if (!empty(clientIpAddress)) {
  parent: server
  name: 'AllowDeployerClientIp'
  properties: {
    startIpAddress: clientIpAddress
    endIpAddress: clientIpAddress
  }
}

resource dbs 'Microsoft.Sql/servers/databases@2023-08-01-preview' = [for db in databases: {
  parent: server
  name: db
  location: location
  tags: tags
  sku: {
    name: 'GP_S_Gen5'
    tier: 'GeneralPurpose'
    family: 'Gen5'
    capacity: 2
  }
  properties: {
    useFreeLimit: true
    freeLimitExhaustionBehavior: 'AutoPause'
    autoPauseDelay: 60 // minutes idle before pausing; lower = fewer vCore seconds burned
    minCapacity: json('0.5')
    maxSizeBytes: 34359738368 // 32 GB, the free limit
    requestedBackupStorageRedundancy: 'Local'
    zoneRedundant: false
  }
}]

output serverName string = server.name
output serverFqdn string = server.properties.fullyQualifiedDomainName
