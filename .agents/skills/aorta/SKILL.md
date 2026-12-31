---
name: aorta
description: Work on Serum Blood packages using the local Aorta 0.3.0 host and the pinned Blood 0.0.28 compiler.
---

# Local Blood workflow

## Set up the tools

Install the complete Windows x64 [Blood 0.0.28 distribution](https://github.com/anomalyco/blood/releases/tag/v0.0.28). Add its compiler directory to PATH or set `BLOOD_BIN` to the absolute path of that version's `blood.exe`.

For Aorta, use a verified user installation or portable binary. To install in an empty download directory with PowerShell 7, run the following commands. The ZIP and manifest come from the same pinned release. The installer only needs the current Windows account. [Aorta installation guide](https://github.com/CoreyRo/Aorta/blob/v0.3.0/docs/INSTALL.md)

~~~powershell
gh release download v0.3.0 --repo CoreyRo/Aorta --pattern Aorta-windows-x64.zip --pattern SHA256SUMS.txt
if ($LASTEXITCODE) { throw 'Aorta download failed.' }
$archive = 'Aorta-windows-x64.zip'
$hash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash
if ((Get-Content -LiteralPath SHA256SUMS.txt) -notcontains "$hash  $archive") { throw 'Aorta checksum mismatch.' }
if (Test-Path -LiteralPath Aorta) { throw 'Use an empty download directory.' }
Expand-Archive -LiteralPath $archive -DestinationPath .
./Aorta/Install-User.ps1 -AddToPath
~~~

Open PowerShell 7 at the Serum repository root. For a portable installation elsewhere, add its verified executable directory to PATH first. Local AppData may be redirected by a sandbox, so discovery also checks standard user profile locations.

~~~powershell
$env:AORTA_NO_UPDATE_CHECK = '1'
$localRoots = @($env:LOCALAPPDATA, (Join-Path $env:USERPROFILE 'AppData/Local')) | Select-Object -Unique
$candidates = @(
    '.agents/skills/aorta/aorta.exe'
    foreach ($dir in $localRoots) {
        if ($dir) {
            Join-Path $dir 'Programs/Aorta/aorta.exe'
            Join-Path $dir 'Programs/Artery/aorta.exe'
        }
    }
    (Get-Command aorta.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source)
)
$H = $candidates | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -First 1
if (!$H) { throw 'Install Aorta 0.3.0 or add the verified executable directory to PATH.' }
$H = (Resolve-Path -LiteralPath $H).Path
$d = & $H doctor | ConvertFrom-Json -ErrorAction Stop
if ($LASTEXITCODE -ne 0 -or $d.ok -isnot [bool] -or !$d.ok -or $d.aorta -cne '0.3.0' -or $d.version -cnotmatch '^blood 0\.0\.28(?:\s|$)') {
    throw 'Expected Aorta 0.3.0 with Blood 0.0.28.'
}
$Blood = (Resolve-Path -LiteralPath $d.executable).Path
$env:BLOOD_BIN = $Blood
$d | Select-Object aorta, executable, version
~~~

## Inspect and verify the workspace

Stay at the Serum root containing `workspace.blood` for workspace checks. Inspect `core/package.blood` for the editor library and `app/package.blood` for the native application. Run `& $Blood pkg fetch` to provision the dependencies from the checked-in workspace lock. The developer's local Blood cache can live outside the checkout via `BLOOD_CACHE_DIR`.

- `& $H context` lists declarations. Pass a qualified symbol to inspect its signature and callers.
- `& $H reuse 'keyword'` searches existing APIs. For exact signatures use `& $Blood show --sig qualified.name`.
- `& $H ask 'How do I propagate a typed failure?'` searches the installed guide locally. For a grouped test map that `prepare` cannot read, use `context`, `reuse` and targeted source searches.
- `& $H verify 'test substring'` runs checks and selected tests. Confirm a positive test count and inspect diagnostics.
- `& $H finish` runs check, lint and the full workspace tests. Read the JSON stages and exit code. For a Windows application build run `pwsh -NoProfile -File ./scripts/build-windows.ps1` from the repository root.

Local host commands do not need a provider account. Keep release archives, local executables, runner credentials, editor profiles and compiler caches outside version control.
