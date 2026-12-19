# Removes everything Windowseat added. Keeps Lively, every wallpaper the user added, and Lively imports Windowseat didn't create.
param([switch]$Silent)

. "$PSScriptRoot\Common.ps1"
. "$PSScriptRoot\Schedule.ps1"

# Never ask PowerShell 5.1 to recurse through a directory tree during uninstall.
function Remove-WsFiles([string]$Folder, [string[]]$Names) {
    if (-not (Test-WsLocalPath $Folder)) { return }
    foreach ($name in $Names) {
        if (-not $name -or $name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0) { continue }
        $path = Join-Path $Folder $name
        if ((Test-WsLocalPath $path) -and [IO.File]::Exists($path)) {
            try { [IO.File]::Delete($path) } catch {}
        }
    }
    # Non-recursive Delete leaves the directory intact if anything else is present.
    try { [IO.Directory]::Delete($Folder) } catch {}
}

function Remove-WsProgramFiles {
    $locales = Join-Path $WsInstallDir 'locales'
    if (Test-WsLocalPath $locales) {
        $names = foreach ($file in Get-ChildItem -LiteralPath $locales -File -Filter '*.json') {
            if ((Read-Json $file.FullName).appName -ceq 'WindowSeat') { $file.Name }
        }
        Remove-WsFiles $locales $names
    }
    Remove-WsFiles $WsInstallDir @('App.ps1','Common.ps1','Get-StarterPack.ps1','Install.ps1','Rotate.ps1',
        'Schedule.ps1','Uninstall.ps1','WsCaption.dll','windowseat.ico','release.json','pack.csv','wallpaper-sites.md',
        'my-recommendations.md','NOTICE','LICENSE','VERSION','package.json')
}

function Remove-WsStarterFiles($State) {
    if (-not (Test-WsLocalPath $WsDefaultWallpaperFolder)) { return }
    $pack = Join-Path $WsDefaultWallpaperFolder 'Starter pack'
    $children = @(Get-ChildItem -LiteralPath $WsDefaultWallpaperFolder -Force -ErrorAction Stop)
    if ($children.Count) {
        if ($children.Count -ne 1 -or $children[0].Name -ne 'Starter pack' -or -not (Test-WsLocalPath $pack) -or
            -not [IO.Directory]::Exists($pack) -or -not $State.starterPack -or -not $State.starterHashes) { return }
        $allowed = @((Import-Csv -LiteralPath (Get-WsStarterPackManifestPath) -Encoding UTF8 -ErrorAction Stop).file) + 'credits.txt'
        $files = @(Get-ChildItem -LiteralPath $pack -Force -ErrorAction Stop)
        foreach ($f in $files) {
            $key = "Starter pack\$($f.Name)"
            if ($f.PSIsContainer -or $f.Name -notin $allowed -or -not (Test-WsLocalPath $f.FullName) -or
                $State.starterPack.$key -ne $f.Length -or $State.starterHashes.$key -isnot [string] -or
                (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256 -ErrorAction Stop).Hash -ne $State.starterHashes.$key) { return }
        }
        Remove-WsFiles $pack $files.Name
    }
    Remove-WsFiles $WsDefaultWallpaperFolder @()
}

function Remove-WsImports($Lively, $State) {
    if (-not $Lively) { return }
    $showing = @(Get-LivelyWallpaper $Lively -All)
    foreach ($import in $State.createdImports) {
        if ($showing -contains $import -or -not (Test-WsImportFolder $Lively $import)) { continue }
        $keys = @($State.imports.Keys | Where-Object { $State.imports[$_] -eq $import })
        if ($keys.Count -ne 1 -or $keys[0] -notmatch '\A([^|]+)\|([0-9]+)\z') { continue }
        $name = [IO.Path]::GetFileName($Matches[1])
        $size = $Matches[2]
        if ([IO.Path]::GetExtension($name) -notin $WsExtensions) { continue }
        $files = @(Get-ChildItem -LiteralPath $import -Force -ErrorAction Stop)
        if ($files.Count -ne 2 -or $files.Name -notcontains $name -or -not (Test-WsLocalPath "$import\$name") -or
            -not [IO.File]::Exists("$import\$name") -or [IO.FileInfo]::new("$import\$name").Length -ne $size) { continue }
        Remove-WsFiles $import @($name,'LivelyInfo.json')
    }
}

if ($MyInvocation.InvocationName -eq '.') { return }
if (-not $Silent -and -not (Show-WsMessage (Get-Text 'uninstallAsk') -YesNo)) { exit 0 }

Write-Log '----- Uninstall started -----'
Remove-WindowseatSchedule
& {
    . "$PSScriptRoot\Install.ps1"
    try { Remove-WsShortcuts; Remove-WsFiles $WsStartMenuDir @() } catch { Write-Log 'Some shortcuts were kept' }
}

$config = Get-Config
$state = Get-State

try { Remove-WsImports (Find-Lively) $state } catch { Write-Log 'Could not verify Lively imports; kept them' }
try { Remove-WsStarterFiles $state } catch { Write-Log 'Could not verify starter files; kept them' }
$keep = (Test-WsLocalPath $WsDefaultWallpaperFolder) -and [IO.Directory]::Exists($WsDefaultWallpaperFolder)
$keptFolder = if ($keep) { $WsDefaultWallpaperFolder } elseif ($config.wallpaperFolder -ne $WsDefaultWallpaperFolder) { $config.wallpaperFolder }
$message = if ($keptFolder) { Get-Text 'uninstallKeptWallpapers' $keptFolder } else { Get-Text 'uninstallDone' }
Write-Log "Wallpapers folder kept: $keep. Uninstall finished; removing the log next"

# Nothing may log below this line: Write-Log would create the data folder again.
$thumbs = Join-Path $WsDataDir 'Thumbnails'
if (Test-WsLocalPath $thumbs) {
    $cache = Get-ChildItem -LiteralPath $thumbs -File | Where-Object { $_.Name -match '\A[0-9a-f]{40}\.png\z' }
    Remove-WsFiles $thumbs $cache.Name
}
$leftoverTmp = @(Get-ChildItem -LiteralPath $WsDataDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '\A(config|state)\.json(\.[0-9a-f]{32})?\.tmp\z' }).Name
Remove-WsFiles $WsDataDir (@('config.json','state.json','windowseat.log','windowseat.old.log') + $leftoverTmp)
Remove-WsProgramFiles

if (-not $Silent) { [void](Show-WsMessage $message) }
exit 0
