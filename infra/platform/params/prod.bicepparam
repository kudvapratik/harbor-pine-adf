using '../main.bicep'

param env = 'prod'
param location = 'centralus'
param regionCode = 'cus'

// Read from environment variables that deploy.ps1 sets, so no IDs end up in the public repo.
param entraAdminObjectId = readEnvironmentVariable('HP_ADMIN_OBJECT_ID')
param entraAdminLogin = readEnvironmentVariable('HP_ADMIN_LOGIN')
param clientIpAddress = readEnvironmentVariable('HP_CLIENT_IP', '')
