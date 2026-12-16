# Maintainer tool (not shipped to users): validates packs\starter\pack.csv against the local videos and builds the starter pack zip.
# Originals are never changed. With -Reencode, videos larger than 1920x1080 are converted to 1080p H.264 in a temp folder first.
param(
    [Parameter(Mandatory = $true)][string]$MediaFolder,
    [Parameter(Mandatory = $true)][string]$OutFile,
    [switch]$UpdateHashes,
    [switch]$Reencode
)

$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $OutFile) { throw "Output already exists: $OutFile. Choose a new file name." }
$repo = Split-Path $PSScriptRoot
$csvPath = Join-Path $repo 'packs\starter\pack.csv'
$releasePath = Join-Path $repo 'packs\starter\release.json'
$allowedLicenses = 'CC0', 'Public Domain', 'Own work'
$extensions = '.mp4', '.webm', '.mkv', '.mov', '.avi', '.wmv', '.gif', '.jpg', '.jpeg', '.png', '.webp', '.bmp'
$maxBytes = 150MB

function Get-Sha256([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }

$rows = @(Import-Csv -LiteralPath $csvPath -Encoding UTF8)
if (-not $rows) { throw "$csvPath has no rows" }
$problems = @()
foreach ($r in $rows) {
    $path = Join-Path $MediaFolder $r.file
    if ($extensions -notcontains [IO.Path]::GetExtension($r.file).ToLowerInvariant()) { $problems += "$($r.file): not a wallpaper file type" }
    if ($allowedLicenses -notcontains $r.license) { $problems += "$($r.file): license '$($r.license)' is not one of: $($allowedLicenses -join ', ')" }
    if (-not $r.title -or -not $r.source_url -or -not $r.author) { $problems += "$($r.file): title, source_url and author are required" }
    if (-not (Test-Path -LiteralPath $path)) { $problems += "$($r.file): file not found in $MediaFolder"; continue }
    $hash = Get-Sha256 $path
    if ($UpdateHashes) { $r.sha256 = $hash }
    elseif ($r.sha256 -ne $hash) { $problems += "$($r.file): SHA256 does not match pack.csv (use -UpdateHashes if the file was changed on purpose)" }
}
if ($problems) { $problems | ForEach-Object { Write-Error $_ -ErrorAction Continue }; throw 'pack.csv check failed; nothing was built.' }
if ($UpdateHashes) {
    # PS 5.1 -Encoding UTF8 writes a BOM, which Import-Csv reads back correctly.
    $rows | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8
    Write-Host 'pack.csv hashes updated.'
}

# Copies of oversized videos go here; the folder is deleted at the end.
$work = Join-Path ([IO.Path]::GetTempPath()) "windowseat-pack-$([guid]::NewGuid().ToString('N'))"
[void][IO.Directory]::CreateDirectory($work)
try {
    $ffprobe = Get-Command ffprobe -ErrorAction SilentlyContinue
    $ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
    $sources = @{}
    foreach ($r in $rows) {
        $path = Join-Path $MediaFolder $r.file
        $sources[$r.file] = $path
        if (-not $ffprobe) { continue }
        $size = (& $ffprobe.Source -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 $path) -split ','
        if ($size.Count -ne 2 -or ([int]$size[0] -le 1920 -and [int]$size[1] -le 1080)) { continue }
        if ($Reencode -and $ffmpeg) {
            Write-Host "Re-encoding $($r.file) ($($size[0])x$($size[1])) to 1080p H.264 ..."
            $copy = Join-Path $work $r.file
            & $ffmpeg.Source -v error -y -i $path -vf 'scale=1920:1080:force_original_aspect_ratio=decrease' -c:v libx264 -crf 23 -preset medium -pix_fmt yuv420p -an -movflags +faststart $copy
            if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed on $($r.file)" }
            $sources[$r.file] = $copy
        } else {
            Write-Warning "$($r.file) is $($size[0])x$($size[1]), larger than 1920x1080 (use -Reencode, needs ffmpeg on PATH)."
        }
    }
    if (-not $ffprobe) { Write-Warning 'ffprobe is not on PATH, so video sizes were not checked.' }

    $credits = New-Object Text.StringBuilder
    [void]$credits.AppendLine('Windowseat starter wallpapers. Every file is CC0, public domain, or the work of the project owner.')
    foreach ($r in $rows) {
        [void]$credits.AppendLine('')
        [void]$credits.AppendLine("$($r.file)")
        [void]$credits.AppendLine("  Title:   $($r.title)")
        [void]$credits.AppendLine("  Author:  $($r.author)")
        [void]$credits.AppendLine("  Source:  $($r.source_url)")
        [void]$credits.AppendLine("  License: $($r.license)")
    }

    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::Open($OutFile, 'Create')
    try {
        foreach ($r in $rows) {
            # Videos are already compressed, so storing them is as small as deflating and faster to unpack.
            [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $sources[$r.file], $r.file, 'NoCompression')
        }
        $entry = $zip.CreateEntry('credits.txt')
        $writer = New-Object IO.StreamWriter($entry.Open(), (New-Object Text.UTF8Encoding $true))
        $writer.Write($credits.ToString())
        $writer.Dispose()
    } finally { $zip.Dispose() }
} finally { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }

$zipInfo = Get-Item -LiteralPath $OutFile
$zipHash = Get-Sha256 $OutFile
if ($zipInfo.Length -gt $maxBytes) { Write-Warning ('The zip is {0:N0} MB, over the {1} MB target.' -f ($zipInfo.Length / 1MB), ($maxBytes / 1MB)) }

$remote = (& git -C $repo remote get-url origin 2>$null)
if ($remote -notmatch 'github\.com[:/]([^/]+/[^/]+?)(\.git)?$') { throw "Cannot find <owner>/<repo> in the git remote '$remote'." }
$slug = $Matches[1]
$release = [ordered]@{
    url        = "https://github.com/$slug/releases/download/starter-pack-v1/windowseat-starter-pack.zip"
    sha256     = $zipHash
    size_bytes = $zipInfo.Length
}
$release | ConvertTo-Json | Set-Content -LiteralPath $releasePath -Encoding UTF8

Write-Host ''
Write-Host ('Zip:    {0}' -f $zipInfo.FullName)
Write-Host ('Size:   {0:N1} MB ({1} bytes)' -f ($zipInfo.Length / 1MB), $zipInfo.Length)
Write-Host "SHA256: $zipHash"
Write-Host "Wrote $releasePath"
Write-Host ''
Write-Host 'Next, publish the zip as a GitHub Release (the tag starter-pack-v1 must match the url above):'
if (Get-Command gh -ErrorAction SilentlyContinue) {
    Write-Host "  gh release create starter-pack-v1 `"$($zipInfo.FullName)#windowseat-starter-pack.zip`" --repo $slug --title `"Starter pack v1`" --notes `"Public-domain starter wallpapers. See credits.txt inside the zip.`""
} else {
    Write-Host "  1. Open https://github.com/$slug/releases/new"
    Write-Host '  2. Choose a new tag: starter-pack-v1 (target: main).'
    Write-Host '  3. Title: Starter pack v1. Attach the zip above, and make sure its name is windowseat-starter-pack.zip.'
    Write-Host '  4. Click Publish release (not "pre-release", not draft).'
}
Write-Host 'Then commit packs\starter\pack.csv and release.json.'
