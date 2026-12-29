param([Parameter(Mandatory=$true)][ValidatePattern('^[a-zA-Z0-9_.-]+$')][string]$Tag)
$ErrorActionPreference='Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
docker image inspect "videostudio:$Tag" --format '{{.Id}}'
if($LASTEXITCODE -ne 0){throw 'Known previous image not found; rollback aborted'}
$env:STUDIO_TAG=$Tag
docker compose up -d --no-build --wait api worker
if($LASTEXITCODE -ne 0){throw 'Rollback failed'}
Write-Host "Rolled back application to $Tag; database volumes preserved."
