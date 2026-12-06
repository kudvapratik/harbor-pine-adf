using '../main.bicep'

param env = 'nonprod'
param location = 'centralus'
param regionCode = 'cus'

param entraAdminObjectId = readEnvironmentVariable('HP_ADMIN_OBJECT_ID')
param entraAdminLogin = readEnvironmentVariable('HP_ADMIN_LOGIN')
param clientIpAddress = readEnvironmentVariable('HP_CLIENT_IP', '')
