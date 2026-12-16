# Per-user install, also used to upgrade: keeps config.json, state.json and the wallpapers. Never needs admin.
param(
    [ValidateSet('unlock', 'daily', 'hours', 'signin', 'manual')]
    [string]$Mode,
    [switch]$Silent,
    [switch]$StarterPack,
    [switch]$LivelyOnly,  # the app's welcome screen: only install and start Lively; exit 1 if that failed
    [switch]$FromPackage  # the MSIX build, run by App.ps1 on every launch: sync program files + package.json, nothing else
)

. "$PSScriptRoot\Common.ps1"

$WsStartMenuDir = Join-Path ([Environment]::GetFolderPath('Programs')) 'WindowSeat'

# WScript.Shell is ANSI-only (it rejects or garbles paths like C:\Users\张伟) and Add-Type can't compile when %TEMP% has such
# characters, so write an empty shell link (MS-SHLLINK: 76-byte header plus the 4-byte terminal block) and fill it in through
# Shell.Application, which is Unicode.
function Save-WsShortcut([string]$Path, [string]$Target, [string]$Arguments, [string]$WorkingDirectory, [int]$Hotkey, [string]$Icon) {
    $bytes = New-Object byte[] 80
    $bytes[0] = 0x4C
    ([guid]'00021401-0000-0000-C000-000000000046').ToByteArray().CopyTo($bytes, 4)
    $bytes[60] = 1   # ShowCommand: normal window
    [IO.File]::WriteAllBytes($Path, $bytes)
    $folder = (New-Object -ComObject Shell.Application).NameSpace([IO.Path]::GetDirectoryName($Path))
    $link = $folder.ParseName([IO.Path]::GetFileName($Path)).GetLink
    $link.Path = $Target
    if ($Arguments) { $link.Arguments = $Arguments }
    if ($WorkingDirectory) { $link.WorkingDirectory = $WorkingDirectory }
    if ($Hotkey) { $link.Hotkey = $Hotkey }
    if ($Icon) { $link.SetIconLocation($Icon, 0) }
    $link.Save()
}

# Copies src/, locales/ and the other shipped files into $WsInstallDir. A no-op when already running from there (plain
# Inno/winget upgrades). Shared by the normal install flow and -FromPackage (the MSIX build has no other way to run).
function Copy-WsProgramFiles {
    if (-not (Test-WsLocalPath "$WsInstallDir\locales" -AllowMissing)) { throw 'Unavailable WindowSeat install folder' }
    if ([IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\') -eq $WsInstallDir) { return }
    [void][IO.Directory]::CreateDirectory("$WsInstallDir\locales")
    Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' | Copy-Item -Destination $WsInstallDir -Force
    $captionDll = Join-Path $PSScriptRoot 'WsCaption.dll'
    if (Test-Path -LiteralPath $captionDll) { Copy-Item -LiteralPath $captionDll -Destination $WsInstallDir -Force }
    Get-ChildItem -LiteralPath "$PSScriptRoot\..\locales" -Filter '*.json' | Copy-Item -Destination "$WsInstallDir\locales" -Force
    foreach ($ship in 'assets\windowseat.ico', 'packs\starter\release.json', 'packs\starter\pack.csv',
                      'docs\wallpaper-sites.md', 'docs\my-recommendations.md', 'NOTICE', 'LICENSE', 'VERSION') {
        $src = Join-Path $PSScriptRoot "..\$ship"
        if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination $WsInstallDir -Force }
    }
    Remove-Item -LiteralPath "$WsInstallDir\Settings.ps1" -Force -ErrorAction SilentlyContinue   # replaced by App.ps1
    Write-Log "Copied program files to $WsInstallDir"
}

function Remove-WsShortcuts {
    if (-not (Test-WsLocalPath $WsStartMenuDir)) { return }
    $localeDir = "$PSScriptRoot\locales", "$PSScriptRoot\..\locales" | Where-Object { [IO.Directory]::Exists($_) } | Select-Object -First 1
    if (-not $localeDir) { return }
    foreach ($file in Get-ChildItem -LiteralPath $localeDir -File -Filter '*.json') {
        $locale = Read-Json $file.FullName
        foreach ($name in $locale.shortcutSettings, $locale.shortcutChangeNow, $locale.shortcutMyWallpapers) {
            if ($name -isnot [string] -or -not $name -or $name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0) { continue }
            $path = Join-Path $WsStartMenuDir "$name.lnk"
            if ((Test-WsLocalPath $path) -and [IO.File]::Exists($path)) { [IO.File]::Delete($path) }
        }
    }
}

# ponytail: "My wallpapers" points at the folder chosen at install time; the app must call this again when the folder changes.
# -NoAppShortcut: the MSIX build (-FromPackage below). The Store's Start entry is already WindowSeat, so skip that one shortcut.
function Set-WsShortcuts([string]$WallpaperFolder, [switch]$NoAppShortcut) {
    if (-not (Test-WsLocalPath $WsStartMenuDir -AllowMissing) -or -not (Test-WsWallpaperFolder $WallpaperFolder)) { return }
    # Paths are case-insensitive, so an older folder spelled "Windowseat" is renamed through a temporary name.
    $parent = Split-Path -Parent $WsStartMenuDir
    # Get-Item echoes the requested spelling; listing the parent returns the real one.
    $existing = Get-ChildItem -LiteralPath $parent -Directory | Where-Object { $_.Name -eq (Split-Path -Leaf $WsStartMenuDir) }
    if ($existing -and $existing.Name -cne (Split-Path -Leaf $WsStartMenuDir)) {
        Rename-Item -LiteralPath $WsStartMenuDir -NewName 'WindowSeat.tmp'
        Rename-Item -LiteralPath (Join-Path $parent 'WindowSeat.tmp') -NewName (Split-Path -Leaf $WsStartMenuDir)
    }
    [void][IO.Directory]::CreateDirectory($WsStartMenuDir)
    # Shortcut names are translated, so an earlier install may have used other names.
    Remove-WsShortcuts
    $conhost = Join-Path $WsSystemDir 'conhost.exe'
    $ps = "--headless `"$WsPowerShell`" -NoProfile -ExecutionPolicy Bypass -File"
    $ctrlAltW = 0x0657   # HOTKEYF_CONTROL|HOTKEYF_ALT (0x06) in the high byte, VK 'W' in the low byte
    $ico = Join-Path $WsInstallDir 'windowseat.ico'
    if (-not (Test-Path -LiteralPath $ico)) { $ico = $null }
    foreach ($s in @(
        @{ Name = 'shortcutSettings';     Target = $conhost; Arguments = "$ps `"$WsInstallDir\App.ps1`""; Icon = $ico }
        @{ Name = 'shortcutChangeNow';    Target = $conhost; Arguments = "$ps `"$WsInstallDir\Rotate.ps1`""; Hotkey = $ctrlAltW; Icon = $ico }
        @{ Name = 'shortcutMyWallpapers'; Target = $WallpaperFolder }
    ) | Where-Object { -not ($NoAppShortcut -and $_.Name -eq 'shortcutSettings') }) {
        $name = (Get-Text $s.Name).Split([IO.Path]::GetInvalidFileNameChars()) -join ''
        if (-not (Test-WsLocalPath "$WsStartMenuDir\$name.lnk" -AllowMissing)) { continue }
        # No working directory on purpose: every program the app starts (Notepad, a browser, Lively) inherits it, and
        # one left running in the install folder would stop Uninstall from removing that folder.
        Save-WsShortcut (Join-Path $WsStartMenuDir "$name.lnk") $s.Target $s.Arguments '' $s.Hotkey $s.Icon
    }
}

# Installs Lively with winget, without a window. Returns Find-LivelyInstall's result: $null if it failed or winget is missing.
function Install-WsLively {
    if (-not [IO.File]::Exists($WsWinget)) { return $null }
    Write-Log 'Installing Lively with winget'
    $p = Start-Process -FilePath $WsWinget -Wait -PassThru -WindowStyle Hidden -ArgumentList `
        'install --id rocksdanister.LivelyWallpaper -e --silent --accept-package-agreements --accept-source-agreements'
    Write-Log "winget exited with code $($p.ExitCode)"
    Find-LivelyInstall
}

# Starts Lively and waits for the Settings.json it writes on its first run (rotation needs it).
function Initialize-WsLively($Lively) {
    if (-not (Get-Process Lively -ErrorAction SilentlyContinue)) { Write-Log 'Starting Lively'; Start-Lively $Lively }
    $livelySettings = Join-Path $Lively.DataDir 'Settings.json'
    for ($i = 0; $i -lt 60 -and -not (Test-Path -LiteralPath $livelySettings); $i++) { Start-Sleep -Seconds 1 }
    # Lively's own "Start with Windows" command (the per-user Run value "Lively"); respect it if the user turned it off in Lively.
    if ((Read-Json $livelySettings).Startup -ne $false) {
        $p = Start-Process -FilePath $Lively.Exe -ArgumentList 'app', '--startup', 'true' -PassThru -WindowStyle Hidden
        if (-not $p.WaitForExit(15000)) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
        Write-Log 'Asked Lively to start with Windows'
    } else { Write-Log 'Lively is set not to start with Windows; leaving that choice alone' }
}

if ($MyInvocation.InvocationName -eq '.') { return }

if ($Silent -and $LivelyOnly) { exit 1 }
if ($LivelyOnly) {
    $lively = Install-WsLively
    if (-not $lively) { exit 1 }
    Initialize-WsLively $lively
    exit 0
}

# App.ps1 calls this on every launch when it detects it's running from the package (Test-WsRunningFromPackage): there is no
# setup .exe or winget step for the Store, so this is the only place that keeps %LOCALAPPDATA%\Programs\Windowseat in sync
# with whatever version the Store last installed. Schedule, Lively and the starter pack stay the app's normal welcome flow.
if ($FromPackage) {
    try {
        Write-Log "----- Syncing program files from the MSIX package ($PSScriptRoot) -----"
        $pkg = Get-WsPackage
        if (-not (Test-WsRunningFromPackage $PSScriptRoot $pkg)) { throw 'Package location not confirmed' }
        Copy-WsProgramFiles
        Save-Json ([ordered]@{ packageFamilyName = $pkg.PackageFamilyName; version = $pkg.Version.ToString() }) (Join-Path $WsInstallDir 'package.json')
        Write-Log "Wrote package.json: $($pkg.PackageFamilyName) $($pkg.Version)"
        [void][IO.Directory]::CreateDirectory($WsDefaultWallpaperFolder)
        # The Store's Start entry is already WindowSeat (the app); only the hotkey and the folder shortcut are ours to add.
        Set-WsShortcuts (Get-Config).wallpaperFolder -NoAppShortcut
        exit 0
    } catch {
        Write-Log "ERROR: FromPackage sync failed: $($_.Exception.Message)"
        exit 1
    }
}

$ErrorActionPreference = 'Stop'
try {
    Write-Log "----- Install started (Mode=$Mode, Silent=$Silent, StarterPack=$StarterPack) from $PSScriptRoot -----"

    Copy-WsProgramFiles

    $config = Get-Config
    if ($Mode) { $config.mode = $Mode }
    [void][IO.Directory]::CreateDirectory($WsDefaultWallpaperFolder)

    if ($StarterPack -and -not $Silent) {
        $getPack = Join-Path $WsInstallDir 'Get-StarterPack.ps1'
        if (Test-Path -LiteralPath $getPack) {
            # A failed download must never stop the install.
            try { & $getPack -Destination (Join-Path $config.wallpaperFolder 'Starter pack') } catch { Write-Log "Starter pack failed: $($_.Exception.Message)" }
        } else { Write-Log 'Starter pack requested, but Get-StarterPack.ps1 is not part of this version' }
    }

    $lively = Find-LivelyInstall
    if (-not $lively) {
        $winget = [IO.File]::Exists($WsWinget)
        if ($Silent) {
            # A silent install (setup .exe, winget, Store) can't ask and must show nothing; the app's welcome screen asks.
            Write-Log 'Lively is not installed; the app will ask the user'
        } elseif ($winget -and (Show-WsMessage (Get-Text 'livelyAskInstall') -YesNo)) { $lively = Install-WsLively }
        if (-not $lively -and -not $Silent) {
            Write-Log "Lively is not installed; opening $WsLivelyDownloadPage"
            Start-Process $WsLivelyDownloadPage
            [void](Show-WsMessage (Get-Text 'livelyManual'))
        }
    }
    if ($lively) { Initialize-WsLively $lively }

    Save-Config $config
    & "$WsInstallDir\Schedule.ps1" -Mode $config.mode -IntervalHours $config.intervalHours -DailyTime $config.dailyTime
    Set-WsShortcuts $config.wallpaperFolder
    Write-Log "Start menu shortcuts created in $WsStartMenuDir"

    # A separate process, exactly like the "Change wallpaper now" shortcut.
    $p = Start-Process -FilePath $WsPowerShell -Wait -PassThru -WindowStyle Hidden `
        -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$WsInstallDir\Rotate.ps1`""
    Write-Log "First rotation exited with code $($p.ExitCode)"

    Write-Log 'Install finished'
    if (-not $Silent) { [void](Show-WsMessage (Get-Text 'installDone')) }
    exit 0
} catch {
    Write-Log "ERROR: Install failed: $($_.Exception.Message)"
    exit 1
}
