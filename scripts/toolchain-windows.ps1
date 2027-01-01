# Shared by both native Windows gates. Use the compiler Aorta inspected.
function Get-SerumToolchain {
    if (!$IsWindows -or [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture -ne 'X64') {
        throw 'Run Serum builds in PowerShell 7 on x64 Windows.'
    }
    $env:AORTA_NO_UPDATE_CHECK = '1'
    $candidates = @(
        (Join-Path $PSScriptRoot '../.agents/skills/aorta/aorta.exe')
        foreach ($base in @($env:LOCALAPPDATA, "$env:USERPROFILE/AppData/Local") | Select-Object -Unique) {
            if ($base) {
                Join-Path $base 'Programs/Aorta/aorta.exe'
                Join-Path $base 'Programs/Artery/aorta.exe'
            }
        }
        (Get-Command aorta.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source)
    )
    $hostPath = $candidates | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -First 1
    if (!$hostPath) { throw 'Install Aorta 0.3.2 or add its verified executable directory to PATH.' }
    $doctor = & $hostPath doctor | ConvertFrom-Json -ErrorAction Stop
    if ($LASTEXITCODE -ne 0 -or $doctor.ok -isnot [bool] -or !$doctor.ok -or
        $doctor.aorta -cne '0.3.2' -or $doctor.version -cnotmatch '^blood 0\.0\.30(?:\s|$)') {
        throw 'Serum requires Aorta 0.3.2 with Blood 0.0.30.'
    }
    $env:BLOOD_BIN = (Resolve-Path -LiteralPath $doctor.executable).Path
    Write-Host "Aorta $($doctor.aorta) · $($doctor.version) · $env:BLOOD_BIN"
    return $doctor
}
