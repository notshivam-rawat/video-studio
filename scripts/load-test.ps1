param(
  [ValidateSet('baseline','after','balanced')][string]$Phase,
  [string]$ImageTag='loadtest'
)
$ErrorActionPreference='Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
$phaseName="studio-load-$Phase"
$env:STUDIO_TAG=$ImageTag
$env:API_PORT='18080'
$env:DB_PORT='15433'
$env:LOAD_WORKER_CONCURRENCY=switch($Phase){'baseline'{'1'} 'after'{'3'} 'balanced'{'2'}}
$line=Get-Content -LiteralPath '.env' | Where-Object {$_ -match '^STUDIO_LOAD_PASSWORD='} | Select-Object -First 1
if(-not $line){throw 'Run setup.ps1 to generate synthetic load password'}
$env:LOAD_PASSWORD=($line -split '=',2)[1].Trim()
$root=(Get-Location).Path
$out=Join-Path $root 'evidence\load'
if(-not(Test-Path -LiteralPath $out)){New-Item -ItemType Directory -Path $out | Out-Null}
$artifact=Join-Path $out "$Phase-summary.json"
if(Test-Path -LiteralPath $artifact){throw 'Existing phase results; do not overwrite'}
$compose=@('compose','-p',$phaseName,'-f','compose.yaml','-f','compose.load.yaml')
if(@(docker @compose ps -q -a).Count -gt 0){throw 'This phase has an existing stack; use fresh phase for comparable runs'}
try {
  docker @compose up -d --no-build --wait --wait-timeout 180
  if($LASTEXITCODE -ne 0){throw 'Isolated stack startup failed'}
  $ready=$false
  foreach($attempt in 1..60){try{if((Invoke-WebRequest -Uri 'http://127.0.0.1:18080/api/ping' -TimeoutSec 3).StatusCode -eq 200){$ready=$true;break}}catch{}; Start-Sleep -Seconds 2}
  if(-not $ready){throw 'API failed readiness'}
  docker @compose exec -T db psql -U postgres -d videostudio -c "SELECT count(*) AS fictional_users FROM studio_users WHERE login LIKE 'load%';"
  if($LASTEXITCODE -ne 0){throw 'Fixture check failed'}
  $started=Get-Date
  docker run --rm --network "${phaseName}_default" -e LOAD_PASSWORD -e BASE_URL=http://api:8080 -v "${root}\load:/load:ro" -v "${out}:/out" grafana/k6:0.57.0 run --summary-export="/out/$Phase-summary.json" /load/generate.js 2>&1 | Tee-Object -FilePath (Join-Path $out "$Phase-k6.txt")
  $k6=$LASTEXITCODE
  $remaining=65-[int]((Get-Date)-$started).TotalSeconds
  if($remaining -gt 0){Start-Sleep -Seconds $remaining}
  @("Phase=$Phase","Worker concurrency=$env:LOAD_WORKER_CONCURRENCY","Image=$ImageTag","Elapsed seconds=$([int]((Get-Date)-$started).TotalSeconds)","k6 exit=$k6") | Set-Content -LiteralPath (Join-Path $out "$Phase-queue.txt") -Encoding utf8
  docker @compose exec -T db psql -U postgres -d videostudio -c "SELECT state,count(*) FROM video_jobs WHERE owner_name LIKE 'load%' GROUP BY state ORDER BY state;" | Tee-Object -FilePath (Join-Path $out "$Phase-queue.txt") -Append
  docker @compose exec -T mq rabbitmqctl list_queues name messages_ready messages_unacknowledged consumers | Tee-Object -FilePath (Join-Path $out "$Phase-queue.txt") -Append
  if($k6 -ne 0){Write-Warning 'k6 threshold failed; preserve actual evidence'}
} finally {
  docker @compose stop
  Remove-Item Env:LOAD_PASSWORD -ErrorAction SilentlyContinue
}
