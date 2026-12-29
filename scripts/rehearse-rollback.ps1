param([string]$NewTag='release-2',[string]$OldTag='dev')
$ErrorActionPreference='Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
if($NewTag -eq $OldTag){throw 'Distinct tags required'}
foreach($tag in @($NewTag,$OldTag)){docker image inspect "videostudio:$tag" --format '{{.Id}}'; if($LASTEXITCODE -ne 0){throw "Missing image $tag"}}
function Test-Readiness([string]$Tag){
  $ready=$false
  for($i=0;$i -lt 90;$i++){
    try{$h=Invoke-RestMethod -Uri 'http://127.0.0.1:8080/actuator/health' -TimeoutSec 5; $p=Invoke-WebRequest -Uri 'http://127.0.0.1:8080/api/ping' -TimeoutSec 5; if($h.status -eq 'UP' -and $p.StatusCode -eq 200){$ready=$true;break}}catch{}
    Start-Sleep -Seconds 2
  }
  if(-not $ready){throw "$Tag health unavailable"}
  $id=docker compose ps -q api
  $actual=docker inspect $id --format '{{.Config.Image}} {{.Image}}'
  if($LASTEXITCODE -ne 0 -or -not $actual.StartsWith("videostudio:${Tag} ")){throw "Unexpected running tag: $actual"}
  Write-Output "[$((Get-Date).ToString('o'))] $Tag verified: /actuator/health UP, /api/ping 200; image=$actual"
}
$env:STUDIO_TAG=$NewTag
docker compose up -d --no-build --wait --wait-timeout 180 api worker
if($LASTEXITCODE -ne 0){throw 'New image deployment failed'}
Test-Readiness $NewTag
& ./scripts/rollback.ps1 -Tag $OldTag
Test-Readiness $OldTag
$env:STUDIO_TAG=$NewTag
docker compose up -d --no-build --wait --wait-timeout 180 api worker
if($LASTEXITCODE -ne 0){throw 'Restoring new image failed'}
Test-Readiness $NewTag
Write-Output 'Named volumes preserved. No volume deletion or destructive schema migration.'
