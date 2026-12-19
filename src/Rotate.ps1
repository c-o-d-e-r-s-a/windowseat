# Changes the wallpaper. -Auto is used by the scheduled task and obeys config.mode; without it, always rotate.
# -File sets that exact wallpaper (the app's "Set as wallpaper now").
param([switch]$Auto, [string]$File)

. "$PSScriptRoot\Common.ps1"

function Test-RotationDue($Config, [string]$LastRotation, [datetime]$Now) {
    if ($Config.paused -or $Config.mode -eq 'manual') { return $false }
    $last = [datetime]::MinValue
    $known = [datetime]::TryParseExact($LastRotation, 's', [cultureinfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref]$last)
    if (-not $known -or $last -gt $Now) { return $true }
    switch ($Config.mode) {
        # Collapses sign-in (30 s delay) + the next unlock; quick Win+L cycles still rotate after 60 s.
        'unlock' { return ($Now - $last).TotalSeconds -ge 60 }
        'daily'  { return $last.Date -ne $Now.Date }
        # lastRotation is saved a few seconds after the trigger fired, so allow some slack or every other trigger is skipped.
        'hours'  { return ($Now - $last).TotalMinutes -ge $Config.intervalHours * 60 - 5 }
        'signin' { return $true }
    }
    $false
}

# Relative paths of every supported file under $Folder, sorted.
function Get-WallpaperFiles([string]$Folder) {
    if (-not (Test-WsWallpaperFolder $Folder) -or -not [IO.Directory]::Exists($Folder)) { return ,@() }
    # GetFullPath expands 8.3 short names (RUNNER~1); Get-ChildItem returns long names, so the root must match them.
    try { $root = [IO.Path]::GetFullPath($Folder).TrimEnd('\') } catch { return ,@() }
    # PS 5.1 recursion can follow directory links. Inspect each level before descending, checking leaf rules once per item.
    $badLeaf = '[:/*?"<>|\x00-\x1f]|[. ]\z|\A(?:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|\z)'
    $pending = [Collections.Generic.Stack[string]]::new()
    $pending.Push($root)
    [string[]]$files = while ($pending.Count) {
        foreach ($item in Get-ChildItem -LiteralPath $pending.Pop() -ErrorAction SilentlyContinue) {
            if ($item.FullName.Length -ge 260 -or ([int]$item.Attributes -band $WsSkipAttributes) -or $item.Name -match $badLeaf) { continue }
            if ($item.PSIsContainer) { $pending.Push($item.FullName); continue }
            if ($WsExtensions -contains $item.Extension -and $item.Length -gt 0) {
                $item.FullName.Substring($root.Length + 1)
            }
        }
    }
    if (-not $files) { return ,@() }
    [Array]::Sort($files, [StringComparer]::OrdinalIgnoreCase)
    ,$files
}

# $Path relative to $Folder, or $null unless it is an existing wallpaper file inside $Folder.
function Get-WallpaperRelativePath([string]$Folder, [string]$Path) {
    if (-not (Test-WsWallpaperFolder $Folder) -or -not (Test-WsLocalPath $Path)) { return $null }
    try {
        $root = [IO.Path]::GetFullPath($Folder).TrimEnd('\') + '\'
        $full = [IO.Path]::GetFullPath($Path)
    } catch { return $null }
    if (-not $full.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) { return $null }
    if ($WsExtensions -notcontains [IO.Path]::GetExtension($full)) { return $null }
    try {
        $stream = [IO.File]::Open($full, 'Open', 'Read', 'ReadWrite, Delete')
        try { if (-not $stream.Length) { return $null } } finally { $stream.Dispose() }
    } catch { return $null }
    $full.Substring($root.Length)
}

# Returns @{ Pick; Played; CycleReset }. Played is what state.played becomes once Pick is confirmed.
function Select-Wallpaper([string[]]$Files, [string[]]$Played, [string]$Order) {
    if ($null -eq $Files -or $Files.Count -eq 0) { return $null }
    $Played = @($Played | Where-Object { $_ })
    $last = if ($Played) { $Played[-1] } else { $null }
    $reset = $false
    if ($Order -eq 'sequential') {
        $sorted = [string[]]@($Files)
        [Array]::Sort($sorted, [StringComparer]::OrdinalIgnoreCase)
        $pick = $null
        if ($last) { $pick = $sorted | Where-Object { [string]::Compare($_, $last, [StringComparison]::OrdinalIgnoreCase) -gt 0 } | Select-Object -First 1 }
        if (-not $pick) { $pick = $sorted[0]; $reset = [bool]$last }
    } else {
        $remaining = @($Files | Where-Object { $Played -notcontains $_ })
        if (-not $remaining) {
            $reset = $true
            $remaining = @($Files | Where-Object { $_ -ne $last })
            if (-not $remaining) { $remaining = $Files }
        }
        $pick = $remaining | Get-Random
    }
    if ($reset) { $Played = @() }
    [pscustomobject]@{ Pick = $pick; Played = @($Played) + $pick; CycleReset = $reset }
}

# One @{ Monitor; Pick; Played; CycleReset } per monitor. Not $PerMonitor: one pick for every monitor, sharing $Played.
# $PerMonitor: each monitor picks for itself from its own list in $PlayedByMonitor (keyed by monitor number).
function Select-MonitorWallpapers([string[]]$Files, [int[]]$Monitors, [bool]$PerMonitor, [string]$Order, [string[]]$Played, $PlayedByMonitor) {
    if ($null -eq $Files -or $Files.Count -eq 0 -or $null -eq $Monitors -or $Monitors.Count -eq 0) { return ,@() }
    if (-not $PerMonitor) {
        $r = Select-Wallpaper $Files $Played $Order
        return @($Monitors | ForEach-Object { [pscustomobject]@{ Monitor = $_; Pick = $r.Pick; Played = $r.Played; CycleReset = $r.CycleReset } })
    }
    # Monitors never share a file in one rotation, unless there are fewer files than monitors.
    # ponytail: sequential skips over a file another monitor just took; it comes round again next cycle.
    $taken = @()
    foreach ($m in $Monitors) {
        $pool = @($Files | Where-Object { $taken -notcontains $_ })
        if (-not $pool) { $pool = $Files }
        $prev = if ($PlayedByMonitor) { $PlayedByMonitor["$m"] } else { @() }
        $r = Select-Wallpaper $pool @($prev) $Order
        $taken += $r.Pick
        [pscustomobject]@{ Monitor = $m; Pick = $r.Pick; Played = $r.Played; CycleReset = $r.CycleReset }
    }
}

if ($MyInvocation.InvocationName -eq '.') { return }

$rotateMutex = New-Object System.Threading.Mutex($false, 'Local\WindowseatRotate')
$mutexOwned = $false
try {
    $waitMs = if ($Auto) { 0 } else { 3000 }
    try { $mutexOwned = $rotateMutex.WaitOne($waitMs) } catch [System.Threading.AbandonedMutexException] { $mutexOwned = $true }
    if (-not $mutexOwned) {
        Write-Log 'Another rotation is already running; skipping'
        exit $(if ($Auto) { 0 } else { 1 })
    }
    Write-Log "----- Run started (Auto=$Auto) -----"
    $config = Get-Config
    $state = Get-State

    # MSIX (Store) build only: package.json exists only once App.ps1 has run from the package at least once. Checked before
    # the rotation-due gate below, so cleanup/refresh happens on every scheduled run, not just on days a rotation is due.
    if ($Auto) {
        $packageJsonPath = Join-Path $WsInstallDir 'package.json'
        $recorded = Read-Json $packageJsonPath
        if ((Test-WsPackageRecord $recorded) -and (Test-WsLocalPath $WsInstallDir) -and
            -not (Get-ChildItem -LiteralPath $WsInstallDir -Filter 'unins*.exe' -File -ErrorAction Stop)) {
            $pkg = Get-WsPackage
            if (Test-WsPackageRemoved $pkg) {
                if (-not (Test-WsLocalPath "$WsInstallDir\Uninstall.ps1")) { throw 'Missing WindowSeat uninstaller' }
                Write-Log 'MSIX package is no longer installed; running Uninstall.ps1 -Silent'
                & "$WsInstallDir\Uninstall.ps1" -Silent
                exit 0
            }
            if ($recorded -and (Test-WsPackageUpdated $pkg $recorded.version)) {
                Write-Log "MSIX package updated to $($pkg.Version) (was $($recorded.version)); refreshing program files"
                # Must run Install.ps1 from the package's own copy: its Copy-WsProgramFiles no-ops when $PSScriptRoot is
                # already $WsInstallDir, which it would be if run from here instead.
                & (Join-Path $pkg.InstallLocation 'src\Install.ps1') -FromPackage
            }
        }
    }

    if ($Auto -and -not (Test-RotationDue $config $state.lastRotation (Get-Date))) {
        Write-Log "Not time to rotate (mode=$($config.mode), paused=$($config.paused), last=$($state.lastRotation))"
        exit 0
    }

    $lively = Find-Lively
    if (-not $lively) {
        $install = Find-LivelyInstall
        if ($install -and -not [IO.File]::Exists((Join-Path $install.DataDir 'Settings.json'))) {
            Write-Log 'Lively is installed but not initialized yet; starting it'
            Start-Lively $install
            $settingsPath = Join-Path $install.DataDir 'Settings.json'
            for ($i = 0; $i -lt 20 -and -not [IO.File]::Exists($settingsPath); $i++) { Start-Sleep -Seconds 1 }
            $lively = Find-Lively
        }
    }
    if (-not $lively) { Write-Log 'ERROR: Lively not found. Nothing changed.'; exit 1 }
    Write-Log "Lively: $($lively.Exe)"

    $prunedCount = 0
    foreach ($k in @($state.imports.Keys)) {
        if (-not (Test-WsImportFolder $lively $state.imports[$k])) {
            $state.imports.Remove($k)
            $prunedCount++
        }
    }
    if ($prunedCount -gt 0) { Write-Log "Cleared $prunedCount stale Lively import entries" }

    $folder = $config.wallpaperFolder
    if (-not (Test-WsWallpaperFolder $folder) -or -not [IO.Directory]::Exists($folder)) { Write-Log "ERROR: Wallpaper folder unavailable: $folder"; exit 1 }
    $files = Get-WallpaperFiles $folder
    Write-Log "Found $(@($files).Count) wallpapers in $folder"
    if ($config.useLivelyLibrary) {
        # Copies of files already in the wallpaper folder (same SHA-256) are left out.
        $libraryItems = @(Get-LivelyLibraryItems $lively @(@($files) | ForEach-Object { Join-Path $folder $_ }) @($state.createdImports))
        Write-Log "Found $($libraryItems.Count) media wallpapers in Lively's library (identical copies skipped)"
        [string[]]$files = @(@($files) + @($libraryItems | ForEach-Object { $_.Key }) | Where-Object { $_ })
    }
    if (-not $files) { Write-Log "ERROR: No wallpapers found in $folder$(if ($config.useLivelyLibrary) { " or Lively's library" })"; exit 1 }

    # Lively monitor numbers, primary first; @(0) is a single screen. "different" only matters with more than one.
    $monitors = @(Get-LivelyMonitors $lively)
    $perMonitor = $config.screens -eq 'different' -and $monitors.Count -gt 1
    Write-Log "Monitors (Lively numbers, 0 = primary screen only): $($monitors -join ', '); screens=$($config.screens)"

    if ($File) {
        $pick = Get-WallpaperRelativePath $folder $File
        # The app passes the media file of a Lively library item; it is set by its "lively:<id>" key.
        if (-not $pick) { $pick = Get-LivelyLibraryKeyForFile $lively $File }
        if (-not $pick) { Write-Log "ERROR: Not a wallpaper inside ${folder} or Lively's library: $File"; exit 1 }
        # One file for one screen: with "different", only the primary screen changes.
        if ($perMonitor) { $monitors = @($monitors[0]) }
        $jobs = @($monitors | ForEach-Object {
            $before = if ($perMonitor) { $state.playedByMonitor["$_"] } else { $state.played }
            [pscustomobject]@{ Monitor = $_; Pick = $pick; Played = @($before | Where-Object { $_ -and $_ -ne $pick }) + $pick; CycleReset = $false }
        })
        Write-Log "Selected (chosen in the app): $pick"
    } else {
        $jobs = @(Select-MonitorWallpapers $files $monitors $perMonitor $config.order $state.played $state.playedByMonitor)
        foreach ($job in $jobs) {
            if ($job.CycleReset) { Write-Log "Every wallpaper has been shown (monitor $($job.Monitor)); starting a new cycle" }
            Write-Log "Selected ($($config.order), monitor $($job.Monitor)): $($job.Pick)"
        }
    }

    if (-not (Wait-LivelyStartup $lively)) {
        if ($prunedCount -gt 0) { Save-State $state }
        Write-Log 'ERROR: Lively could not be started.'
        exit 1
    }
    $failed = $false
    $changed = $false
    foreach ($job in $jobs) {
        $isLibrary = $job.Pick.StartsWith('lively:')
        if ($isLibrary) {
            # Already in Lively's library: set the folder as it is. Nothing is imported, so nothing is recorded for uninstall.
            $import = Get-LivelyLibraryFolder $lively $job.Pick
            if (-not $import) { Write-Log "ERROR: Lively library item is gone or not usable: $($job.Pick)"; $failed = $true; continue }
            $created = $false
            Write-Log "Using Lively library item: $import"
        } else {
            $path = Join-Path $folder $job.Pick
            if (-not (Get-WallpaperRelativePath $folder $path)) { $failed = $true; continue }
            $wallpaper = Get-Item -LiteralPath $path -ErrorAction Stop
            # state.imports is updated after each monitor, so a file shown on several monitors is imported once.
            $key = "$($job.Pick)|$($wallpaper.Length)"
            $import = Find-LivelyImport $lively $wallpaper $state.imports[$key]
            $created = -not $import
            if ($import) { Write-Log "Reusing Lively import: $import" } else { Write-Log 'No earlier Lively import; passing the file itself' }
        }

        if (-not (Invoke-LivelySetwp $lively $(if ($import) { $import } else { $wallpaper.FullName }) $job.Monitor)) { $failed = $true; continue }

        $deadline = (Get-Date).AddSeconds($(if ($created) { 30 } else { 15 }))
        $confirmed = $false
        do {
            if (-not $import) { $import = Find-LivelyImport $lively $wallpaper }
            $current = Get-LivelyWallpaper $lively $job.Monitor
            if ($import -and $current -eq $import.TrimEnd('\')) { $confirmed = $true; break }
            Start-Sleep -Milliseconds 500
        } while ((Get-Date) -lt $deadline)

        if (-not $confirmed) { Write-Log "ERROR: Lively did not switch monitor $($job.Monitor) to the wallpaper (current: $current)."; $failed = $true; continue }

        if ($perMonitor) { $state.playedByMonitor["$($job.Monitor)"] = $job.Played } else { $state.played = $job.Played }
        if (-not $isLibrary) {
            $state.imports[$key] = $import
            # Only imports Windowseat caused may be deleted on uninstall; reused ones may predate it.
            if ($created) { $state.createdImports = @($state.createdImports) + $import }
        }
        $changed = $true
        Write-Log "Wallpaper changed (monitor $($job.Monitor)): $($job.Pick)"
    }
    # State only records what was confirmed; a failed monitor keeps its old played list.
    if ($changed) { $state.lastRotation = (Get-Date).ToString('s', [cultureinfo]::InvariantCulture) }
    if ($changed -or $prunedCount -gt 0) { Save-State $state }
    exit $(if ($failed) { 1 } else { 0 })
} catch {
    Write-Log "ERROR: $($_.Exception.Message)"
    exit 1
} finally {
    if ($mutexOwned) { $rotateMutex.ReleaseMutex() }
    $rotateMutex.Dispose()
}
