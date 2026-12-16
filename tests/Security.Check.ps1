$ErrorActionPreference = 'Stop'
$previous = $env:LOCALAPPDATA
$work = Join-Path $env:TEMP "ws-local José 張 $([guid]::NewGuid())"
[void][IO.Directory]::CreateDirectory($work)
try {
    $env:LOCALAPPDATA = $work
    . "$PSScriptRoot\..\src\App.ps1"
    $root = $WsDefaultWallpaperFolder
    [void][IO.Directory]::CreateDirectory($root)
    $name = 'it''s “a” $wall;paper & ünï #100% [1]!.mp4'
    $path = Join-Path $root $name
    [IO.File]::WriteAllBytes($path, [byte[]](1,2,3))
    [IO.File]::WriteAllBytes((Join-Path $root 'empty.mp4'), [byte[]]@())
    [void][IO.Directory]::CreateDirectory((Join-Path $root 'album.mp4'))
    $files = Get-WallpaperFiles $root
    Assert ($files.Count -eq 1 -and $files[0] -ceq $name) 'only nonempty media files are listed'
    Assert ((Get-WallpaperRelativePath $root $path) -ceq $name) 'literal wallpaper name survives selection'
    Assert (-not (Test-WsWallpaperFolder ([IO.Path]::GetPathRoot($root)))) 'a drive root is not a collection'
    Assert (-not (Test-WsWallpaperFolder '\\example.invalid\wallpapers')) 'local collections only'
    Assert (-not (Test-WsLocalPath ($path.Replace('“','"')))) 'double quotes are not Windows filename characters'
    Assert ((Get-WsPreviewUri $path).LocalPath -ceq $path) 'URI points to the selected file'
    $locked = [IO.File]::Open($path, 'Open', 'Read', 'None')
    try { Assert (-not (Get-WallpaperRelativePath $root $path)) 'locked selection is skipped' } finally { $locked.Dispose() }
    & {
        function Start-Process($FilePath, $ArgumentList, [switch]$PassThru, $WindowStyle) {
            Assert ($ArgumentList.Count -eq 5 -and $ArgumentList[2] -ceq "`"$path`"" -and $ArgumentList[4] -eq '2') 'Lively receives a single quoted path and monitor'
            $process = [pscustomobject]@{}
            $process | Add-Member ScriptMethod WaitForExit { $true } -PassThru
        }
        Assert (Invoke-LivelySetwp @{ Exe = 'stub'; DataDir = $WsLivelyView } $path 2) 'Lively argument formatting without playback'
    }
    $receiver = Join-Path $work 'Read arguments.ps1'
    Set-Content -LiteralPath $receiver -Encoding UTF8 -Value 'param([string]$File) Set-Content -LiteralPath "$PSScriptRoot\received.txt" -Encoding UTF8 -Value $File'
    $child = Start-WsPowerShell $receiver @('-File', $path)
    try {
        if (-not $child.WaitForExit(15000)) { $child.Kill(); throw 'Argument check timed out' }
        Assert ($child.ExitCode -eq 0 -and (Get-Content -LiteralPath "$work\received.txt" -Encoding UTF8) -ceq $path) 'PowerShell child receives one intact path'
    } finally { $child.Dispose() }

    foreach ($page in 'wallpaper-sites.md','my-recommendations.md') {
        $rows = @(Get-WsMarkdownRows (Read-WsPage "$PSScriptRoot\..\docs\$page"))
        $column = if ($page -eq 'wallpaper-sites.md') { 0 } else { 1 }
        Assert ($rows.Count -gt 0) "$page has table rows"
        foreach ($row in $rows) {
            $link = Get-WsMarkdownLink $row[$column]
            if ($row[$column] -ceq 'TODO: moewalls.com link') {
                Assert (-not $link) 'unpublished recommendation is plain text'
                continue
            }
            Assert ($link.Url -like 'https://*') "expected HTTPS page in $($row[$column])"
        }
    }
    Assert (-not (Get-WsMarkdownLink '[local](notes.txt)')) 'relative document link is not a web page'
    Assert (-not (Test-WsWebUrl 'file:///notes.txt')) 'only web addresses open in browser'
    $app = Get-Content -LiteralPath "$PSScriptRoot\..\src\App.ps1" -Raw -Encoding UTF8
    [xml]$markup = [regex]::Match($app, '(?s)<Window .*?</Window>').Value
    $starter = $markup.SelectSingleNode("//*[local-name()='CheckBox' and @*[local-name()='Name']='WelcomeStarter']")
    Assert ($starter.IsChecked -eq 'False') 'starter pack requires an explicit choice at welcome'

    $workflow = Get-Content -LiteralPath "$PSScriptRoot\..\.github\workflows\release.yml" -Raw -Encoding UTF8
    Assert ($workflow.Contains("tags: ['v*']") -and $workflow -notmatch 'pull_request') 'release is tag-only'
    Assert ($workflow.Contains('persist-credentials: false')) 'checkout does not retain credentials'
    Assert ($workflow -match '\$env:TAG -cnotmatch ''([^'']+)''') 'release tag format is checked'
    $format = $Matches[1]
    Assert ('v1.2.3' -cmatch $format -and 'v0.0.1-test' -cmatch $format -and 'v1' -cnotmatch $format) 'release tag format'
    foreach ($action in [regex]::Matches($workflow, 'uses:\s*(\S+)')) {
        Assert ($action.Groups[1].Value -match '@[0-9a-f]{40}\z') 'workflow actions pinned to full revisions'
    }
    $culture = [Threading.Thread]::CurrentThread.CurrentCulture
    try {
        foreach ($code in 'tr-TR','ar-SA','th-TH','de-DE','ja-JP') {
            [Threading.Thread]::CurrentThread.CurrentCulture = [cultureinfo]::GetCultureInfo($code)
            [xml]$task = Get-WsScheduleXml -Mode daily -DailyTime '7:30' -InstallDir "$work\José & 張"
            Assert ($task.Task.Triggers.CalendarTrigger.StartBoundary -ceq '2024-01-01T07:30:00') "$code daily schedule"
            Assert ($task.Task.Actions.Exec.Arguments.Contains("$work\José & 張\Rotate.ps1")) "$code task path"
            Assert (-not (Test-RotationDue @{mode='daily'} '2026-12-16T07:30:00' ([datetime]::new(2026,12,16,12,0,0)))) "$code ISO date"
        }
    } finally { [Threading.Thread]::CurrentThread.CurrentCulture = $culture }

    Save-Json @{ mode = @('daily'); dailyTime = @('10:15'); language = 'invalid'; wallpaperFolder = $root; version = 0 } $WsConfigPath
    $config = Get-Config
    Assert ($config.mode -eq 'unlock' -and $config.dailyTime -eq '09:00' -and $config.language -eq 'auto' -and $config.version -eq 1) 'typed config defaults'
    Save-Json @{ welcomeDone = 'true'; createdImports = 'a'; played = 2 } $WsStatePath
    $state = Get-State
    Assert (-not $state.welcomeDone -and !$state.createdImports.Count -and !$state.played.Count) 'typed state defaults'

    Write-Log "first`r`nsecond"
    $lines = @(Get-Content -LiteralPath $WsLogPath -Encoding UTF8)
    Assert ($lines.Count -eq 1 -and $lines[0] -match 'first +second') 'one log record per event'
    [IO.File]::WriteAllText($WsLogPath, ('x' * (1MB + 1)))
    Write-Log 'next'
    Assert ([IO.File]::Exists($WsOldLogPath) -and [IO.FileInfo]::new($WsLogPath).Length -lt 128) 'one rotated log'

    $WsStartMenuDir = Join-Path $work 'Programs\WindowSeat shortcuts'
    [void][IO.Directory]::CreateDirectory($WsStartMenuDir)
    [IO.File]::WriteAllText("$WsStartMenuDir\personal.lnk", 'mine')
    Set-WsShortcuts $root
    # Shell.Application's Arguments getter returns at most 259 characters. Check the stored Unicode string.
    $expected = "--headless `"$WsPowerShell`" -NoProfile -ExecutionPolicy Bypass -File `"$WsInstallDir\App.ps1`""
    $bytes = [IO.File]::ReadAllBytes("$WsStartMenuDir\WindowSeat.lnk")
    Assert ([BitConverter]::ToString($bytes).Contains([BitConverter]::ToString([Text.Encoding]::Unicode.GetBytes($expected)))) 'full shortcut program and script paths'
    Remove-WsShortcuts
    Assert ([IO.File]::Exists("$WsStartMenuDir\personal.lnk") -and -not [IO.File]::Exists("$WsStartMenuDir\WindowSeat.lnk")) 'keep unrelated shortcuts'

    . "$PSScriptRoot\..\src\Uninstall.ps1"
    Assert ($WsInstallDir -eq "$work\Programs\Windowseat") 'cleanup runs only inside test profile'
    [void][IO.Directory]::CreateDirectory($WsInstallDir)
    [IO.File]::WriteAllText("$WsInstallDir\App.ps1", '# installed')
    [IO.File]::WriteAllText("$WsInstallDir\notes.txt", 'mine')
    Remove-WsProgramFiles
    Assert ([IO.File]::Exists("$WsInstallDir\notes.txt") -and -not [IO.File]::Exists("$WsInstallDir\App.ps1")) 'remove only shipped files'

    $lively = @{ WallpaperDir = "$work\Library"; DataDir = "$work\Library" }
    $import = "$work\Library\SaveData\wptmp\sample"
    [void][IO.Directory]::CreateDirectory($import)
    [IO.File]::WriteAllText("$import\LivelyInfo.json", '{}')
    [IO.File]::WriteAllText("$import\clip.mp4", 'one')
    [IO.File]::WriteAllText("$work\Library\WallpaperLayout.json", '[]')
    $record = @{ createdImports = @($import); imports = @{ 'clip.mp4|3' = $import } }
    Assert ((Find-LivelyImport $lively ([IO.FileInfo]::new("$import\clip.mp4")) $import) -eq $import) 'verified import reuse'
    Assert (-not (Test-WsImportFolder $lively $root)) 'only the current library is eligible'
    Remove-WsImports $lively $record
    Assert (-not [IO.Directory]::Exists($import)) 'known unused test import removed'

    $WsDefaultWallpaperFolder = Join-Path $work 'PackTest'
    $pack = "$WsDefaultWallpaperFolder\Starter pack"
    [void][IO.Directory]::CreateDirectory($pack)
    $credits = "$pack\credits.txt"
    [IO.File]::WriteAllText($credits, 'old')
    $record = @{ starterPack = @{ 'Starter pack\credits.txt' = 3 }
                 starterHashes = @{ 'Starter pack\credits.txt' = (Get-FileHash -LiteralPath $credits).Hash } }
    [IO.File]::WriteAllText($credits, 'new')
    Remove-WsStarterFiles $record
    Assert ([IO.File]::Exists($credits)) 'same-length user edit kept'
    [IO.File]::WriteAllText($credits, 'old')
    Remove-WsStarterFiles $record
    Assert (-not [IO.Directory]::Exists($WsDefaultWallpaperFolder)) 'unchanged recorded starter file removed'
} finally {
    $env:LOCALAPPDATA = $previous
    [IO.Directory]::Delete($work, $true)
}
