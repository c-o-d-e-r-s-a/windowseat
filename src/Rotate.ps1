# Changes the wallpaper. -Auto is used by the scheduled task and obeys config.mode; without it, always rotate.
param([switch]$Auto)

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
    $root = (Get-Item -LiteralPath $Folder).FullName.TrimEnd('\')
    [string[]]$files = Get-ChildItem -LiteralPath $root -File -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $WsExtensions -contains $_.Extension } |
        ForEach-Object { $_.FullName.Substring($root.Length + 1) }
    if (-not $files) { return ,@() }
    [Array]::Sort($files, [StringComparer]::OrdinalIgnoreCase)
    ,$files
}

# Returns @{ Pick; Played; CycleReset }. Played is what state.played becomes once Pick is confirmed.
function Select-Wallpaper([string[]]$Files, [string[]]$Played, [string]$Order) {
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

if ($MyInvocation.InvocationName -eq '.') { return }

try {
    Write-Log "----- Run started (Auto=$Auto) -----"
    $config = Get-Config
    $state = Get-State

    if ($Auto -and -not (Test-RotationDue $config $state.lastRotation (Get-Date))) {
        Write-Log "Not time to rotate (mode=$($config.mode), paused=$($config.paused), last=$($state.lastRotation))"
        exit 0
    }

    $lively = Find-Lively
    if (-not $lively) { Write-Log 'ERROR: Lively not found. Nothing changed.'; exit 1 }
    Write-Log "Lively: $($lively.Exe)"

    $folder = $config.wallpaperFolder
    if (-not (Test-Path -LiteralPath $folder -PathType Container)) { Write-Log "ERROR: Wallpaper folder does not exist: $folder"; exit 1 }
    $files = Get-WallpaperFiles $folder
    if (-not $files) { Write-Log "ERROR: No wallpapers found in $folder"; exit 1 }
    Write-Log "Found $($files.Count) wallpapers in $folder"
    if ($config.screens -eq 'different') { Write-Log 'screens=different is not supported yet; changing the primary screen only' }

    $choice = Select-Wallpaper $files $state.played $config.order
    if ($choice.CycleReset) { Write-Log 'Every wallpaper has been shown; starting a new cycle' }
    $file = Get-Item -LiteralPath (Join-Path $folder $choice.Pick)
    Write-Log "Selected ($($config.order)): $($choice.Pick)"

    $key = "$($choice.Pick)|$($file.Length)"
    $import = $state.imports[$key]
    if ($import -and -not (Test-Path -LiteralPath (Join-Path $import $file.Name))) { $import = $null }
    if (-not $import) { $import = Find-LivelyImport $lively $file }
    $created = -not $import
    if ($import) { Write-Log "Reusing Lively import: $import" } else { Write-Log 'No earlier Lively import; passing the file itself' }

    if (-not (Invoke-LivelySetwp $lively $(if ($import) { $import } else { $file.FullName }))) { exit 1 }

    $deadline = (Get-Date).AddSeconds(15)
    $confirmed = $false
    do {
        if (-not $import) { $import = Find-LivelyImport $lively $file }
        $current = Get-LivelyWallpaper $lively
        if ($import -and $current -eq $import.TrimEnd('\')) { $confirmed = $true; break }
        Start-Sleep -Milliseconds 500
    } while ((Get-Date) -lt $deadline)

    if (-not $confirmed) { Write-Log "ERROR: Lively did not switch to the wallpaper (current: $current). State not updated."; exit 1 }

    $state.played = $choice.Played
    $state.lastRotation = (Get-Date).ToString('s')
    $state.imports[$key] = $import
    # Only imports Windowseat caused may be deleted on uninstall; reused ones may predate it.
    if ($created) { $state.createdImports = @($state.createdImports) + $import }
    Save-State $state
    Write-Log "Wallpaper changed: $($choice.Pick)"
    exit 0
} catch {
    Write-Log "ERROR: $($_.Exception.Message)"
    exit 1
}
