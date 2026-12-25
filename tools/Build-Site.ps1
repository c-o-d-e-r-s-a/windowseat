# Builds the public website into dist\site: the files in site\ plus the images it uses from docs\ and assets\.
# The images are not copied inside git, so the pages in site\ only look right after this script has run.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$out = Join-Path $root 'dist\site'
if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Recurse -Force }
$images = Join-Path $out 'images'
[void][IO.Directory]::CreateDirectory($images)

Copy-Item -Path (Join-Path $root 'site\*') -Destination $out -Recurse
foreach ($image in 'docs\app-trailer.jpg', 'docs\app-wallpapers.png', 'assets\windowseat.ico', 'assets\store\logo-150x150.png') {
    Copy-Item -LiteralPath (Join-Path $root $image) -Destination $images
}

# The picture that chat apps and social sites show next to a link: 1200x630, the logo and the headline.
$logo = [Drawing.Image]::FromFile((Join-Path $root 'assets\logo.png'))
$card = New-Object Drawing.Bitmap 1200, 630
$canvas = [Drawing.Graphics]::FromImage($card)
$nameFont = New-Object Drawing.Font 'Segoe UI Semibold', 40, ([Drawing.FontStyle]::Regular), ([Drawing.GraphicsUnit]::Pixel)
$headlineFont = New-Object Drawing.Font 'Segoe UI', 88, ([Drawing.FontStyle]::Bold), ([Drawing.GraphicsUnit]::Pixel)
$gold = New-Object Drawing.SolidBrush ([Drawing.ColorTranslator]::FromHtml('#F6C768'))
try {
    $canvas.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $canvas.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAlias
    $canvas.Clear([Drawing.ColorTranslator]::FromHtml('#202228'))
    $canvas.DrawImage($logo, 60, 95, 440, 440)
    $canvas.DrawString('WindowSeat', $nameFont, $gold, 548, 160)
    $canvas.DrawString('A new view every time.', $headlineFont, [Drawing.Brushes]::White, (New-Object Drawing.RectangleF 540, 222, 620, 380))
    $card.Save((Join-Path $images 'share.png'), [Drawing.Imaging.ImageFormat]::Png)
} finally {
    foreach ($item in $gold, $headlineFont, $nameFont, $canvas, $card, $logo) { $item.Dispose() }
}
Write-Host "Built $out"
