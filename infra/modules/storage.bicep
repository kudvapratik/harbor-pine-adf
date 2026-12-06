// Generic storage account: lake (HNS on) or source file store (HNS off).
// Optional blob containers, file shares and RBAC role assignments on the account.

@description('Globally unique, 3-24 chars, lowercase letters and digits only.')
@minLength(3)
@maxLength(24)
param name string

param location string
param tags object = {}

@description('true = ADLS Gen2 (hierarchical namespace). Cannot be changed after creation.')
param isHnsEnabled bool = false

@description('Blob container names to create.')
param containers array = []

@description('Azure Files share names to create (Standard, transaction optimized, 5 GiB quota).')
param fileShares array = []

@description('Role assignments on this account: [{ principalId, principalType, roleDefinitionId }].')
param roleAssignments array = []

resource sa 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: name
  location: location
  tags: tags
  sku: {
    name: 'Standard_LRS' // cheapest redundancy; fine for a portfolio
  }
  kind: 'StorageV2'
  properties: {
    isHnsEnabled: isHnsEnabled
    accessTier: 'Hot'
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    allowBlobPublicAccess: false
    // Left true so portal/Storage Explorer and Azure Files key auth work.
    // Revisit when you harden things: ADF itself will use managed identity on the lake.
    allowSharedKeyAccess: true
    publicNetworkAccess: 'Enabled'
  }
}

resource blobSvc 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = if (!empty(containers)) {
  parent: sa
  name: 'default'
}

resource blobContainers 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' = [for c in containers: {
  parent: blobSvc
  name: c
  properties: {
    publicAccess: 'None'
  }
}]

resource fileSvc 'Microsoft.Storage/storageAccounts/fileServices@2023-05-01' = if (!empty(fileShares)) {
  parent: sa
  name: 'default'
}

resource shares 'Microsoft.Storage/storageAccounts/fileServices/shares@2023-05-01' = [for s in fileShares: {
  parent: fileSvc
  name: s
  properties: {
    shareQuota: 5
    accessTier: 'TransactionOptimized'
  }
}]

resource rbac 'Microsoft.Authorization/roleAssignments@2022-04-01' = [for ra in roleAssignments: {
  scope: sa
  name: guid(sa.id, ra.principalId, ra.roleDefinitionId)
  properties: {
    principalId: ra.principalId
    principalType: ra.principalType
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', ra.roleDefinitionId)
  }
}]

output id string = sa.id
output name string = sa.name
output dfsEndpoint string = sa.properties.primaryEndpoints.dfs
output blobEndpoint string = sa.properties.primaryEndpoints.blob
