// Harbor & Pine data platform: one environment (dev, test or prod) per deployment.
// Creates the resource group, lake storage, Key Vault, data factory and SQL server
// with control and serving databases, plus the role assignments ADF needs.

targetScope = 'subscription'

@allowed(['dev', 'test', 'prod'])
param env string

param location string = 'eastus'

@description('Short region code used in names.')
param regionCode string = 'eus'

param workload string = 'hpdata'

@description('Object ID of your Entra user: SQL admin, Key Vault secrets officer, lake contributor.')
param entraAdminObjectId string

@description('Your UPN, used as the SQL Entra admin display name.')
param entraAdminLogin string

@description('Your public IP for the SQL firewall. Empty = no client rule.')
param clientIpAddress string = ''

// Stable per subscription, so names never change between deployments.
var token = take(uniqueString(subscription().id), 4)

var tags = {
  env: env
  workload: workload
  owner: entraAdminLogin
  project: 'harbor-and-pine'
}

var names = {
  rg: 'rg-${workload}-${env}-${regionCode}'
  adf: 'adf-${workload}-${env}-${regionCode}-${token}'
  storage: 'st${workload}${env}${regionCode}${token}'
  keyVault: 'kv-${workload}-${env}-${regionCode}-${token}'
  sql: 'sql-${workload}-${env}-${regionCode}-${token}'
}

// Built-in role definition IDs
var roles = {
  storageBlobDataContributor: 'ba92f5b4-2d11-453d-a403-e96b0029c9fe'
  keyVaultSecretsUser: '4633458b-17de-408a-b874-0445c86b69e6'
  keyVaultSecretsOfficer: 'b86a8fe4-44ce-4948-aee5-eccb2c155cd7'
}

resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: names.rg
  location: location
  tags: tags
}

module adf '../modules/datafactory.bicep' = {
  scope: rg
  name: 'adf-${env}'
  params: {
    name: names.adf
    location: location
    tags: tags
  }
}

module lake '../modules/storage.bicep' = {
  scope: rg
  name: 'lake-${env}'
  params: {
    name: names.storage
    location: location
    tags: tags
    isHnsEnabled: true
    containers: [
      'bronze'
      'silver'
      'gold'
      'quarantine'
    ]
    roleAssignments: [
      {
        principalId: adf.outputs.principalId
        principalType: 'ServicePrincipal'
        roleDefinitionId: roles.storageBlobDataContributor
      }
      {
        principalId: entraAdminObjectId
        principalType: 'User'
        roleDefinitionId: roles.storageBlobDataContributor
      }
    ]
  }
}

module kv '../modules/keyvault.bicep' = {
  scope: rg
  name: 'kv-${env}'
  params: {
    name: names.keyVault
    location: location
    tags: tags
    roleAssignments: [
      {
        principalId: adf.outputs.principalId
        principalType: 'ServicePrincipal'
        roleDefinitionId: roles.keyVaultSecretsUser
      }
      {
        principalId: entraAdminObjectId
        principalType: 'User'
        roleDefinitionId: roles.keyVaultSecretsOfficer
      }
    ]
  }
}

module sql '../modules/sql.bicep' = {
  scope: rg
  name: 'sql-${env}'
  params: {
    serverName: names.sql
    location: location
    tags: tags
    databases: [
      'sqldb-control'
      'sqldb-serving'
    ]
    entraAdminLogin: entraAdminLogin
    entraAdminObjectId: entraAdminObjectId
    clientIpAddress: clientIpAddress
  }
}

output resourceGroup string = rg.name
output dataFactory string = adf.outputs.name
output dataFactoryPrincipalId string = adf.outputs.principalId
output lakeAccount string = lake.outputs.name
output lakeDfsEndpoint string = lake.outputs.dfsEndpoint
output keyVaultUri string = kv.outputs.uri
output sqlServerFqdn string = sql.outputs.serverFqdn
