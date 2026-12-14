param(
    [ValidateSet("api", "coding")]
    [string]$Mode = "api",
    [switch]$CheckOnly
)

$ErrorActionPreference = "Stop"

$port = if ($Mode -eq "api") { 8081 } else { 8082 }
$url = "http://127.0.0.1:$port/health"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$starter = if ($Mode -eq "api") {
    Join-Path $scriptDir "start_api_16k.bat"
} else {
    Join-Path $scriptDir "start_coding_128k.bat"
}

function Test-BasaltHealth {
    param([string]$HealthUrl)
    try {
        $resp = Invoke-WebRequest -Uri $HealthUrl -TimeoutSec 3 -UseBasicParsing
        return ($resp.StatusCode -eq 200)
    } catch {
        return $false
    }
}

if (Test-BasaltHealth -HealthUrl $url) {
    Write-Output "[OK] Basalt ($Mode) is healthy at $url"
    exit 0
}

if ($CheckOnly) {
    Write-Output "[DOWN] Basalt ($Mode) is not responding at $url"
    exit 1
}

Write-Output "[WARN] Basalt ($Mode) is down at $url - launching headless via $starter"
& cmd.exe /c "`"$starter`" --headless"

for ($i = 0; $i -lt 15; $i++) {
    Start-Sleep -Seconds 2
    if (Test-BasaltHealth -HealthUrl $url) {
        Write-Output "[OK] Basalt ($Mode) recovered at $url"
        exit 0
    }
}

Write-Output "[FAIL] Basalt ($Mode) did not respond at $url within 30s"
exit 1
