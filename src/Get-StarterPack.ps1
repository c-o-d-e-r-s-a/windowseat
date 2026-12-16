# Downloads the starter pack zip from this project's GitHub Release, checks it, and unpacks it. Only runs when the user asked for it
# (the app's welcome checkbox or its Wallpapers page button, or Install.ps1 -StarterPack). This is the only code in Windowseat, besides the winget call in Install.ps1, that uses the network.
# Exit code 0 = done, 1 = failed (a message box says why, and nothing the user owns was changed).
param(
    [string]$Destination,
    [switch]$ShowDone   # also show a message box on success (the installer already ends with its own message)
)

. "$PSScriptRoot\Common.ps1"

$WsPackUrl = 'https://github.com/c-o-d-e-r-s-a/windowseat/releases/download/starter-pack-v1/windowseat-starter-pack.zip'

# https only, no user name or port, and a host from the list above (so github.com.evil.net and evilgithub.com fail).
function Test-WsPackUrl([string]$Url) {
    if ($Url -match '[\s\\#]|%2e' -or $Url -notmatch '\Ahttps://[a-z0-9.-]+/') { return $false }
    $u = $null
    if (-not [Uri]::TryCreate($Url, [UriKind]::Absolute, [ref]$u)) { return $false }
    $Url -eq $WsPackUrl -or $u.Host -in 'objects.githubusercontent.com', 'release-assets.githubusercontent.com'
}

# True for a file name Windowseat may unpack: a wallpaper extension or credits.txt, directly in the pack's folder, nothing that climbs out of it.
function Test-WsPackEntry([string]$Name) {
    if (-not $Name -or $Name.Length -gt 128 -or $Name.Contains('..') -or $Name -ne $Name.Trim() -or
        $Name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or
        $Name -match '\A(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9]) *\.') { return $false }
    $Name -eq 'credits.txt' -or $WsExtensions -contains [IO.Path]::GetExtension($Name)
}

# Deletes the .part file unless it has exactly the expected size and SHA256.
function Confirm-WsPackFile([string]$PartPath, [string]$Sha256, [long]$Size) {
    $ok = (Test-Path -LiteralPath $PartPath) -and (Get-Item -LiteralPath $PartPath).Length -eq $Size -and
          (Get-FileHash -LiteralPath $PartPath -Algorithm SHA256).Hash -eq $Sha256
    if (-not $ok) { Remove-Item -LiteralPath $PartPath -Force -ErrorAction SilentlyContinue }
    $ok
}

function Copy-WsPackBytes([IO.Stream]$Source, [IO.Stream]$OutputStream, [long]$Size, [scriptblock]$OnProgress) {
    $buffer = New-Object byte[] 262144
    $total = 0L
    while ($total -lt $Size) {
        $n = $Source.Read($buffer, 0, [Math]::Min([long]$buffer.Length, $Size - $total))
        if ($n -eq 0) { throw 'Starter pack: short stream' }
        $OutputStream.Write($buffer, 0, $n)
        $total += $n
        if ($OnProgress) { & $OnProgress $total }
    }
    if ($Source.ReadByte() -ne -1) { throw 'Starter pack: long stream' }
}

# Validate the entire flat archive before creating files. Roll back only successful CreateNew calls.
function Expand-WsPack([string]$ZipPath, [string]$Destination) {
    [void][Reflection.Assembly]::Load('System.IO.Compression, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089')
    [void][Reflection.Assembly]::Load('System.IO.Compression.FileSystem, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089')
    if (-not (Test-WsLocalPath $Destination -AllowMissing)) { throw 'Invalid starter pack destination' }
    $newFolder = -not [IO.Directory]::Exists($Destination)
    $extracted = [ordered]@{}
    $zip = [IO.Compression.ZipFile]::OpenRead($ZipPath)
    try {
        if ($zip.Entries.Count -notin 1..64) { throw 'Invalid starter pack entry count' }
        $seen = @{}
        $remaining = 150MB
        foreach ($entry in $zip.Entries) {
            $name = $entry.FullName
            if (-not (Test-WsPackEntry $name) -or $seen.ContainsKey($name) -or
                $entry.Length -le 0 -or $entry.Length -gt $remaining -or
                -not (Test-WsLocalPath (Join-Path $Destination $name) -AllowMissing)) { throw 'Invalid starter pack entry' }
            $remaining -= $entry.Length
            $seen[$name] = $true
        }
        [void][IO.Directory]::CreateDirectory($Destination)
        foreach ($entry in $zip.Entries) {
            $target = Join-Path $Destination $entry.FullName
            if ([IO.File]::Exists($target)) { continue }
            $source = $entry.Open()
            try {
                $out = [IO.File]::Open($target, 'CreateNew', 'Write', 'None')
                try {
                    $extracted[$entry.FullName] = $entry.Length
                    Copy-WsPackBytes $source $out $entry.Length
                } finally { $out.Dispose() }
            } finally { $source.Dispose() }
        }
    } catch {
        foreach ($name in $extracted.Keys) { [IO.File]::Delete((Join-Path $Destination $name)) }
        if ($newFolder -and [IO.Directory]::Exists($Destination)) { try { [IO.Directory]::Delete($Destination) } catch {} }
        throw
    } finally { $zip.Dispose() }
    $extracted
}

# Follows redirects by hand so every hop can be checked against the allow-list. Reports progress through $OnProgress(bytesSoFar).
function Save-WsPack([string]$Url, [string]$PartPath, [long]$MaxBytes, [scriptblock]$OnProgress) {
    if ($Url -ne $WsPackUrl -or $MaxBytes -le 0 -or $MaxBytes -gt 150MB) { throw 'Invalid starter pack release' }
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    for ($hop = 0; $hop -lt 6; $hop++) {
        if (-not (Test-WsPackUrl $Url)) { throw "Address not allowed: $Url" }
        $req = [Net.HttpWebRequest]::Create($Url)
        $req.AllowAutoRedirect = $false
        $req.UserAgent = 'Windowseat'
        $req.Timeout = 30000
        $req.ReadWriteTimeout = 30000
        try { $res = $req.GetResponse() } catch [Net.WebException] { $res = $_.Exception.Response; if (-not $res) { throw } }
        try {
            $code = [int]$res.StatusCode
            if ($code -in 301,302,303,307,308) {
                $Url = [string]$res.Headers['Location']
                if ($Url -eq $WsPackUrl) { throw 'Starter pack redirect loop' }
                continue
            }
            if ($code -ne 200) { throw "Download failed with HTTP status $code" }
            if ($res.ContentLength -ge 0 -and $res.ContentLength -ne $MaxBytes) { throw 'Wrong starter pack size' }
            $in = $res.GetResponseStream()
            $out = [IO.File]::Open($PartPath, 'CreateNew', 'Write', 'None')
            try {
                try { Copy-WsPackBytes $in $out $MaxBytes $OnProgress } finally { $out.Dispose() }
            } catch { [IO.File]::Delete($PartPath); throw }
            return
        } finally { $res.Close() }
    }
    throw 'Too many redirects'
}

if ($MyInvocation.InvocationName -eq '.') { return }
if (-not $Destination) { throw 'Get-StarterPack.ps1 needs -Destination' }

$ErrorActionPreference = 'Stop'
[void][Reflection.Assembly]::Load('System.Windows.Forms, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089')
[void][Reflection.Assembly]::Load('System.Drawing, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b03f5f7f11d50a3a')
[Windows.Forms.Application]::EnableVisualStyles()

$form = New-Object Windows.Forms.Form
$form.Text = Get-Text 'appName'
$form.Font = [Drawing.SystemFonts]::MessageBoxFont
$form.AutoScaleMode = 'Dpi'
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.ControlBox = $false
$form.TopMost = $true
$form.ClientSize = New-Object Drawing.Size ([int](24 * $form.Font.Height), [int](5 * $form.Font.Height))
$layout = New-Object Windows.Forms.TableLayoutPanel
$layout.Dock = 'Fill'
$layout.ColumnCount = 1
$layout.RowCount = 2
$layout.Padding = New-Object Windows.Forms.Padding ([int]($form.Font.Height / 2))
[void]$layout.RowStyles.Add((New-Object Windows.Forms.RowStyle ([Windows.Forms.SizeType]::Percent, 65)))
[void]$layout.RowStyles.Add((New-Object Windows.Forms.RowStyle ([Windows.Forms.SizeType]::Absolute, [int](1.35 * $form.Font.Height))))
$label = New-Object Windows.Forms.Label
$label.AutoSize = $false
$label.Dock = 'Fill'
$bar = New-Object Windows.Forms.ProgressBar
$bar.Dock = 'Fill'
$bar.Minimum = 0
$bar.Maximum = 100
[void]$layout.Controls.Add($label, 0, 0)
[void]$layout.Controls.Add($bar, 0, 1)
$form.Controls.Add($layout)

function Set-Status([string]$Text, [int]$Percent = -1) {
    $label.Text = $Text
    if ($Percent -ge 0) { $bar.Value = [Math]::Min($Percent, 100) }
    $bar.Refresh()
    [Windows.Forms.Application]::DoEvents()
}

$mutex = [Threading.Mutex]::new($false, 'Local\WindowseatStarterPack')
$owned = $false
try {
    try { $owned = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $owned = $true }
    if (-not $owned) { throw 'A starter pack download is already running' }
    Write-Log "Starter pack: started, destination $Destination"
    $releaseFile = "$PSScriptRoot\release.json", "$PSScriptRoot\..\packs\starter\release.json" | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    $release = if ($releaseFile) { Read-Json $releaseFile }
    if ($release.url -isnot [string] -or $release.url -ne $WsPackUrl -or $release.sha256 -isnot [string] -or
        $release.sha256 -notmatch '\A[0-9A-Fa-f]{64}\z' -or $release.size_bytes -isnot [int] -or
        $release.size_bytes -le 0 -or $release.size_bytes -gt 150MB) { throw 'release.json is missing or not valid' }
    if (-not (Test-WsLocalPath $Destination -AllowMissing) -or [IO.Path]::GetFileName($Destination) -ne 'Starter pack' -or
        -not (Test-WsWallpaperFolder ([IO.Path]::GetDirectoryName($Destination)))) { throw 'Invalid starter pack destination' }
    $size = [long]$release.size_bytes
    $sizeMb = '{0:N0}' -f ($size / 1MB)

    $packOk = $false
    $extracted = $null
    $failMessage = $null
    # ShowDialog keeps a real message loop running so the progress bar repaints during the download.
    $form.Add_Shown({
        $part = $null
        try {
            $wallpaperRoot = Split-Path -Parent ([IO.Path]::GetFullPath($Destination).TrimEnd('\'))
            [void][IO.Directory]::CreateDirectory($wallpaperRoot)
            $download = Join-Path $wallpaperRoot "windowseat-$([guid]::NewGuid()).part"
            Set-Status (Get-Text 'starterDownloading') 0
            Save-WsPack $release.url $download $size {
                param($bytes)
                Set-Status ((Get-Text 'starterDownloading') + "`n" + (Get-Text 'starterProgress' ('{0:N0}' -f ($bytes / 1MB)) $sizeMb)) ([int](100 * $bytes / $size))
            }
            $part = $download
            Set-Status (Get-Text 'starterVerifying') 100
            if (-not (Confirm-WsPackFile $part $release.sha256 $size)) { throw 'The downloaded file does not match the expected size or SHA256; it was deleted' }
            Set-Status (Get-Text 'starterExtracting') 100
            $script:extracted = Expand-WsPack $part $Destination
            Remove-Item -LiteralPath $part -Force
            $script:packOk = $true
        } catch {
            $script:failMessage = $_.Exception.Message
            if ($part) { Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue }
        } finally {
            $form.Close()
        }
    })
    [void]$form.ShowDialog()
    if (-not $packOk) {
        Write-Log "Starter pack: FAILED: $failMessage"
        [void](Show-WsMessage (Get-Text 'starterFailed'))
        exit 1
    }

    # pack.csv hashes the original sources, not the re-encoded videos in the release.
    try {
        $state = Get-State
        $map = [ordered]@{}
        $hashes = [ordered]@{}
        foreach ($p in $state.starterPack.PSObject.Properties) { $map[$p.Name] = $p.Value }
        foreach ($p in $state.starterHashes.PSObject.Properties) { $hashes[$p.Name] = $p.Value }
        foreach ($name in $extracted.Keys) {
            $key = "Starter pack\$name"
            $map[$key] = $extracted[$name]
            if ($Destination -eq "$WsDefaultWallpaperFolder\Starter pack") {
                $hashes[$key] = (Get-FileHash -LiteralPath (Join-Path $Destination $name) -Algorithm SHA256).Hash
            }
        }
        $state.starterPack = $map
        $state.starterHashes = $hashes
        Save-State $state
    } catch {
        foreach ($name in $extracted.Keys) { [IO.File]::Delete((Join-Path $Destination $name)) }
        throw
    }
    Write-Log "Starter pack: done, $($extracted.Count) files added"
    if ($ShowDone) { [void](Show-WsMessage (Get-Text 'starterDone' $extracted.Count)) }
    exit 0
} catch {
    Write-Log "Starter pack: FAILED: $($_.Exception.Message)"
    [void](Show-WsMessage (Get-Text 'starterFailed'))
    exit 1
} finally {
    if ($owned) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
