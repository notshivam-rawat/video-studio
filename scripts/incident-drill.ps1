# Run with normal monitoring overlay healthy. Only a test-only fixture and probe are changed.
$ErrorActionPreference='Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
$base=@('compose','-f','compose.yaml','-f','compose.monitoring.yaml')
$fixture=@('compose','-f','compose.yaml','-f','compose.monitoring.yaml','--profile','incident-drill')
$folder='evidence/monitoring'
$file=Join-Path $folder '06-exact-frontend-incident.json'
if(Test-Path -LiteralPath $file){throw 'Existing incident evidence'}
$before=Invoke-RestMethod -Uri 'http://127.0.0.1:9090/api/v1/query?query=studio_frontend_contract_ok' -TimeoutSec 15
if($before.data.result[0].value[1] -ne '1'){throw 'Normal probe must be healthy before drill'}
try{
  docker @fixture up -d --no-build --no-deps --wait incident-fixture
  if($LASTEXITCODE -ne 0){throw 'Fixture failed'}
  docker @fixture exec -T incident-fixture python -c "import urllib.request as u; print('Fixture ping:',u.urlopen('http://127.0.0.1:9110/api/ping').read().decode()); print('Fixture JS:',u.urlopen('http://127.0.0.1:9110/jobs.js').read().decode())"
  if($LASTEXITCODE -ne 0){throw 'Fixture readiness failed'}
  $start=Get-Date
  $env:SMOKE_BASE_URL='http://incident-fixture:9110'
  docker @base up -d --no-deps --no-build --force-recreate smoke
  if($LASTEXITCODE -ne 0){throw 'Probe switch failed'}
  $fired=$false
  for($i=0;$i -lt 20;$i++){
    Start-Sleep -Seconds 10
    try{$r=Invoke-RestMethod -Uri 'http://127.0.0.1:9090/api/v1/alerts' -TimeoutSec 10;$a=@($r.data.alerts|Where-Object{$_.labels.alertname -eq 'FrontendJourneyBroken' -and $_.state -eq 'firing'});if($a.Count){$fired=$true;break}}catch{}
  }
  if(-not $fired){throw 'Incident alert not observed'}
  $elapsed=[int]((Get-Date)-$start).TotalSeconds
  $out=[pscustomobject]@{Test='Isolated served frontend calls http://localhost:8000/api/generate, while fixture ping is healthy';Started=$start.ToString('o');Observed=(Get-Date).ToString('o');ElapsedSeconds=$elapsed;Alerts=$a}
  $json=$out|ConvertTo-Json -Depth 10; [IO.File]::WriteAllText((Join-Path (Get-Location) $file),$json,[Text.UTF8Encoding]::new($false)); $json
  $chrome='C:\Program Files\Google\Chrome\Application\chrome.exe'
  if(Test-Path -LiteralPath $chrome){
     Start-Process -FilePath $chrome -ArgumentList @('--new-window','http://127.0.0.1:9090/alerts') -WindowStyle Normal
     $shot=Join-Path (Get-Location) 'evidence\monitoring\06-exact-frontend-incident.png'
     $profile=Join-Path $env:TEMP ('videostudio-incident-browser-'+[guid]::NewGuid().ToString('N'))
     & $chrome --headless=new --disable-gpu --no-first-run --window-size=1365,768 --virtual-time-budget=10000 ('--user-data-dir='+$profile) ('--screenshot='+$shot) 'http://127.0.0.1:9090/alerts' 2>$null
     Start-Sleep -Seconds 10
  }
}finally{
  Remove-Item Env:SMOKE_BASE_URL -ErrorAction SilentlyContinue
  docker @base up -d --no-deps --no-build --force-recreate smoke
  docker @fixture stop incident-fixture
  Write-Output 'Restored normal synthetic check; isolated fixture stopped.'
}
