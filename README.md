# Harbor & Pine: Azure data engineering portfolio

Metadata-driven Azure Data Factory framework over a fictional outdoor retailer, with multiple
source systems (Azure SQL, Oracle, blob storage, file share, CSV, Excel, XML, JSON, REST APIs, streaming).

## Infrastructure (Phase 0)

```
infra/
  modules/      storage, keyvault, datafactory, sql   (shared by both stacks)
  platform/     data platform, one deployment per env: dev | test | prod
  sources/      "other teams'" source systems: nonprod (dev + test read it) | prod
deploy.ps1      wrapper: sets your identity and IP, runs what-if or create
```

### What gets created (dev shown, Central US)

| Resource | Name |
|---|---|
| Resource group | `rg-hpdata-dev-cus` |
| Data factory (system managed identity) | `adf-hpdata-dev-cus-<token>` |
| ADLS Gen2 lake: bronze, silver, gold, quarantine | `sthpdatadevcus<token>` |
| Key Vault (RBAC) | `kv-hpdata-dev-cus-<token>` |
| SQL server, Entra-only auth | `sql-hpdata-dev-cus-<token>` |
| Free serverless DBs | `sqldb-control`, `sqldb-serving` |
| Sources RG | `rg-hpsrc-nonprod-cus` |
| Source files: pos/supplier/loyalty-inbound + `finance` share | `sthpsrcnonprodcus<token>` |
| Source SQL | `sql-hpsrc-nonprod-cus-<token>` / `sqldb-ecommerce` |

`<token>` is the first 4 chars of `uniqueString(subscription().id)`: stable, unique to your subscription.

Role assignments: ADF identity gets Storage Blob Data Contributor on the lake and Key Vault Secrets User;
you get Storage Blob Data Contributor and Key Vault Secrets Officer.

### Deploy

```powershell
az login
az account set --subscription "<your subscription>"

./deploy.ps1 -Stack platform -Target dev -WhatIf
./deploy.ps1 -Stack platform -Target dev
./deploy.ps1 -Stack sources  -Target nonprod
```

Deploy test, prod and prod sources later (Phase 2). Free SQL DB budget: 8 of the 10 allowed
once everything exists.

### Check the free SQL offer applied

```powershell
az sql db show -g rg-hpdata-dev-cus -s <server> -n sqldb-control `
  --query "{free:useFreeLimit, onExhaust:freeLimitExhaustionBehavior, sku:currentSku.name}"
```

Expect `free: true`, `onExhaust: AutoPause`. If not, delete that DB before the month racks up charges.

### Teardown

```powershell
az group delete -n rg-hpdata-dev-cus --yes
az keyvault purge -n kv-hpdata-dev-cus-<token>   # frees the name; purge protection is deliberately off
```
