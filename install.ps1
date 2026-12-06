#Requires -Version 5.1
# jcode + Alibaba Cloud Model Studio token-plan — Windows installer
# Verifies by real inference round-trip, not by `jcode auth-test` (its /models probe is buggy).
param(
    [string]$Model = 'qwen3.8-flash',
    [string]$BaseUrl = 'https://token-plan.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1',
    [switch]$Force
)
$ErrorActionPreference = 'Stop'
$profileName = 'token-plan'

# 1) locate or install jcode -------------------------------------------------
$jcode = (Get-Command jcode -ErrorAction SilentlyContinue).Source
if (-not $jcode) {
    $candidate = Join-Path $env:LOCALAPPDATA 'jcode\bin\jcode.exe'
    if (Test-Path $candidate) { $jcode = $candidate }
}
if (-not $jcode) {
    Write-Host '[1/4] jcode not found — installing from jcode.sh (SHA256-verified)' -ForegroundColor Cyan
    Invoke-RestMethod 'https://jcode.sh/install.ps1' | Invoke-Expression
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'User') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $jcode = Join-Path $env:LOCALAPPDATA 'jcode\bin\jcode.exe'
    if (-not (Test-Path $jcode)) { throw 'jcode install failed' }
} else {
    Write-Host "[1/4] jcode found: $jcode" -ForegroundColor Green
}

# 2) ask for the key without echoing it --------------------------------------
Write-Host '[2/4] Paste your token-plan API key (sk-sp-...). Input is not displayed.' -ForegroundColor Cyan
$secure = Read-Host 'API key' -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToGlobalAllocUnicode($secure)
try { $key = [Runtime.InteropServices.Marshal]::PtrToStringUni($ptr) }
finally { [Runtime.InteropServices.Marshal]::ZeroFreeGlobalAllocUnicode($ptr) }
if ($key -notmatch '^sk-\S{10,}') {
    Remove-Variable key
    throw 'Key does not look like a token-plan key (expected sk-…).'
}

# 3) write the provider profile (key goes over stdin only) -------------------
$config = Join-Path $env:USERPROFILE '.jcode\config.toml'
$exists = (Test-Path $config) -and (Select-String -Path $config -Pattern "\[providers\.$profileName\]" -Quiet)
if ($exists -and -not $Force) {
    $answer = Read-Host "Provider profile '$profileName' exists — overwrite? (y/N)"
    if ($answer -ne 'y') { Remove-Variable key; throw 'Aborted. Re-run with -Force to overwrite.' }
}
Write-Host '[3/4] Registering provider profile…' -ForegroundColor Cyan
$addArgs = @('provider', 'add', $profileName, '--base-url', $BaseUrl,
             '--model', $Model, '--api-key-stdin', '--set-default')
if ($exists) { $addArgs += '--overwrite' }
$key | & $jcode @addArgs
Remove-Variable key

# 4) verify by real round-trip -----------------------------------------------
Write-Host '[4/4] Smoke test: one real inference round-trip…' -ForegroundColor Cyan
$out = & $jcode --provider-profile $profileName run 'Reply exactly SETUP_OK' 2>&1 | Out-String
if ($out -match 'SETUP_OK') {
    Write-Host ''
    Write-Host 'SUCCESS — jcode is wired to the token-plan endpoint.' -ForegroundColor Green
    Write-Host "Try it in Windows Terminal (NOT the legacy console):  jcode --provider-profile $profileName"
    Write-Host 'Switch models inside the TUI with /model, or launch with:  -m qwen3.8-max'
} else {
    Write-Host 'Round-trip FAILED. Output was:' -ForegroundColor Red
    Write-Host $out
    Write-Host 'Check: key valid? region reachable? Do NOT trust jcode auth-test (see README §2).' -ForegroundColor Yellow
    exit 1
}
