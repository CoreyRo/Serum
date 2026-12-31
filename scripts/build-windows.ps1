#requires -Version 7.0
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. "$PSScriptRoot/toolchain-windows.ps1"

# Blood loads icon group 1 for the application window. Each group entry uses
# a resource ID in place of the ICO file's four-byte frame offset.
function Set-SerumIcon([string]$Exe, [string]$Icon) {
    if (!('SerumIcon' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class SerumIcon {
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    public static extern IntPtr BeginUpdateResource(string file, bool deleteExisting);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    public static extern bool UpdateResource(IntPtr handle, IntPtr kind, IntPtr name, ushort lang, byte[] data, int length);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    public static extern bool EndUpdateResource(IntPtr handle, bool discard);
}
'@
    }
    $bytes = [IO.File]::ReadAllBytes($Icon)
    $count = [BitConverter]::ToUInt16($bytes, 4)
    if ([BitConverter]::ToUInt32($bytes, 0) -ne 65536 -or !$count -or $bytes.Length -lt 6 + 16 * $count) {
        throw 'Invalid Serum.ico directory.'
    }
    $group = [byte[]]::new(6 + 14 * $count)
    [Array]::Copy($bytes, $group, 6)
    $handle = [SerumIcon]::BeginUpdateResource($Exe, $false)
    if (!$handle) { throw [ComponentModel.Win32Exception]::new() }
    $discard = $true
    try {
        for ($i = 0; $i -lt $count; $i++) {
            $source = 6 + 16 * $i
            $size = [BitConverter]::ToUInt32($bytes, $source + 8)
            $offset = [BitConverter]::ToUInt32($bytes, $source + 12)
            if (!$size -or $offset -lt 6 + 16 * $count -or $size -gt $bytes.Length - $offset) { throw 'Invalid Serum.ico frame.' }
            $frame = [byte[]]::new($size)
            [Array]::Copy($bytes, $offset, $frame, 0, $size)
            $target = 6 + 14 * $i
            [Array]::Copy($bytes, $source, $group, $target, 12)
            [BitConverter]::GetBytes([uint16]($i + 1)).CopyTo($group, $target + 12)
            if (![SerumIcon]::UpdateResource($handle, 3, $i + 1, 0, $frame, $size)) { throw [ComponentModel.Win32Exception]::new() }
        }
        if (![SerumIcon]::UpdateResource($handle, 14, 1, 0, $group, $group.Length)) { throw [ComponentModel.Win32Exception]::new() }
        $discard = $false
    } finally {
        if (![SerumIcon]::EndUpdateResource($handle, $discard)) { throw [ComponentModel.Win32Exception]::new() }
    }
}

Push-Location -LiteralPath $root
try {
    $tools = Get-SerumToolchain
    $editbin = (Get-Command editbin.exe -CommandType Application -ErrorAction Stop).Source
    $icon = (Resolve-Path -LiteralPath 'assets/Serum.ico').Path
    $temp = Join-Path $root "Serum.$([guid]::NewGuid().ToString('N')).exe"
    # Build from the package root so Blood discovers every feature folder.
    if (!(Test-Path -LiteralPath 'app/shell/main.blood' -PathType Leaf)) {
        throw 'Missing app/shell/main.blood. Use a complete Serum source checkout.'
    }
    Set-Location -LiteralPath 'app'
    & $tools.executable build --frozen --offline -o $temp
    if ($LASTEXITCODE) { throw 'The Serum application build failed.' }
    & $editbin /NOLOGO /SUBSYSTEM:WINDOWS $temp
    if ($LASTEXITCODE) { throw 'Could not set the Windows subsystem.' }
    Set-SerumIcon -Exe $temp -Icon $icon
    [IO.File]::Move($temp, (Join-Path $root 'Serum.exe'), $true)
    Write-Output 'Built Serum.exe with the Serum window icon.'
} finally {
    if ($temp -and (Test-Path -LiteralPath $temp)) { Remove-Item -LiteralPath $temp -Force }
    Pop-Location
}
