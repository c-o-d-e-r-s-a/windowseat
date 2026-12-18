. "$PSScriptRoot\..\src\Rotate.ps1"

# -Auto gating
$now = [datetime]'2026-12-13T12:00:00'
function Due($Mode, $Last, $Hours = 6, $Paused = $false) {
    Test-RotationDue @{ mode = $Mode; intervalHours = $Hours; paused = $Paused } $Last $now
}
Assert (Due 'unlock' $null) 'unlock: never rotated'
Assert (Due 'unlock' '2026-12-13T11:55:00') 'unlock: over 60 s ago'
Assert (Due 'unlock' '2026-12-13T11:57:00') 'unlock: 3 min ago'
Assert (-not (Due 'unlock' '2026-12-13T11:59:10')) 'unlock: 50 s ago'
Assert (Due 'unlock' '2026-12-13T11:59:00') 'unlock: 60 s ago'
Assert (Due 'unlock' 'not a date') 'unlock: corrupt lastRotation'
Assert (Due 'unlock' '2026-12-14T12:00:00') 'unlock: lastRotation in the future (clock changed)'
Assert (Due 'daily' '2026-12-12T23:59:00') 'daily: yesterday'
Assert (-not (Due 'daily' '2026-12-13T00:01:00')) 'daily: earlier today'
Assert (Due 'hours' '2026-12-13T06:00:00') 'hours: 6 h ago'
Assert (Due 'hours' '2026-12-13T06:00:20') 'hours: just under 6 h (trigger slack)'
Assert (-not (Due 'hours' '2026-12-13T07:00:00')) 'hours: 5 h ago'
Assert (Due 'hours' '2026-12-13T10:00:00' 2) 'hours: interval 2'
Assert (Due 'signin' '2026-12-13T11:59:59') 'signin: always'
Assert (-not (Due 'manual' $null)) 'manual: never'
Assert (-not (Due 'unlock' $null 6 $true)) 'paused: never'
Assert (-not (Due 'signin' $null 6 $true)) 'paused signin: never'

# Shuffle: no repeats within a cycle, no repeat across the cycle boundary
$files = 'a.mp4', 'b.mp4', 'c\d.mp4', 'e.gif'
$played = @()
$shown = @()
for ($i = 0; $i -lt 400; $i++) {
    $r = Select-Wallpaper $files $played 'shuffle'
    $shown += $r.Pick
    $played = $r.Played
}
for ($cycle = 0; $cycle -lt 100; $cycle++) {
    $slice = $shown[($cycle * 4)..($cycle * 4 + 3)]
    Assert (@($slice | Sort-Object -Unique).Count -eq 4) "shuffle cycle $cycle has no repeats"
}
for ($i = 1; $i -lt $shown.Count; $i++) { Assert ($shown[$i] -ne $shown[$i - 1]) "shuffle never repeats back to back ($i)" }
Assert ((Select-Wallpaper @('only.mp4') @('only.mp4') 'shuffle').Pick -eq 'only.mp4') 'shuffle with one file'
Assert ((Select-Wallpaper $files @('gone.mp4', 'a.mp4', 'b.mp4', 'c\d.mp4') 'shuffle').Pick -eq 'e.gif') 'shuffle ignores deleted files in played'

# Sequential: sorted order, wrap-around, deleted last file
$r = Select-Wallpaper @('b.mp4', 'A.mp4', 'c.mp4') @() 'sequential'
Assert ($r.Pick -eq 'A.mp4') 'sequential starts at the first sorted file'
$r = Select-Wallpaper @('b.mp4', 'A.mp4', 'c.mp4') $r.Played 'sequential'
Assert ($r.Pick -eq 'b.mp4') 'sequential next'
$r = Select-Wallpaper @('b.mp4', 'A.mp4', 'c.mp4') @('A.mp4', 'b.mp4', 'c.mp4') 'sequential'
Assert ($r.Pick -eq 'A.mp4' -and $r.CycleReset -and $r.Played.Count -eq 1) 'sequential wraps around'
Assert ((Select-Wallpaper @('a.mp4', 'c.mp4') @('b.mp4') 'sequential').Pick -eq 'c.mp4') 'sequential continues after a deleted file'

# Monitor numbers: primary first, number from the device name
function Fake-Screen($Name, $Primary) { [pscustomobject]@{ DeviceName = $Name; Primary = $Primary } }
Assert ((Get-WsMonitorNumbers @(Fake-Screen '\\.\DISPLAY2' $false; Fake-Screen '\\.\DISPLAY1' $true)) -join ',' -eq '1,2') 'monitors: primary first'
Assert ((Get-WsMonitorNumbers @(Fake-Screen '\\.\DISPLAY1' $false; Fake-Screen '\\.\DISPLAY3' $true; Fake-Screen '\\.\DISPLAY2' $false)) -join ',' -eq '3,1,2') 'monitors: a non-1 primary leads'
Assert (@(Get-WsMonitorNumbers @(Fake-Screen '\\.\DISPLAY1' $true)).Count -eq 1) 'monitors: one screen is an array'
Assert (@(Get-WsMonitorNumbers @(Fake-Screen 'weird' $true)).Count -eq 0) 'monitors: unknown device name is skipped'

# Several monitors: "same" shares one pick and one played list; "different" picks and tracks per monitor
$files = 'a.mp4', 'b.mp4', 'c.mp4'
$jobs = Select-MonitorWallpapers $files @(1, 2) $false 'shuffle' @() @{}
Assert ($jobs.Count -eq 2 -and $jobs[0].Pick -eq $jobs[1].Pick -and $jobs[0].Monitor -eq 1 -and $jobs[1].Monitor -eq 2) 'same: one pick on every monitor'
$oneJob = @(Select-MonitorWallpapers $files @(0) $false 'shuffle' @() @{})
Assert ($oneJob.Count -eq 1 -and $oneJob[0].Monitor -eq 0 -and $oneJob[0].Pick -in $files) 'one monitor: one valid job'
$byMonitor = @{ '1' = @('a.mp4'); '2' = @('b.mp4', 'c.mp4') }
$jobs = Select-MonitorWallpapers $files @(1, 2) $true 'sequential' @('c.mp4') $byMonitor
Assert ($jobs[0].Pick -eq 'b.mp4' -and $jobs[1].Pick -eq 'a.mp4' -and $jobs[1].CycleReset) 'different sequential: each monitor follows its own list, ignoring played'
Assert ($jobs[0].Played -join ',' -eq 'a.mp4,b.mp4' -and $jobs[1].Played -join ',' -eq 'a.mp4') 'different: played lists stay separate'
$jobs = Select-MonitorWallpapers $files @(1, 2) $true 'shuffle' @() @{ '1' = @('a.mp4', 'b.mp4'); '2' = @('b.mp4', 'c.mp4') }
Assert ($jobs[0].Pick -eq 'c.mp4' -and $jobs[1].Pick -eq 'a.mp4') 'different shuffle: remaining files are per monitor'
$jobs = Select-MonitorWallpapers $files @(1, 2) $true 'shuffle' @() @{}
Assert ($jobs.Count -eq 2 -and $jobs[0].Played.Count -eq 1) 'different: no history yet is fine'
foreach ($order in 'shuffle', 'sequential') {
    $by = @{}
    for ($i = 0; $i -lt 200; $i++) {
        $jobs = @(Select-MonitorWallpapers @('a.mp4', 'b.mp4', 'c.mp4') @(1, 2, 3) $true $order @() $by)
        Assert (@($jobs.Pick | Sort-Object -Unique).Count -eq 3) "different ${order}: three monitors, three files ($i)"
        foreach ($j in $jobs) { $by["$($j.Monitor)"] = $j.Played }
    }
    $by = @{}
    for ($i = 0; $i -lt 200; $i++) {
        $jobs = @(Select-MonitorWallpapers @('a.mp4', 'b.mp4') @(1, 2) $true $order @() $by)
        Assert ($jobs[0].Pick -ne $jobs[1].Pick) "different ${order}: two monitors never match ($i)"
        foreach ($j in $jobs) { $by["$($j.Monitor)"] = $j.Played }
    }
}
$jobs = @(Select-MonitorWallpapers @('only.mp4') @(1, 2) $true 'shuffle' @() @{})
Assert ($jobs.Count -eq 2 -and $jobs[0].Pick -eq 'only.mp4' -and $jobs[1].Pick -eq 'only.mp4') 'different: fewer files than monitors may repeat'

# Relative paths under a folder with spaces and non-ASCII characters
$root = Join-Path $env:TEMP "Tëst Földer 张 $([guid]::NewGuid())"
[void][IO.Directory]::CreateDirectory((Join-Path $root 'Sub földer'))
try {
    'x' | Set-Content -LiteralPath (Join-Path $root 'Ünïcode 张.mp4')
    'x' | Set-Content -LiteralPath (Join-Path $root 'Sub földer\clip.WEBM')
    'x' | Set-Content -LiteralPath (Join-Path $root 'notes.txt')
    $found = Get-WallpaperFiles $root
    Assert ($found.Count -eq 2) "finds only wallpapers (found $($found -join ', '))"
    Assert ($found -contains 'Ünïcode 张.mp4' -and $found -contains 'Sub földer\clip.WEBM') 'paths are relative to the folder'
    foreach ($f in $found) { Assert (Test-Path -LiteralPath (Join-Path $root $f)) "relative path resolves: $f" }
    Assert ((Get-WallpaperFiles (Join-Path $root 'Sub földer')).Count -eq 1) 'single result is still an array'

    # -File: only an existing wallpaper inside the folder
    Assert ((Get-WallpaperRelativePath $root (Join-Path $root 'Sub földer\clip.WEBM')) -eq 'Sub földer\clip.WEBM') '-File: file in a subfolder'
    Assert ((Get-WallpaperRelativePath "$root\" (Join-Path $root 'Ünïcode 张.mp4')) -eq 'Ünïcode 张.mp4') '-File: folder with a trailing backslash'
    Assert (-not (Get-WallpaperRelativePath $root (Join-Path $root 'notes.txt'))) '-File: wrong extension'
    Assert (-not (Get-WallpaperRelativePath $root (Join-Path $root 'missing.mp4'))) '-File: missing file'
    Assert (-not (Get-WallpaperRelativePath (Join-Path $root 'Sub földer') (Join-Path $root 'Sub földer\..\Ünïcode 张.mp4'))) '-File: .. climbs out'
    Assert (-not (Get-WallpaperRelativePath (Join-Path $root 'Sub') (Join-Path $root 'Sub földer\clip.WEBM'))) '-File: sibling folder with the same prefix'
    Assert (-not (Get-WallpaperRelativePath $root '')) '-File: empty path'
    Remove-Item -LiteralPath (Join-Path $root 'Sub földer\clip.WEBM'), (Join-Path $root 'Ünïcode 张.mp4')
    Assert ((Get-WallpaperFiles $root).Count -eq 0) 'empty folder gives no wallpapers'
} finally {
    Remove-Item -LiteralPath $root -Recurse -Force
}

# Lively library keys ("lively:<id>") are picked like files; a file path can never look like one
$pool = @('a.mp4', 'lively:ok.gif', 'lively:ok.pic')
$seen = @(); $played = @()
for ($i = 0; $i -lt 3; $i++) { $r = Select-Wallpaper $pool $played 'shuffle'; $played = $r.Played; $seen += $r.Pick }
Assert (@($seen | Sort-Object -Unique).Count -eq 3) 'library keys are shuffled like files'
Assert (-not (Get-WallpaperRelativePath $env:TEMP 'lively:ok.gif')) 'a library key is not a wallpaper file path'