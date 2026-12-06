# jcode token-plan — evidence-based verification (see README.md §검증)
# Judges by real inference, NOT by `jcode auth-test` (its /models probe omits the bearer header).
param(
    [Parameter(Mandatory)][string]$ApiKey,
    [string]$BaseUrl = 'https://token-plan.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1',
    [string]$Profile = 'token-plan'
)
$ErrorActionPreference = 'Continue'
$results = @()

# E1: models endpoint (direct, bypasses jcode)
try {
    $m = Invoke-RestMethod -Uri "$BaseUrl/models" -Headers @{ Authorization = "Bearer $ApiKey" }
    $ids = @($m.data | ForEach-Object { $_.id })
    $results += [pscustomobject]@{ Evidence = 'GET /models (curl direct)'; Pass = ($ids.Count -gt 0); Detail = "$($ids.Count) models" }
} catch {
    $results += [pscustomobject]@{ Evidence = 'GET /models (curl direct)'; Pass = $false; Detail = $_.Exception.Message }
}

$jcode = (Get-Command jcode -ErrorAction SilentlyContinue).Source
if (-not $jcode) { $jcode = Join-Path $env:LOCALAPPDATA 'jcode\bin\jcode.exe' }

# E2: flash round-trip
$out = & $jcode --provider-profile $Profile run 'Reply exactly SETUP_OK' 2>&1 | Out-String
$results += [pscustomobject]@{ Evidence = "run via profile '$Profile' (flash)"; Pass = ($out -match 'SETUP_OK'); Detail = if ($out -match 'Tokens.*(upload: \d+ download: \d+)') { $Matches[1] } else { 'no SETUP_OK' } }

# E3: max round-trip (if listed)
if ($ids -contains 'qwen3.8-max') {
    $out2 = & $jcode --provider-profile $Profile -m qwen3.8-max run 'Reply exactly MAX_MODEL_ALIVE' 2>&1 | Out-String
    $results += [pscustomobject]@{ Evidence = 'run -m qwen3.8-max'; Pass = ($out2 -match 'MAX_MODEL_ALIVE'); Detail = 'exact-match reply' }
}

# E4: router resolution
$cur = & $jcode provider current 2>&1 | Out-String
$results += [pscustomobject]@{ Evidence = 'provider current'; Pass = ($cur -match "resolved_provider\s+(\S+)"); Detail = ($cur -split "`n" | Where-Object { $_ -match 'resolved_provider' }) -join '' }

# E5: key never in shell history file (informational)
$envFile = Join-Path $env:APPDATA 'jcode\provider-token-plan.env'
$results += [pscustomobject]@{ Evidence = 'key storage'; Pass = (Test-Path $envFile); Detail = $envFile }

$results | Format-Table -AutoSize
if (@($results | Where-Object { -not $_.Pass }).Count -eq 0) { Write-Host 'ALL PASS' -ForegroundColor Green } else { Write-Host 'FAILURES ABOVE' -ForegroundColor Red; exit 1 }
