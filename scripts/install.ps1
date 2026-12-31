#Requires -Version 7.0
[CmdletBinding(DefaultParameterSetName='Local')]
param(
    [Parameter(Mandatory,ParameterSetName='Local')][string]$Local,
    [Parameter(Mandatory,ParameterSetName='Release')][ValidatePattern('^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$')][string]$Repo,
    [Parameter(ParameterSetName='Release')][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._+-]*$')][string]$Version='latest',
    [Parameter(Mandatory,ParameterSetName='Remove')][switch]$Uninstall
)
$ErrorActionPreference = 'Stop'
if (!$IsWindows -or [Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64') { throw 'Serum requires Windows x64.' }
if (!$Uninstall -and ![IO.File]::Exists([IO.Path]::Combine([Environment]::SystemDirectory,'vcruntime140.dll'))) {
    throw 'Install the Microsoft Visual C++ v14 x64 Redistributable before installing Serum.'
}
if (![IO.Path]::IsPathFullyQualified($env:LOCALAPPDATA)) { throw 'LOCALAPPDATA must be an absolute directory.' }
$name = 'Serum-windows-x86_64.zip'
$programs = [IO.Path]::GetFullPath((Join-Path $env:LOCALAPPDATA 'Programs'))
$target = Join-Path $programs 'SerumCLI'
$inventory = '.serum-cli-files'
function Assert-PlainPath([string]$path) {
    while ($path) {
        $item = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
        if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Move the linked path $path before continuing." }
        $path = [IO.Path]::GetDirectoryName($path)
    }
}
function Get-Inventory([string]$folder) {
    $entries = [Collections.Generic.List[string]]::new()
    foreach ($item in Get-ChildItem -LiteralPath $folder -Force -Recurse) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Move the link $($item.FullName) before continuing." }
        $rel = [IO.Path]::GetRelativePath($folder,$item.FullName).Replace('\','/')
        if ($rel -ceq $inventory) { continue }
        if ($item.PSIsContainer) { $entries.Add("dir  $rel"); continue }
        $entries.Add("$( (Get-FileHash -LiteralPath $item.FullName).Hash )  $rel")
    }
    $entries.Sort([StringComparer]::Ordinal)
    "Serum CLI installation v1" + [char]10 + [string]::Join([char]10,$entries)
}
function Expand-Serum([string]$zip,[string]$folder) {
    $archive = [IO.Compression.ZipFile]::OpenRead($zip)
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $size = 0L
    try {
        foreach ($entry in $archive.Entries) {
            $key = $entry.FullName.TrimEnd('/')
            if (!$key.StartsWith('Serum/',[StringComparison]::Ordinal) -and $key -cne 'Serum') { throw 'Unexpected ZIP root.' }
            foreach ($part in $key.Split('/')) {
                if ($part -notmatch '^[A-Za-z0-9_-][A-Za-z0-9_.-]*$' -or $part.EndsWith('.') -or
                    $part -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)') { throw 'Unsafe ZIP member.' }
            }
            $type = ($entry.ExternalAttributes -shr 16) -band 0xF000
            if (!$seen.Add($key) -or $seen.Count -gt 4096 -or $type -notin 0,0x4000,0x8000 -or
                ($entry.ExternalAttributes -band 0x400)) { throw 'Duplicate, linked or unsupported ZIP member.' }
            $dest = [IO.Path]::Combine($folder,$key)
            if ($entry.FullName.EndsWith('/')) { [void][IO.Directory]::CreateDirectory($dest); continue }
            $size += $entry.Length
            if ($size -gt 1GB) { throw 'Serum archive exceeds 1 GiB.' }
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dest))
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$dest,$false)
        }
    } finally { $archive.Dispose() }
}
Assert-PlainPath $target
[void][IO.Directory]::CreateDirectory($programs)
$lockPath = Join-Path $programs '.serum-cli.lock'
Assert-PlainPath $lockPath
$lock = [IO.File]::Open($lockPath,'OpenOrCreate','ReadWrite','None')
$stage = $null
$recover = $false
try {
    $exists = Test-Path -LiteralPath $target
    if ($exists) {
        $marker = Join-Path $target $inventory
        Assert-PlainPath $marker
        if (![IO.File]::Exists($marker) -or ![IO.File]::Exists("$target/Serum.exe")) {
            throw "The contents of $target differ from a managed Serum CLI installation. Move your files before continuing."
        }
    } elseif ($Uninstall) { 'Serum CLI is already uninstalled.'; return }
    $stage = [IO.Directory]::CreateDirectory((Join-Path $programs ('.serum-' + [guid]::NewGuid()))).FullName
    if (!$Uninstall) {
        if ($PSCmdlet.ParameterSetName -eq 'Release') {
            $arguments = @('release','download','--repo',$Repo,'--dir',$stage,'--pattern',$name,'--pattern','SHA256SUMS.txt')
            if ($Version -ne 'latest') { $arguments += @('--',$Version) }
            & gh.exe @arguments
            if ($LASTEXITCODE) { throw 'GitHub release download failed.' }
        } else {
            foreach ($file in $name,'SHA256SUMS.txt') { [IO.File]::Copy((Join-Path (Get-Item -LiteralPath $Local).FullName $file),(Join-Path $stage $file)) }
        }
        $zip = Join-Path $stage $name
        $entries = @(Get-Content -LiteralPath "$stage/SHA256SUMS.txt" | Where-Object { $_ -cmatch ('\s+\*?' + [regex]::Escape($name) + '$') })
        if ($entries.Count -ne 1 -or $entries[0] -cnotmatch ('^([A-Fa-f0-9]{64})\s+\*?' + [regex]::Escape($name) + '$') -or
            $Matches[1] -ne (Get-FileHash -LiteralPath $zip).Hash) { throw "Expected one correct SHA256SUMS.txt record for $name." }
        Expand-Serum $zip $stage
        foreach ($file in 'Serum.exe','install.ps1','assets/Serum.ico','LICENSE','TRADEMARKS.md','THIRD_PARTY_NOTICES.md',
            'licenses/blood/LICENSE','licenses/blood/THIRD-PARTY-NOTICES.md','licenses/blood/UNICODE-LICENSE.txt',
            'licenses/fonts/Montserrat-OFL.txt') {
            $part = [IO.FileInfo]::new("$stage/Serum/$file")
            if (!$part.Exists -or !$part.Length) { throw "Serum archive is missing or has an empty $file." }
        }
        [IO.File]::WriteAllText("$stage/Serum/$inventory",(Get-Inventory "$stage/Serum"))
    }
    if ($exists) { [IO.Directory]::Move($target,"$stage/previous") }
    try {
        if ($exists -and [IO.File]::ReadAllText("$stage/previous/$inventory") -cne (Get-Inventory "$stage/previous")) {
            throw "The contents of $target have changed. Move your files before continuing."
        }
        if (!$Uninstall) { [IO.Directory]::Move("$stage/Serum",$target) }
    } catch {
        if ($exists) {
            $recover = $true
            [IO.Directory]::Move("$stage/previous",$target)
            $recover = $false
        }
        throw
    }
    if ($Uninstall) { 'Removed Serum CLI.' } else { "Installed $target\Serum.exe. Add $target to your user PATH to run serum from any directory." }
} finally {
    try {
        if ($recover) { Write-Warning "Recover the previous installation from $stage/previous." }
        elseif ($stage -and [IO.Directory]::Exists($stage) -and [IO.Path]::GetDirectoryName($stage) -eq $programs) { [IO.Directory]::Delete($stage,$true) }
    } finally { $lock.Dispose() }
}
