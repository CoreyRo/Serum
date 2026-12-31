#Requires -Version 7.0
# Read-only gate for an approved public Windows installer. Private and public Windows installers remain unsigned.
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string] $Installer,
    [Parameter(Mandatory)]
    [ValidatePattern('^[0-9a-fA-F]{64}$')]
    [string] $ApprovedInstallerSha256
)

$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'Run the public installer check on Windows.' }
$file = Get-Item -LiteralPath $Installer -Force
if ($file -isnot [IO.FileInfo] -or $file.LinkType -or $file.Name -cne 'Serum-Setup-windows-x86_64.exe') {
    throw 'Expected the final Serum setup executable as an ordinary file.'
}

# Keep the same bytes available to both verification steps.
$stream = [IO.File]::Open($file.FullName, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
try {
    $digest = (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash
    if ($digest -ne $ApprovedInstallerSha256) { throw 'Installer SHA-256 differs from the independently approved digest.' }
    $signature = Get-AuthenticodeSignature -LiteralPath $file.FullName
    if ($signature.Status -ne 'NotSigned' -or $signature.SignerCertificate) {
        throw 'Expected an unsigned Windows installer. Stop if a signature appears or its status is uncertain.'
    }
    Write-Output "Verified unsigned $($file.Name) SHA256 $digest"
} finally {
    $stream.Dispose()
}
