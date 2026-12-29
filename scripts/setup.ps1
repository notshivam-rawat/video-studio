$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
function New-Secret { $bytes = New-Object byte[] 24; [Security.Cryptography.RandomNumberGenerator]::Fill($bytes); [Convert]::ToHexString($bytes).ToLowerInvariant() }
if (-not (Test-Path -LiteralPath '.env')) {
  @('APP_DB_PASSWORD','WORKER_DB_PASSWORD','MQ_PASSWORD','ALICE_PASSWORD','BOB_PASSWORD') | ForEach-Object { "$($_)=$(New-Secret)" } | Set-Content -LiteralPath '.env' -Encoding ascii
  Write-Host 'Created local .env; values are not printed.'
} else { Write-Host 'Existing .env kept unchanged.' }
if (-not (Test-Path -LiteralPath '.env.db')) {
  "POSTGRES_PASSWORD=$(New-Secret)" | Set-Content -LiteralPath '.env.db' -Encoding ascii
  Write-Host 'Created local .env.db.'
} else { Write-Host 'Existing .env.db kept unchanged.' }
foreach ($key in @('GRAFANA_PASSWORD','STUDIO_LOAD_PASSWORD','BOT_CHALLENGE_SECRET')) {
  if(-not (Select-String -LiteralPath '.env' -Pattern ("^"+$key+"=") -Quiet)) {
    Add-Content -LiteralPath '.env' -Value ("`n"+$key+"="+(New-Secret)) -Encoding ascii
  }
}
docker compose config --quiet
if ($LASTEXITCODE -ne 0) { throw 'Invalid Compose configuration' }
