# Removes everything Windowseat added. Keeps Lively, every wallpaper the user added, and Lively imports Windowseat didn't create.
param([switch]$Silent)

. "$PSScriptRoot\Common.ps1"
. "$PSScriptRoot\Schedule.ps1"

if (-not $Silent -and -not (Show-WsMessage (Get-Text 'uninstallAsk') -YesNo)) { exit 0 }

Write-Log '----- Uninstall started -----'
Remove-WindowseatSchedule
Remove-Item -LiteralPath (Join-Path ([Environment]::GetFolderPath('Programs')) 'WindowSeat') -Recurse -Force -ErrorAction SilentlyContinue

$config = Get-Config
$state = Get-State

$lively = Find-Lively
$showing = if ($lively) { @(Get-LivelyWallpaper $lively -All) } else { @() }
foreach ($import in $state.createdImports) {
    # A corrupt state must never point the delete anywhere else.
    if ((Split-Path $import -Parent) -notlike '*\SaveData\wptmp') { Write-Log "Not a Lively import, skipped: $import"; continue }
    # Deleting the wallpaper on screen would leave the desktop blank.
    if ($showing -contains $import.TrimEnd('\')) { Write-Log "Kept the Lively import on screen: $import"; continue }
    Remove-Item -LiteralPath $import -Recurse -Force -ErrorAction SilentlyContinue
    Write-Log "Removed Lively import: $import"
}

# The default folder goes only if it holds nothing but the untouched starter pack (state.starterPack: relative path -> size,
# written by Get-StarterPack.ps1). A folder the user chose in Settings is never touched.
# ponytail: "untouched" means same name and size; hashing would catch an edit that keeps the size.
$keep = $false
if (Test-Path -LiteralPath $WsDefaultWallpaperFolder) {
    $root = (Get-Item -LiteralPath $WsDefaultWallpaperFolder).FullName.TrimEnd('\')
    foreach ($f in Get-ChildItem -LiteralPath $root -File -Recurse -Force) {
        if ($state.starterPack.($f.FullName.Substring($root.Length + 1)) -ne $f.Length) { $keep = $true; break }
    }
}
$keptFolder = if ($keep) { $WsDefaultWallpaperFolder } elseif ($config.wallpaperFolder -ne $WsDefaultWallpaperFolder) { $config.wallpaperFolder }
$message = if ($keptFolder) { Get-Text 'uninstallKeptWallpapers' $keptFolder } else { Get-Text 'uninstallDone' }
Write-Log "Wallpapers folder kept: $keep. Uninstall finished; removing the log next"

# Nothing may log below this line: Write-Log would create the data folder again.
if (-not $keep) { Remove-Item -LiteralPath $WsDefaultWallpaperFolder -Recurse -Force -ErrorAction SilentlyContinue }
Remove-Item -LiteralPath (Join-Path $WsDataDir 'Thumbnails') -Recurse -Force -ErrorAction SilentlyContinue
foreach ($f in $WsConfigPath, $WsStatePath, $WsLogPath, $WsOldLogPath, "$WsConfigPath.tmp", "$WsStatePath.tmp") {
    Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue
}
if (-not (Get-ChildItem -LiteralPath $WsDataDir -Force -ErrorAction SilentlyContinue)) { Remove-Item -LiteralPath $WsDataDir -Force -ErrorAction SilentlyContinue }
Remove-Item -LiteralPath $WsInstallDir -Recurse -Force -ErrorAction SilentlyContinue

if (-not $Silent) { [void](Show-WsMessage $message) }
exit 0
