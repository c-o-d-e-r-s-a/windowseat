# Robustness checks: stale imports, Lively missing/uninitialized, concurrency, clock edge cases,
# disk/file failures, 200-round config/state fuzzing, 500-wallpaper performance, and negative controls.
$ErrorActionPreference = 'Stop'

$previous = $env:LOCALAPPDATA
$work = Join-Path $env:TEMP ("ws-robust-" + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
try {
    $env:LOCALAPPDATA = $work
    . "$PSScriptRoot\..\src\Rotate.ps1"

    # --- 1. Clock & time edge cases (backward clock, DST/TZ, year 2038, corrupt date, weeks later) ---
    $now = [datetime]'2026-12-16T12:00:00'
    Assert (Test-RotationDue @{ mode = 'unlock'; intervalHours = 6; paused = $false } '2026-12-16T13:00:00' $now) 'future lastRotation (clock set back) does not block unlock'
    Assert (Test-RotationDue @{ mode = 'daily'; intervalHours = 6; paused = $false } '2026-12-16T13:00:00' $now) 'future lastRotation does not block daily'
    Assert (Test-RotationDue @{ mode = 'hours'; intervalHours = 6; paused = $false } '2026-12-16T13:00:00' $now) 'future lastRotation does not block hours'
    Assert (Test-RotationDue @{ mode = 'unlock'; intervalHours = 6; paused = $false } '2026-11-01T01:30:00' ([datetime]'2026-11-01T01:35:00')) 'DST fallback: 5 min elapsed rotates'
    Assert (Test-RotationDue @{ mode = 'hours'; intervalHours = 1; paused = $false } '2026-03-08T01:30:00' ([datetime]'2026-03-08T03:00:00')) 'DST spring-forward: 1.5h elapsed rotates for 1h'
    Assert (Test-RotationDue @{ mode = 'daily'; intervalHours = 6; paused = $false } '2038-01-19T03:14:07' ([datetime]'2038-01-20T09:00:00')) 'year-2038 date works'
    Assert (Test-RotationDue @{ mode = 'unlock'; intervalHours = 6; paused = $false } 'not-a-timestamp' $now) 'unparseable lastRotation rotates'
    Assert (Test-RotationDue @{ mode = 'daily'; intervalHours = 6; paused = $false } '2026-10-01T09:00:00' $now) 'resume after weeks rotates'

    # --- 2. Stale imports & Lively edge cases (Store switch, corrupt WallpaperLayout/Settings, missing WallpaperDir) ---
    $lib = Join-Path $work 'StoreLib'
    [void][IO.Directory]::CreateDirectory("$lib\SaveData\wptmp")
    $lively = [pscustomobject]@{ WallpaperDir = $lib; DataDir = $lib; Store = $true }
    $staleDir = Join-Path $work 'OldInstallerLib\SaveData\wptmp\stale1'
    [void][IO.Directory]::CreateDirectory($staleDir)
    [IO.File]::WriteAllText("$staleDir\LivelyInfo.json", '{"Type":7,"FileName":"a.mp4"}')
    [IO.File]::WriteAllText("$staleDir\a.mp4", 'abc')
    [IO.File]::WriteAllText("$work\a.mp4", 'abc')
    Assert (-not (Test-WsImportFolder $lively $staleDir)) 'stale import under removed Lively library is rejected'
    Assert ($null -eq (Find-LivelyImport $lively ([IO.FileInfo]::new("$work\a.mp4")) $staleDir)) 'Find-LivelyImport ignores stale cached path'

    # Corrupt Settings.json / WallpaperLayout.json / missing WallpaperDir
    $badLivelyData = Join-Path $work 'Lively Wallpaper'
    [void][IO.Directory]::CreateDirectory($badLivelyData)
    [IO.File]::WriteAllText("$badLivelyData\Settings.json", '{ corrupt json')
    [IO.File]::WriteAllText("$badLivelyData\WallpaperLayout.json", '{ not an array')
    Assert ($null -eq (Get-LivelyWallpaper ([pscustomobject]@{ DataDir = $badLivelyData; Store = $false }) 0)) 'corrupt WallpaperLayout returns null'
    $allThrew = $false
    try { [void](Get-LivelyWallpaper ([pscustomobject]@{ DataDir = $badLivelyData; Store = $false }) -All) } catch { $allThrew = $true }
    Assert $allThrew 'Get-LivelyWallpaper -All throws on corrupt layout so Uninstall keeps imports'

    # Locked WallpaperLayout.json returns null on single-monitor query
    [IO.File]::WriteAllText("$badLivelyData\WallpaperLayout.json", '[]')
    $lockStream = [IO.File]::Open("$badLivelyData\WallpaperLayout.json", 'Open', 'ReadWrite', 'None')
    try {
        Assert ($null -eq (Get-LivelyWallpaper ([pscustomobject]@{ DataDir = $badLivelyData; Store = $false }) 0)) 'locked WallpaperLayout returns null without crashing'
    } finally { $lockStream.Dispose() }

    # Missing WallpaperDir / target deleted before setwp / invalid monitor
    $missingLib = [pscustomobject]@{ WallpaperDir = "$work\MissingLib"; DataDir = $badLivelyData; Store = $false }
    Assert ($null -eq (Find-LivelyImport $missingLib ([IO.FileInfo]::new("$work\a.mp4")) $null)) 'missing wptmp returns null'
    Assert (-not (Invoke-LivelySetwp $lively "$work\does-not-exist.mp4" 0)) 'missing target file returns false'

    # --- 3. Disk & file edge cases (read-only data dir, path > 260, unplugged drive, locked wallpaper, deleted between scan & setwp) ---
    $roDir = Join-Path $work 'ReadOnlyDir'
    [void][IO.Directory]::CreateDirectory($roDir)
    $roFile = Join-Path $roDir 'config.json'
    [IO.File]::WriteAllText($roFile, '{"version":1,"mode":"daily"}')
    [IO.File]::SetAttributes($roFile, [IO.FileAttributes]::ReadOnly)
    $saveThrew = $false
    try { Save-Config @{ version = 1; mode = 'unlock' } $roFile } catch { $saveThrew = $true }
    Assert $saveThrew 'saving over read-only config throws cleanly'
    Assert ((Get-Config $roFile).mode -eq 'daily') 'failed save over read-only config keeps previous file intact'
    [IO.File]::SetAttributes($roFile, [IO.FileAttributes]::Normal)

    $longPath = Join-Path $work (('a' * 120) + '\' + ('b' * 120) + '\wall.mp4')
    Assert (-not (Test-WsLocalPath $longPath -AllowMissing)) 'path >= 260 chars is rejected cleanly'
    Assert (-not (Test-WsLocalPath 'Q:\UnpluggedDrive\Wallpapers')) 'missing/unplugged drive folder fails Test-WsLocalPath'
    Assert ((Test-WsWallpaperFolder 'Q:\UnpluggedDrive\Wallpapers')) 'unplugged drive config path is preserved without crashing'
    Assert ((Get-WallpaperFiles 'Q:\UnpluggedDrive\Wallpapers').Count -eq 0) 'unplugged drive gives empty list without throwing'

    # --- 4. Atomic JSON & 50-iteration concurrency stress test ---
    $concPath = Join-Path $work 'conc.json'
    Save-Json ([ordered]@{ version = 1; mode = 'unlock'; count = 0 }) $concPath
    $jobs = 1..4 | ForEach-Object {
        $id = $_
        Start-Job -ScriptBlock {
            param($CommonPath, $TargetPath, $WorkerId)
            . $CommonPath
            for ($i = 1; $i -le 50; $i++) {
                try { Save-Json ([ordered]@{ version = 1; mode = 'daily'; worker = $WorkerId; iter = $i }) $TargetPath } catch {}
                $read = Read-Json $TargetPath
                if ($null -eq $read) { throw "Read-Json returned null during concurrent write ($WorkerId/$i)" }
            }
        } -ArgumentList (Resolve-Path "$PSScriptRoot\..\src\Common.ps1").Path, $concPath, $id
    }
    try {
        Wait-Job -Job $jobs | Out-Null
        foreach ($j in $jobs) {
            if ($j.State -eq 'Failed') { throw "Concurrency job failed: $($j.ChildJobs[0].JobStateInfo.Reason.Message)" }
            Receive-Job -Job $j -ErrorAction Stop | Out-Null
        }
    } finally { Remove-Job -Job $jobs -Force -ErrorAction SilentlyContinue }
    $finalObj = Read-Json $concPath
    Assert ($null -ne $finalObj -and $finalObj.version -eq 1) 'final JSON after 200 concurrent writes is valid'
    Assert ((Get-ChildItem -LiteralPath $work -Filter 'conc.json*.tmp').Count -eq 0) 'no leftover temp files after concurrent writes'

    # --- 5. 200-round fuzz test on config.json and state.json ---
    $rng = [Random]::new(42)
    $pool = 'a.mp4', 'b.mp4', 'sub\c.mp4'
    $mutations = @(
        { param($d) $d.version = 'one' },
        { param($d) $d.mode = $null },
        { param($d) $d.mode = @(1,2,3) },
        { param($d) $d.intervalHours = -5 },
        { param($d) $d.intervalHours = 999999999999 },
        { param($d) $d.dailyTime = '25:99' },
        { param($d) $d.order = 42 },
        { param($d) $d.screens = @{} },
        { param($d) $d.wallpaperFolder = 'C:\Windows\System32' },
        { param($d) $d.paused = 'true' },
        { param($d) $d.language = '../../etc/passwd' },
        { param($d) $d.theme = 'neon' },
        { param($d) $d.played = 'not-an-array' },
        { param($d) $d.played = @(1, $null, 'a.mp4') },
        { param($d) $d.imports = @('wrong-type') },
        { param($d) $d.createdImports = @{ bad = 1 } },
        { param($d) $d.playedByMonitor = @{ 'evil' = @('a.mp4'); '1' = 99; '2' = @('b.mp4', $null) } },
        { param($d) $d.lastRotation = @('2026-01-01') },
        { param($d) $d.welcomeDone = 'yes' }
    )
    $fuzzCfg = Join-Path $work 'fuzz-config.json'
    $fuzzState = Join-Path $work 'fuzz-state.json'
    for ($round = 0; $round -lt 200; $round++) {
        $cfg = [ordered]@{ version = 1; mode = 'unlock'; intervalHours = 6; dailyTime = '09:00'; order = 'shuffle'; screens = 'same'
                           wallpaperFolder = $WsDefaultWallpaperFolder; paused = $false; language = 'auto'; theme = 'dark'; keepMe = "k$round" }
        $st = [ordered]@{ played = @('a.mp4'); lastRotation = '2026-12-16T00:00:00'; imports = @{}; createdImports = @(); playedByMonitor = @{}; keepState = $round }
        for ($k = 0; $k -lt 3; $k++) {
            $m = $mutations[$rng.Next($mutations.Count)]
            & $m $cfg
            & $m $st
        }
        $cfgText = ($cfg | ConvertTo-Json -Depth 4)
        $stText = ($st | ConvertTo-Json -Depth 4)
        if ($round % 20 -eq 0) {
            # Truncated JSON
            $cfgText = $cfgText.Substring(0, [Math]::Min(10, $cfgText.Length))
            $stText = $stText.Substring(0, [Math]::Min(10, $stText.Length))
        }
        [IO.File]::WriteAllText($fuzzCfg, $cfgText, [Text.Encoding]::UTF8)
        [IO.File]::WriteAllText($fuzzState, $stText, [Text.Encoding]::UTF8)
        $lc = Get-Config $fuzzCfg
        $ls = Get-State $fuzzState
        Assert ($lc.mode -in 'unlock','daily','hours','signin','manual') "fuzz $round config mode valid"
        if ($round % 20 -ne 0) { Assert ($lc.keepMe -eq "k$round" -and $ls.keepState -eq $round) "fuzz $round preserves unknown keys" }
        [void](Test-RotationDue $lc $ls.lastRotation $now)
        $pick = Select-MonitorWallpapers $pool @(1, 2) ($lc.screens -eq 'different') $lc.order $ls.played $ls.playedByMonitor
        Assert ($pick.Count -eq 2) "fuzz $round selection succeeded"
    }

    # --- 6. 500-wallpaper scan + select + import lookup under 3 s ---
    $w500 = Join-Path $work 'w500'
    $imp500 = Join-Path $work 'imp500\SaveData\wptmp'
    [void][IO.Directory]::CreateDirectory($w500)
    [void][IO.Directory]::CreateDirectory($imp500)
    for ($i = 1; $i -le 500; $i++) {
        $n = ('w-{0:D3}.mp4' -f $i)
        [IO.File]::WriteAllBytes("$w500\$n", [byte[]](1..16))
        $d = "$imp500\d$i"
        [void][IO.Directory]::CreateDirectory($d)
        [IO.File]::WriteAllText("$d\LivelyInfo.json", "{`"Type`":7,`"FileName`":`"$n`"}")
        [IO.File]::WriteAllBytes("$d\$n", [byte[]](1..16))
    }
    $t0 = Get-Date
    $f500 = Get-WallpaperFiles $w500
    $j500 = @(Select-MonitorWallpapers $f500 @(0) $false 'shuffle' @() @{})
    $wi500 = Get-Item -LiteralPath (Join-Path $w500 $j500[0].Pick)
    $found500 = Find-LivelyImport ([pscustomobject]@{ WallpaperDir = (Join-Path $work 'imp500') }) $wi500 $null
    $elapsed500 = ((Get-Date) - $t0).TotalSeconds
    Assert ($f500.Count -eq 500 -and $null -ne $found500 -and $elapsed500 -lt 3.0) "500 wallpapers scan+select+lookup took ${elapsed500}s (limit 3s)"

    # --- 7. Negative controls (scratch copies of vulnerable behavior) ---
    function Test-RotationDue-NoFutureGuard($Config, [string]$LastRotation, [datetime]$Now) {
        $last = [datetime]::MinValue
        $known = [datetime]::TryParseExact($LastRotation, 's', [cultureinfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref]$last)
        if (-not $known) { return $true }
        ($Now - $last).TotalSeconds -ge 60
    }
    Assert ((-not (Test-RotationDue-NoFutureGuard @{ mode = 'unlock' } '2026-12-16T13:00:00' $now)) -and
            (Test-RotationDue @{ mode = 'unlock'; intervalHours = 6; paused = $false } '2026-12-16T13:00:00' $now)) 'negative control: future lastRotation guard'

    function Find-LivelyImport-TrustCache($Lively, [IO.FileInfo]$File, [string]$Cached) {
        if ($Cached -and [IO.Directory]::Exists($Cached)) { return $Cached }
    }
    Assert ((Find-LivelyImport-TrustCache $lively ([IO.FileInfo]::new("$work\a.mp4")) $staleDir) -eq $staleDir -and
            $null -eq (Find-LivelyImport $lively ([IO.FileInfo]::new("$work\a.mp4")) $staleDir)) 'negative control: stale import root check'
} finally {
    $env:LOCALAPPDATA = $previous
    if ([IO.Directory]::Exists($work)) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
}
