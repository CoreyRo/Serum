#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
$fixture = [IO.Directory]::CreateTempSubdirectory('serum-install-test-').FullName
$installer = Join-Path $PSScriptRoot 'install.ps1'
$savedAppData = $env:LOCALAPPDATA
function New-Fixture([string]$version,[string]$extra = '',[string]$omit = '') {
    $name = 'Serum-windows-x86_64.zip'
    $archive = "$fixture/$name"
    if (Test-Path -LiteralPath $archive) { [IO.File]::Delete($archive) }
    $zip = [IO.Compression.ZipFile]::Open($archive,'Create')
    try {
        foreach ($entry in @('Serum/Serum.exe','Serum/LICENSE','Serum/install.ps1','Serum/assets/Serum.ico',
            'Serum/TRADEMARKS.md','Serum/THIRD_PARTY_NOTICES.md','Serum/licenses/blood/LICENSE',
            'Serum/licenses/blood/THIRD-PARTY-NOTICES.md','Serum/licenses/blood/UNICODE-LICENSE.txt',
            'Serum/licenses/fonts/Montserrat-OFL.txt',$extra)) {
            if (!$entry -or $entry -ceq $omit) { continue }
            $writer = [IO.StreamWriter]::new($zip.CreateEntry($entry).Open())
            try { $writer.Write($version) } finally { $writer.Dispose() }
        }
    } finally { $zip.Dispose() }
    $record = (Get-FileHash -LiteralPath $archive).Hash + "  $name"
    [IO.File]::WriteAllText("$fixture/SHA256SUMS.txt",$record)
}
function Assert-Rejected([scriptblock]$act) {
    try { & $act } catch { return }
    throw 'Expected the installer to reject the fixture.'
}
try {
    $env:LOCALAPPDATA = "$fixture/profile with spaces"
    $target = "$env:LOCALAPPDATA/Programs/SerumCLI"
    $exe = "$target/Serum.exe"
    New-Fixture 'one'
    & $installer -Local $fixture
    if ([IO.File]::ReadAllText($exe) -cne 'one') { throw 'First install failed.' }
    New-Fixture 'two'
    $manifest = "$fixture/SHA256SUMS.txt"
    $valid = [IO.File]::ReadAllText($manifest)
    [IO.File]::WriteAllText($manifest,("0" * 64) + '  Serum-windows-x86_64.zip')
    Assert-Rejected { & $installer -Local $fixture }
    [IO.File]::WriteAllLines($manifest,@($valid,$valid))
    Assert-Rejected { & $installer -Local $fixture }
    New-Fixture 'escape' 'Serum/../outside'
    Assert-Rejected { & $installer -Local $fixture }
    foreach ($notice in 'Serum/THIRD_PARTY_NOTICES.md','Serum/licenses/blood/LICENSE',
        'Serum/licenses/blood/THIRD-PARTY-NOTICES.md','Serum/licenses/blood/UNICODE-LICENSE.txt','Serum/licenses/fonts/Montserrat-OFL.txt') {
        New-Fixture 'missing' -omit $notice
        Assert-Rejected { & $installer -Local $fixture }
        if ([IO.File]::ReadAllText("$target/$($notice.Substring(6))") -cne 'one') { throw "Upgrade changed $notice." }
    }
    if ([IO.File]::ReadAllText($exe) -cne 'one') { throw 'Failed update changed the previous executable.' }
    New-Fixture 'two'
    & $installer -Local $fixture
    if ([IO.File]::ReadAllText($exe) -cne 'two') { throw 'Upgrade failed.' }
    [IO.File]::WriteAllText("$target/user document",'keep me')
    Assert-Rejected { & $installer -Uninstall }
    if ([IO.File]::ReadAllText("$target/user document") -cne 'keep me') { throw 'User file changed.' }
    [IO.File]::Delete("$target/user document")
    & $installer -Uninstall
    & $installer -Uninstall
    if (Test-Path -LiteralPath $target) { throw 'Uninstall failed.' }
    "Windows installer fixture passed."
} finally {
    $env:LOCALAPPDATA = $savedAppData
    if ([IO.Path]::GetDirectoryName($fixture) -eq [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetTempPath())) {
        [IO.Directory]::Delete($fixture,$true)
    }
}
