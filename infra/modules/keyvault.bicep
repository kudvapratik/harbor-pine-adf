// Key Vault using Azure RBAC (no access policies).

@minLength(3)
@maxLength(24)
param name string
param location string
param tags object = {}

@description('Role assignments on this vault: [{ principalId, principalType, roleDefinitionId }].')
param roleAssignments array = []

resource kv 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: name
  location: location
  tags: tags
  properties: {
    tenantId: subscription().tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: 7 // the minimum; only settable at creation
    // enablePurgeProtection deliberately NOT set. Once true it can never be turned off,
    // and setting it to false explicitly is rejected. Leaving it unset keeps teardown and
    // name reuse possible (az keyvault purge) for this portfolio.
    publicNetworkAccess: 'Enabled'
  }
}

resource rbac 'Microsoft.Authorization/roleAssignments@2022-04-01' = [for ra in roleAssignments: {
  scope: kv
  name: guid(kv.id, ra.principalId, ra.roleDefinitionId)
  properties: {
    principalId: ra.principalId
    principalType: ra.principalType
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', ra.roleDefinitionId)
  }
}]

output id string = kv.id
output name string = kv.name
output uri string = kv.properties.vaultUri
