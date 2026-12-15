# Downloads the starter pack zip from this project's GitHub Release, checks it, and unpacks it. Only runs when the user asked for it
# (the app's welcome checkbox or its Wallpapers page button, or Install.ps1 -StarterPack). This is the only code in Windowseat, besides the winget call in Install.ps1, that uses the network.
# Exit code 0 = done, 1 = failed (a message box says why, and nothing the user owns was changed).
param(
    [string]$Destination,
    [switch]$ShowDone   # also show a message box on success (the installer already ends with its own message)
)

. "$PSScriptRoot\Common.ps1"

$WsPackHosts = 'github.com', 'objects.githubusercontent.com', 'release-assets.githubusercontent.com'

# https only, no user name or port, and a host from the list above (so github.com.evil.net and evilgithub.com fail).
function Test-WsPackUrl([string]$Url) {
    $u = $null
    if (-not [Uri]::TryCreate($Url, [UriKind]::Absolute, [ref]$u)) { return $false }
    $u.Scheme -eq 'https' -and $u.IsDefaultPort -and -not $u.UserInfo -and $WsPackHosts -contains $u.Host
}

# True for a file name Windowseat may unpack: a wallpaper extension or credits.txt, directly in the pack's folder, nothing that climbs out of it.
function Test-WsPackEntry([string]$Name) {
    if (-not $Name -or $Name.Contains('..') -or $Name -match '^[A-Za-z]:|^[\\/]|[\\/]|[\x00-\x1f]') { return $false }
    $Name -eq 'credits.txt' -or $WsExtensions -contains [IO.Path]::GetExtension($Name).ToLower()
}

# Deletes the .part file unless it has exactly the expected size and SHA256.
function Confirm-WsPackFile([string]$PartPath, [string]$Sha256, [long]$Size) {
    $ok = (Test-Path -LiteralPath $PartPath) -and (Get-Item -LiteralPath $PartPath).Length -eq $Size -and
          (Get-FileHash -LiteralPath $PartPath -Algorithm SHA256).Hash -eq $Sha256
    if (-not $ok) { Remove-Item -LiteralPath $PartPath -Force -ErrorAction SilentlyContinue }
    $ok
}

# Unpacks the allowed entries into $Destination, skipping files that already exist there. Returns the extracted names with their sizes.
function Expand-WsPack([string]$ZipPath, [string]$Destination) {
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    [void][IO.Directory]::CreateDirectory($Destination)
    $root = [IO.Path]::GetFullPath($Destination).TrimEnd('\') + '\'
    $extracted = [ordered]@{}
    $zip = [IO.Compression.ZipFile]::OpenRead($ZipPath)
    try {
        foreach ($entry in $zip.Entries) {
            if (-not (Test-WsPackEntry $entry.FullName)) { Write-Log "Starter pack: skipped entry '$($entry.FullName)'"; continue }
            $target = [IO.Path]::GetFullPath((Join-Path $Destination $entry.FullName))
            if (-not $target.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) { continue }
            if (Test-Path -LiteralPath $target) { Write-Log "Starter pack: kept your existing '$($entry.FullName)'"; continue }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target)
            $extracted[$entry.FullName] = $entry.Length
        }
    } finally { $zip.Dispose() }
    $extracted
}

# Follows redirects by hand so every hop can be checked against the allow-list. Reports progress through $OnProgress(bytesSoFar).
function Save-WsPack([string]$Url, [string]$PartPath, [long]$MaxBytes, [scriptblock]$OnProgress) {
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
            if ($code -ge 300 -and $code -lt 400) { $Url = [Uri]::new([Uri]$Url, [string]$res.Headers['Location']).AbsoluteUri; continue }
            if ($code -ne 200) { throw "Download failed with HTTP status $code" }
            $in = $res.GetResponseStream()
            $out = [IO.File]::Create($PartPath)
            try {
                $buffer = New-Object byte[] 262144
                $total = 0L
                while (($n = $in.Read($buffer, 0, $buffer.Length)) -gt 0) {
                    $total += $n
                    if ($total -gt $MaxBytes) { throw 'The download is larger than expected' }
                    $out.Write($buffer, 0, $n)
                    & $OnProgress $total
                }
            } finally { $out.Dispose(); $in.Dispose() }
            return
        } finally { $res.Close() }
    }
    throw 'Too many redirects'
}

if ($MyInvocation.InvocationName -eq '.') { return }
if (-not $Destination) { throw 'Get-StarterPack.ps1 needs -Destination' }

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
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

try {
    Write-Log "Starter pack: started, destination $Destination"
    $releaseFile = "$PSScriptRoot\release.json", "$PSScriptRoot\..\packs\starter\release.json" | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    $release = if ($releaseFile) { Read-Json $releaseFile }
    if (-not $release -or -not $release.url -or $release.sha256 -notmatch '^[0-9A-Fa-f]{64}$' -or $release.size_bytes -le 0) { throw 'release.json is missing or not valid' }
    if (-not (Test-WsPackUrl $release.url) -or ([Uri]$release.url).Host -ne 'github.com') { throw "release.json has an address that is not allowed: $($release.url)" }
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
            $part = Join-Path $wallpaperRoot 'windowseat-starter-pack.zip.part'
            Set-Status (Get-Text 'starterDownloading') 0
            Save-WsPack $release.url $part $size {
                param($bytes)
                Set-Status ((Get-Text 'starterDownloading') + "`n" + (Get-Text 'starterProgress' ('{0:N0}' -f ($bytes / 1MB)) $sizeMb)) ([int](100 * $bytes / $size))
            }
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

    # Uninstall removes the default wallpapers folder only when every file in it is listed here.
    $leaf = Split-Path -Leaf $Destination
    $state = Get-State
    $map = [ordered]@{}
    if ($state.starterPack -is [System.Management.Automation.PSCustomObject]) { foreach ($p in $state.starterPack.PSObject.Properties) { $map[$p.Name] = $p.Value } }
    foreach ($name in $extracted.Keys) { $map["$leaf\$name"] = $extracted[$name] }
    $state.starterPack = $map
    Save-State $state
    Write-Log "Starter pack: done, $($extracted.Count) files added"
    if ($ShowDone) { [void](Show-WsMessage (Get-Text 'starterDone' $extracted.Count)) }
    exit 0
} catch {
    Write-Log "Starter pack: FAILED: $($_.Exception.Message)"
    [void](Show-WsMessage (Get-Text 'starterFailed'))
    exit 1
}
