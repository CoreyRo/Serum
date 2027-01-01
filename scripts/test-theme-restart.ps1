#requires -Version 7.0
# The native test writes a fresh receipt only after all startup assertions pass.
$ErrorActionPreference = 'Stop'
$compiler = if ($env:BLOOD_BIN) { $env:BLOOD_BIN } else { (Get-Command blood -CommandType Application).Source }
$root = Split-Path -Parent $PSScriptRoot
$profileDir = Join-Path ([IO.Path]::GetTempPath()) ("SerumRestart-" + [guid]::NewGuid().ToString('N'))
$previous = @{}
foreach ($name in 'SERUM_RESTART_PROFILE', 'SERUM_RESTART_PHASE', 'BLOOD_NO_VERDICT_CACHE') {
    $previous[$name] = [Environment]::GetEnvironmentVariable($name)
}
Push-Location -LiteralPath $root
try {
    [void][IO.Directory]::CreateDirectory($profileDir)
    $env:SERUM_RESTART_PROFILE = $profileDir
    $env:BLOOD_NO_VERDICT_CACHE = '1'
    # Each invocation starts a separate native process with the same private profile.
    foreach ($phase in 'initial', 'override', 'custom', 'blood', 'follow') {
        $env:SERUM_RESTART_PHASE = $phase
        & $compiler test --frozen --offline --no-color -k 'Serum standalone theme process restart'
        if ($LASTEXITCODE -ne 0) { throw "Theme check failed at $phase (exit $LASTEXITCODE)." }
        $receipt = Join-Path $profileDir "$phase.ok"
        if (!(Test-Path -LiteralPath $receipt -PathType Leaf)) { throw "Missing fresh theme proof for $phase." }
        Write-Host "Serum $phase startup · $(Get-Content -LiteralPath $receipt -Raw)"
    }
} finally {
    foreach ($name in $previous.Keys) { [Environment]::SetEnvironmentVariable($name, $previous[$name]) }
    Pop-Location
    if (Test-Path -LiteralPath $profileDir -PathType Container) { Remove-Item -LiteralPath $profileDir -Recurse -Force }
}
