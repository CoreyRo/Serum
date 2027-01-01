---
name: aorta
description: Work on Serum Blood packages using the local Aorta 0.3.1 host and the pinned Blood 0.0.29 compiler.
---

# Local Blood workflow

## Set up the tools

Install the complete Windows x64 [Blood 0.0.29 distribution](https://github.com/anomalyco/blood/releases/tag/v0.0.29). Add its compiler directory to PATH or set `BLOOD_BIN` to the absolute path of that version's `blood.exe`.

Use Aorta 0.3.1 with Blood 0.0.29. To build it from a trusted [Aorta checkout](https://github.com/CoreyRo/Aorta/tree/d2835f458206a149736f25e53ab029f45467d9fb), open PowerShell 7 in an x64 Visual Studio developer shell with Blood and LLVM on PATH. Run the following commands at the Aorta root, then return to Serum in the same shell.

~~~powershell
$env:BLOOD_BIN = (Get-Command blood.exe -CommandType Application).Source
$env:BLOOD_CC = (Get-Command clang.exe -CommandType Application).Source
./Build.ps1
$env:PATH = "$(Resolve-Path ./bin);$env:PATH"
~~~

At the Serum repository root, verify the selected executables. Discovery checks the checkout and user installations before PATH. If an older user installation takes precedence, put the verified 0.3.1 executable in `.agents/skills/aorta/aorta.exe` for this checkout.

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
if (!$H) { throw 'Install Aorta 0.3.1 or add the verified executable directory to PATH.' }
$H = (Resolve-Path -LiteralPath $H).Path
$d = & $H doctor | ConvertFrom-Json -ErrorAction Stop
if ($LASTEXITCODE -ne 0 -or $d.ok -isnot [bool] -or !$d.ok -or $d.aorta -cne '0.3.1' -or $d.version -cnotmatch '^blood 0\.0\.29(?:\s|$)') {
    throw 'Expected Aorta 0.3.1 with Blood 0.0.29.'
}
$Blood = (Resolve-Path -LiteralPath $d.executable).Path
$env:BLOOD_BIN = $Blood
$d | Select-Object aorta, executable, version
~~~

## Linux host

Use a trusted native Linux build of Aorta 0.3.1 and Blood 0.0.29 on x86_64 Linux. In Bash at the Serum workspace root, use the same discovery and doctor checks as the Linux build scripts. They prefer an explicit absolute `AORTA_BIN`, then `~/.local/bin/aorta`, then an executable in an absolute PATH directory. Python 3 validates the doctor JSON.

~~~bash
set -e
source scripts/aorta-linux.sh
H=$(serum_aorta_path)
export AORTA_NO_UPDATE_CHECK=1
BLOOD_BIN=$(serum_aorta_compiler "$H")
export BLOOD_BIN
"$H" context serum.save_document
"$H" verify 'shared document'
"$H" finish
~~~

## Inspect and verify the workspace

Stay at the Serum root containing `workspace.blood` for workspace checks. Inspect `core/package.blood` for the editor library and `app/package.blood` for the native application. Run `& $Blood pkg fetch` to provision the dependencies from the checked-in workspace lock. The developer's local Blood cache can live outside the checkout via `BLOOD_CACHE_DIR`.

- `& $H context` lists declarations. Pass a qualified symbol to inspect its signature and callers.
- `& $H reuse 'keyword'` searches existing APIs. For exact signatures use `& $Blood show --sig qualified.name`.
- `& $H ask 'How do I propagate a typed failure?'` searches the installed guide locally. For a grouped test map that `prepare` cannot read, use `context`, `reuse` and targeted source searches.
- `& $H verify 'test substring'` runs checks and selected tests. Confirm a positive test count and inspect diagnostics.
- `& $H finish` runs check, lint and the full workspace tests. Read the JSON stages and exit code. For a Windows application build run `pwsh -NoProfile -File ./scripts/build-windows.ps1` from the repository root.

Local host commands do not need a provider account. Keep release archives, local executables, runner credentials, editor profiles and compiler caches outside version control.
