// Harbor & Pine "other teams'" source systems: nonprod (read by dev and test) or prod.
// E-commerce Azure SQL database, plus a storage account with inbound containers
// for POS, supplier and loyalty files and the finance file share.
// Oracle runs on your machine (Phase 4); the carrier API Function app joins this group in Phase 5.

targetScope = 'subscription'

@allowed(['nonprod', 'prod'])
param env string

param location string = 'eastus'
param regionCode string = 'eus'
param workload string = 'hpsrc'

param entraAdminObjectId string
param entraAdminLogin string
param clientIpAddress string = ''

var token = take(uniqueString(subscription().id), 4)

var tags = {
  env: env
  workload: workload
  owner: entraAdminLogin
  project: 'harbor-and-pine'
}

var names = {
  rg: 'rg-${workload}-${env}-${regionCode}'
  storage: 'st${workload}${env}${regionCode}${token}'
  sql: 'sql-${workload}-${env}-${regionCode}-${token}'
}

var roles = {
  storageBlobDataContributor: 'ba92f5b4-2d11-453d-a403-e96b0029c9fe'
}

resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: names.rg
  location: location
  tags: tags
}

module files '../modules/storage.bicep' = {
  scope: rg
  name: 'srcfiles-${env}'
  params: {
    name: names.storage
    location: location
    tags: tags
    isHnsEnabled: false // a plain blob account, like a typical app team's drop zone
    containers: [
      'pos-inbound'
      'supplier-inbound'
      'loyalty-inbound'
    ]
    fileShares: [
      'finance'
    ]
    roleAssignments: [
      {
        principalId: entraAdminObjectId
        principalType: 'User'
        roleDefinitionId: roles.storageBlobDataContributor
      }
    ]
  }
}

module sql '../modules/sql.bicep' = {
  scope: rg
  name: 'srcsql-${env}'
  params: {
    serverName: names.sql
    location: location
    tags: tags
    databases: [
      'sqldb-ecommerce'
    ]
    entraAdminLogin: entraAdminLogin
    entraAdminObjectId: entraAdminObjectId
    clientIpAddress: clientIpAddress
  }
}

output resourceGroup string = rg.name
output filesAccount string = files.outputs.name
output sqlServerFqdn string = sql.outputs.serverFqdn
