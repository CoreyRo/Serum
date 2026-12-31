#Requires -Version 7.3
# Package the verified Windows portable build. Run package-windows.ps1 first.
[CmdletBinding()]
param(
    [ValidatePattern('^v?[0-9]{1,5}\.[0-9]{1,5}\.[0-9]{1,5}$')]
    [string] $Version = '0.1.0',
    [string] $CompilerPath
)

$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'Build the Windows installer on Windows.' }
if (!$CompilerPath) {
    $CompilerPath = (Get-Command ISCC.exe -CommandType Application -ErrorAction Ignore | Select-Object -First 1).Source
    if (!$CompilerPath) { $CompilerPath = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" }
}
if (!(Test-Path -LiteralPath $CompilerPath -PathType Leaf)) { throw 'Supply -CompilerPath with the path to Inno Setup 6.3 or newer (ISCC.exe).' }
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root 'dist'
$name = 'Serum-windows-x86_64.zip'
$zip = Join-Path $dist $name
$digest = (Get-FileHash -LiteralPath $zip).Hash.ToLowerInvariant()
if ((Get-Content -LiteralPath "$zip.sha256" -Raw).Trim() -cne "$digest  $name") { throw "Checksum mismatch for $name." }

# Rasterize the supplied, outlined SVG in the build directory. Inno takes
# bitmap panels at 100%, 200% and 300% display scaling.
function Write-WizardArt($Folder) {
    Add-Type -AssemblyName PresentationCore, PresentationFramework
    [xml]$wordmark = Get-Content -LiteralPath "$PSScriptRoot\..\assets\Serum.svg" -Raw
    foreach ($small in $false, $true) {
        $visual = [Windows.Media.DrawingVisual]::new()
        $dc = $visual.RenderOpen()
        if ($small) {
            $width = $height = 55
            $label = 'badge'
            $dc.DrawRectangle([Windows.Media.Brushes]::White, $null, [Windows.Rect]::new(0,0,55,55))
            $dc.PushTransform([Windows.Media.ScaleTransform]::new(55 / 128,55 / 128))
        } else {
            $width = 164
            $height = 314
            $label = 'panel'
            $dc.DrawRectangle([Windows.Media.RadialGradientBrush]::new('#43101F','#0A090C'),$null,[Windows.Rect]::new(0,0,164,314))
            foreach ($radius in 58,75,92) {
                $dc.DrawEllipse($null,[Windows.Media.Pen]::new('#32FF4057',0.75),[Windows.Point]::new(82,121),$radius,$radius)
            }
        }
        $pen = [Windows.Media.Pen]::new('#FF4057',7)
        $pen.StartLineCap = $pen.EndLineCap = $pen.LineJoin = 'Round'
        foreach ($path in $wordmark.svg.path) {
            $shape = [Windows.Media.Geometry]::Parse("F1 $($path.d)")
            if ($path.transform -match '^translate\(([\d.]+) ([\d.]+)\) scale\(([\d.]+)\)$') {
                if ($small) { continue }
                $dc.PushTransform([Windows.Media.TranslateTransform]::new(16,209))
                $dc.PushTransform([Windows.Media.ScaleTransform]::new(0.42,0.42))
                $dc.PushTransform([Windows.Media.TranslateTransform]::new([double]$Matches[1] - 136,$Matches[2]))
                $dc.PushTransform([Windows.Media.ScaleTransform]::new($Matches[3],$Matches[3]))
                $dc.DrawGeometry('#FFFAFA',$null,$shape)
                for ($i = 0; $i -lt 4; $i++) { $dc.Pop() }
            } else {
                if (!$small) {
                    $dc.PushTransform([Windows.Media.TranslateTransform]::new(30,69))
                    $dc.PushTransform([Windows.Media.ScaleTransform]::new(104 / 128,104 / 128))
                }
                if ($path.fill -eq 'none') { $dc.DrawGeometry($null,$pen,$shape) }
                else { $dc.DrawGeometry('#FF4057',$null,$shape) }
                if (!$small) { $dc.Pop(); $dc.Pop() }
            }
        }
        $dc.Close()
        foreach ($scale in 1,2,3) {
            $bmp = [Windows.Media.Imaging.RenderTargetBitmap]::new($width * $scale,$height * $scale,
                96 * $scale,96 * $scale,[Windows.Media.PixelFormats]::Pbgra32)
            $bmp.Render($visual)
            $encoder = [Windows.Media.Imaging.BmpBitmapEncoder]::new()
            $rgb = [Windows.Media.Imaging.FormatConvertedBitmap]::new($bmp,[Windows.Media.PixelFormats]::Bgr24,$null,0)
            $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($rgb))
            $suffix = if ($scale -eq 1) { '' } else { "-$scale" }
            $stream = [IO.File]::Create("$Folder/$label$suffix.bmp")
            try { $encoder.Save($stream) } finally { $stream.Dispose() }
        }
    }
}

$stage = [IO.Directory]::CreateDirectory((Join-Path $dist ('.inno-' + [guid]::NewGuid()))).FullName
try {
    [IO.Compression.ZipFile]::ExtractToDirectory($zip, "$stage/source")
    $app = "$stage/source/Serum"
    foreach ($file in 'Serum.exe','assets/Serum.ico','assets/Serum.svg','LICENSE','TRADEMARKS.md','THIRD_PARTY_NOTICES.md',
        'licenses/blood/LICENSE','licenses/blood/THIRD-PARTY-NOTICES.md','licenses/blood/UNICODE-LICENSE.txt',
        'licenses/fonts/Montserrat-OFL.txt') {
        $part = [IO.FileInfo]::new("$app/$file")
        if (!$part.Exists -or !$part.Length) { throw "Missing or empty $file in $name." }
    }
    Set-Content -LiteralPath "$app/.serum-inno-install" -Value 'CoreyRo/Serum' -Encoding ascii
    # Compare each incoming payload path with the previous install before
    # accepting a replacement, including when adding files during an upgrade.
    $inventory = foreach ($entry in Get-ChildItem -LiteralPath $app -Recurse -File -Force) {
        $relative = [IO.Path]::GetRelativePath($app, $entry.FullName)
        if ($relative -notmatch '^[a-zA-Z0-9._\\ -]+$') { throw "Unsupported payload path: $relative" }
        "$((Get-FileHash -LiteralPath $entry.FullName).Hash)  $relative"
    }
    Set-Content -LiteralPath "$stage/serum-files.txt" -Value $inventory -Encoding ascii
    Write-WizardArt $stage
    $versionNumber = $Version.TrimStart('v')
    & $CompilerPath "/DSerumVersion=$versionNumber" "/DPayload=$app" "/DArt=$stage" "/O$stage" "$PSScriptRoot/Serum.iss"
    if ($LASTEXITCODE) { throw "Inno compiler exited with $LASTEXITCODE." }
    $filename = 'Serum-Setup-windows-x86_64.exe'
    $sha = (Get-FileHash -LiteralPath "$stage/$filename").Hash.ToLowerInvariant()
    Set-Content -LiteralPath "$stage/$filename.sha256" -Value "$sha  $filename" -Encoding ascii
    [IO.File]::Move("$stage/$filename","$dist/$filename",$true)
    [IO.File]::Move("$stage/$filename.sha256","$dist/$filename.sha256",$true)
    Write-Output "Packaged $filename"
} finally {
    if ([IO.Path]::GetDirectoryName($stage) -eq $dist) { [IO.Directory]::Delete($stage,$true) }
}
