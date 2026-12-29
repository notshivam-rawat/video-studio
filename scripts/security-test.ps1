param([string]$Direct='http://127.0.0.1:8080',[string]$Edge='http://127.0.0.1:8081')
# PowerShell 7; only test the local fictional service. No credentials printed.
$ErrorActionPreference='Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
if($Direct -notmatch '^http://127\.0\.0\.1:\d+$' -or $Edge -notmatch '^http://127\.0\.0\.1:\d+$'){throw 'Local loopback targets only'}
$envData=@{}
Get-Content -LiteralPath '.env' | ForEach-Object {if($_ -match '^([A-Z_][A-Z0-9_]*)=(.*)$'){$envData[$Matches[1]]=$Matches[2].Trim().Trim('"').Trim("'")}}
function Auth($name,$password) { @{Authorization=('Basic '+[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("$name`:$password")))} }
function Call($url,$headers=@{}) { (Invoke-WebRequest -UseBasicParsing -Uri $url -Headers $headers -SkipHttpErrorCheck -MaximumRedirection 0 -ErrorAction SilentlyContinue).StatusCode }
$alice=Auth 'alice' $envData.ALICE_PASSWORD
$bob=Auth 'bob' $envData.BOB_PASSWORD
# Exact fictional job established by original evidence.
$id='8e2eac98-785a-43b0-8afb-2efb95df1068'
[pscustomobject]@{Test='Owner access';Status=(Call "$Direct/api/jobs/$id" $alice);Expected=200}
[pscustomobject]@{Test='Cross-owner';Status=(Call "$Direct/api/jobs/$id" $bob);Expected=404}
[pscustomobject]@{Test='Metrics direct (local debug only)';Status=(Call "$Direct/actuator/prometheus");Expected=200}
[pscustomobject]@{Test='Metrics blocked at edge';Status=(Call "$Edge/actuator/prometheus");Expected=404}
[pscustomobject]@{Test='Dot env path blocked';Status=(Call "$Edge/.env");Expected=404}
# Controlled bounded burst of read-only ping requests; no job or credit mutations.
foreach($base in @($Direct,$Edge)){
  $r=1..40 | ForEach-Object -Parallel {try{(Invoke-WebRequest -Uri "$using:base/api/ping" -SkipHttpErrorCheck -TimeoutSec 5).StatusCode}catch{'ERROR'}} -ThrottleLimit 12
  $label=if($base -eq $Direct){'Direct before edge'}else{'Edge after control'}
  $r|Group-Object|ForEach-Object{[pscustomobject]@{Test=$label;Status=$_.Name;Count=$_.Count}}
}
