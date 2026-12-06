// Data factory with a system-assigned managed identity.
// Git integration is added to the dev factory in Phase 2, not here.

param name string
param location string
param tags object = {}

resource adf 'Microsoft.DataFactory/factories@2018-06-01' = {
  name: name
  location: location
  tags: tags
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    publicNetworkAccess: 'Enabled'
  }
}

output id string = adf.id
output name string = adf.name
output principalId string = adf.identity.principalId
