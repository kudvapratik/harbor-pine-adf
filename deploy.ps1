<#
.SYNOPSIS
  Deploys one Harbor & Pine stack to one environment.

.EXAMPLE
  ./deploy.ps1 -Stack platform -Target dev -WhatIf   # preview changes
  ./deploy.ps1 -Stack platform -Target dev           # deploy
  ./deploy.ps1 -Stack sources  -Target nonprod
#>
param(
    [Parameter(Mandatory)][ValidateSet('platform', 'sources')]
    [string]$Stack,

    [Parameter(Mandatory)][ValidateSet('dev', 'test', 'prod', 'nonprod')]
    [string]$Target,

    [switch]$WhatIf
)

$ErrorActionPreference = 'Stop'

if ($Stack -eq 'platform' -and $Target -eq 'nonprod') { throw "platform targets are dev, test or prod" }
if ($Stack -eq 'sources' -and $Target -in 'dev', 'test') { throw "sources targets are nonprod or prod" }

# Who is deploying: becomes SQL Entra admin, Key Vault secrets officer, storage contributor.
$me = az ad signed-in-user show --query "{id:id, upn:userPrincipalName}" -o json | ConvertFrom-Json
if (-not $me) { throw "Not signed in. Run 'az login' first." }

$env:HP_ADMIN_OBJECT_ID = $me.id
$env:HP_ADMIN_LOGIN     = $me.upn

# Your public IP, for the SQL firewall rule. Skipped quietly if the lookup fails.
try   { $env:HP_CLIENT_IP = (Invoke-RestMethod -Uri 'https://api.ipify.org' -TimeoutSec 10).Trim() }
catch { $env:HP_CLIENT_IP = '' ; Write-Warning "Could not detect public IP; no client firewall rule will be added." }

$paramFile = Join-Path $PSScriptRoot "infra/$Stack/params/$Target.bicepparam"
$action    = if ($WhatIf) { 'what-if' } else { 'create' }
$name      = "$Stack-$Target-$(Get-Date -Format 'yyyyMMddHHmmss')"

Write-Host "az deployment sub $action  ($Stack / $Target)  as $($me.upn)  client IP: $($env:HP_CLIENT_IP)" -ForegroundColor Cyan

az deployment sub $action --name $name --location centralus --parameters $paramFile
if ($LASTEXITCODE -ne 0) { throw "Deployment failed." }
