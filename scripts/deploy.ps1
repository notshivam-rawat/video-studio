param([Parameter(Mandatory=$true)][ValidatePattern('^[a-zA-Z0-9_.-]+$')][string]$Tag)
$ErrorActionPreference='Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
$env:STUDIO_TAG=$Tag
docker compose config --quiet
if($LASTEXITCODE -ne 0){throw 'Invalid configuration'}
docker compose build api
if($LASTEXITCODE -ne 0){throw 'Build failed; running services unchanged'}
docker compose up -d --no-build --wait
if($LASTEXITCODE -ne 0){throw 'Deployment failed; use rollback with the previous known tag'}
Write-Host "Deployed $Tag. Run verification before promoting."
