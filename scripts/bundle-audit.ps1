# Check only the actual served fictional local HTML/JS, never print secret values.
$ErrorActionPreference='Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
$envData=@{}
foreach($f in @('.env','.env.db')){foreach($line in Get-Content -LiteralPath $f){if($line -match '^([A-Z_][A-Z0-9_]*)=(.*)$'){$key=$Matches[1];$value=$Matches[2].Trim().Trim('"').Trim("'");$envData[$key]=$value}}}
$auth=@{Authorization=('Basic '+[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes('alice:'+$envData.ALICE_PASSWORD)))}
$secrets=@($envData.Keys|Where-Object{$_ -match 'PASSWORD|SECRET|TOKEN|KEY'}|ForEach-Object{$envData[$_]}|Where-Object{$_.Length -ge 4})
$results=foreach($path in @('/','/jobs.js')){
  $r=Invoke-WebRequest -Uri ("http://127.0.0.1:8081"+$path) -Headers $auth -SkipHttpErrorCheck -TimeoutSec 15
  $body=if($r.Content -is [byte[]]){[Text.Encoding]::UTF8.GetString($r.Content)}else{[string]$r.Content}
  $count=0;foreach($value in $secrets){if($body.Contains($value)){$count++}}
  $routes=@([regex]::Matches($body,'/api/[a-zA-Z0-9/_-]+')|ForEach-Object Value|Sort-Object -Unique)
  [pscustomobject]@{ServedPath=$path;HttpStatus=$r.StatusCode;Bytes=[Text.Encoding]::UTF8.GetByteCount($body);PublicApiRoutes=$routes;LiteralLocalCredentialMatches=$count;AbsoluteLoopbackApiUrlFound=($body -match 'https?://(?:localhost|127\.0\.0\.1)(?::\d+)?/api')}
}
$results|ConvertTo-Json -Depth 6
if($results|Where-Object{$_.HttpStatus -ne 200 -or $_.LiteralLocalCredentialMatches -ne 0 -or $_.AbsoluteLoopbackApiUrlFound}){exit 1}
