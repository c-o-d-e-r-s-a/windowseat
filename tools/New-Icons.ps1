# Maintainer tool: builds assets\windowseat.ico and assets\store\*.png from the master assets\logo.png
# (square, at least 1024 px). Run it again after changing the logo.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$assets = Join-Path $PSScriptRoot '..\assets'
$master = Join-Path $assets 'logo.png'
if (-not (Test-Path -LiteralPath $master)) { throw "Missing $master. An SVG master is not supported; export a square PNG of at least 1024 px." }
$src = [Drawing.Image]::FromFile((Resolve-Path -LiteralPath $master))
if ($src.Width -ne $src.Height -or $src.Width -lt 1024) { $src.Dispose(); throw 'logo.png must be square and at least 1024 px.' }

# Resizes the logo into a transparent canvas; the logo is centred and as large as fits.
function New-LogoPng([int]$Width, [int]$Height, [int]$Logo) {
    $bmp = New-Object Drawing.Bitmap $Width, $Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.DrawImage($src, [int](($Width - $Logo) / 2), [int](($Height - $Logo) / 2), $Logo, $Logo)
    $g.Dispose()
    $ms = New-Object IO.MemoryStream
    $bmp.Save($ms, [Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    , $ms.ToArray()
}

try {
    # ICO container: 6-byte header, one 16-byte entry per image, then the PNG images (supported since Windows Vista).
    $sizes = 16, 20, 24, 32, 40, 48, 64, 256
    $images = foreach ($s in $sizes) { , (New-LogoPng $s $s $s) }
    $ms = New-Object IO.MemoryStream
    $w = New-Object IO.BinaryWriter $ms
    $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$sizes.Count)
    $offset = 6 + 16 * $sizes.Count
    for ($i = 0; $i -lt $sizes.Count; $i++) {
        $dim = if ($sizes[$i] -ge 256) { 0 } else { $sizes[$i] }   # 0 means 256
        $w.Write([byte]$dim); $w.Write([byte]$dim); $w.Write([byte]0); $w.Write([byte]0)
        $w.Write([uint16]1); $w.Write([uint16]32)
        $w.Write([uint32]$images[$i].Length); $w.Write([uint32]$offset)
        $offset += $images[$i].Length
    }
    foreach ($img in $images) { $w.Write($img) }
    $w.Flush()
    [IO.File]::WriteAllBytes((Join-Path $assets 'windowseat.ico'), $ms.ToArray())

    $store = Join-Path $assets 'store'
    [void][IO.Directory]::CreateDirectory($store)
    foreach ($t in @(
        @{ W = 44; H = 44 }, @{ W = 50; H = 50 }, @{ W = 71; H = 71 }, @{ W = 150; H = 150 },
        @{ W = 310; H = 150 }, @{ W = 310; H = 310 }, @{ W = 300; H = 300 })) {
        $bytes = New-LogoPng $t.W $t.H ([Math]::Min($t.W, $t.H))
        [IO.File]::WriteAllBytes((Join-Path $store "logo-$($t.W)x$($t.H).png"), $bytes)
    }
    Write-Host 'Wrote assets\windowseat.ico and assets\store\*.png'
} finally { $src.Dispose() }
