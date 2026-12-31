#requires -Version 7.0
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/toolchain-windows.ps1"
Push-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
try {
    $tools = Get-SerumToolchain
    $result = & $tools.path finish | ConvertFrom-Json -ErrorAction Stop
    $result | ConvertTo-Json -Depth 12
    if ($LASTEXITCODE -ne 0 -or $result.ok -isnot [bool] -or !$result.ok -or
        ($result.stages.name -join ',') -cne 'check,lint,test' -or
        @($result.stages | Where-Object { $_.ok -isnot [bool] -or !$_.ok -or $_.status -ne 0 }).Count -ne 0 -or
        $result.stages[-1].counts.passed -lt 1) {
        throw 'Serum workspace verification failed. Check the diagnostics above.'
    }
} finally {
    Pop-Location
}
