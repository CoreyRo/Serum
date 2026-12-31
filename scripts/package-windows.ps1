#Requires -Version 7.0
[CmdletBinding()] param()
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$dist = [IO.Directory]::CreateDirectory((Join-Path $root 'dist')).FullName
$stage = [IO.Directory]::CreateDirectory((Join-Path $dist ('.stage-' + [guid]::NewGuid()))).FullName
$name = 'Serum-windows-x86_64.zip'
try {
    $app = Join-Path $stage 'Serum'
    $reader = [IO.BinaryReader]::new([IO.File]::OpenRead((Join-Path $root 'Serum.exe')))
    try {
        if ($reader.ReadUInt16() -ne 0x5a4d) { throw 'Build the x64 Serum executable first.' }
        $reader.BaseStream.Position = 0x3c
        $reader.BaseStream.Position = $reader.ReadUInt32()
        if ($reader.ReadUInt32() -ne 0x4550 -or $reader.ReadUInt16() -ne 0x8664) { throw 'Expected an AMD64 PE executable.' }
    } finally { $reader.Dispose() }
    $files = 'Serum.exe','LICENSE','README.md','TRADEMARKS.md','THIRD_PARTY_NOTICES.md','assets/Serum.ico','assets/Serum.svg','assets/Serum-icon.svg',
        'docs/brand/serum-hero.svg','docs/screenshots/serum-editor.png','docs/screenshots/serum-merge.png','licenses/blood/LICENSE','licenses/blood/THIRD-PARTY-NOTICES.md','licenses/blood/UNICODE-LICENSE.txt','licenses/fonts/Montserrat-OFL.txt'
    foreach ($path in $files) {
        $source = Get-Item -LiteralPath (Join-Path $root $path)
        if ($source.PSIsContainer -or $source.Length -eq 0 -or $source.LinkType) { throw "Invalid package file $path" }
        $dest = Join-Path $app $path
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dest))
        [IO.File]::Copy($source.FullName,$dest)
    }
    Copy-Item -LiteralPath "$PSScriptRoot/install.ps1" -Destination "$app/install.ps1"
    $archive = Join-Path $stage $name
    [IO.Compression.ZipFile]::CreateFromDirectory($app,$archive,'Optimal',$true)
    $hash = (Get-FileHash -LiteralPath $archive).Hash.ToLowerInvariant()
    Set-Content -LiteralPath "$archive.sha256" -Encoding ascii -Value "$hash  $name"
    [IO.File]::Move($archive,(Join-Path $dist $name),$true)
    [IO.File]::Move("$archive.sha256",(Join-Path $dist "$name.sha256"),$true)
    "Packaged $name"
} finally {
    if ([IO.Path]::GetDirectoryName($stage) -eq $dist) { [IO.Directory]::Delete($stage,$true) }
}
