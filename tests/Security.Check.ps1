$ErrorActionPreference = 'Stop'
$previous = $env:LOCALAPPDATA
$work = Join-Path $env:TEMP "ws-local José 張 $([guid]::NewGuid())"
[void][IO.Directory]::CreateDirectory($work)
try {
    $env:LOCALAPPDATA = $work
    # Store first launch can precede creation of the data folder. No Windows policy change.
    $initial = [Management.Automation.Runspaces.InitialSessionState]::CreateDefault()
    $initial.LanguageMode = 'ConstrainedLanguage'
    $session = [PowerShell]::Create($initial)
    try {
        $appCopy = Join-Path $work 'App.ps1'
        Copy-Item -LiteralPath "$PSScriptRoot\..\src\App.ps1" -Destination $appCopy
        [void]$session.AddCommand($appCopy)
        [void]$session.Invoke()
        $diagnostic = Join-Path $work 'Windowseat\windowseat.log'
        Assert ([IO.File]::Exists($diagnostic) -and [IO.File]::ReadAllText($diagnostic).Contains('Constrained Language Mode')) 'first launch logs why WPF is unavailable'
        [IO.File]::Delete($diagnostic)
    } finally { $session.Dispose() }

    . "$PSScriptRoot\..\src\App.ps1"
    $root = $WsDefaultWallpaperFolder
    [void][IO.Directory]::CreateDirectory($root)
    $name = 'it''s “a” $wall;paper & ünï #100% [1]! `^ (昼) {🌅}.mp4'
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
    $install = Get-Content -LiteralPath "$PSScriptRoot\..\src\Install.ps1" -Raw -Encoding UTF8
    Assert ($install.Contains('if ($StarterPack -and -not $Silent)') -and $install -notmatch 'Install-WsLively|rocksdanister\.LivelyWallpaper') 'install never downloads Lively'
    $setup = Get-Content -LiteralPath "$PSScriptRoot\..\installer\windowseat.iss" -Raw -Encoding UTF8
    Assert ($setup -match '\\Install\.ps1.*" -Silent\b') 'setup uses silent install'
    Assert ($setup -match '(?m)^Filename: .*App\.ps1.*\bskipifsilent\b' -and $setup -notmatch '-StarterPack') 'silent setup skips the app and optional downloads'

    $workflow = Get-Content -LiteralPath "$PSScriptRoot\..\.github\workflows\release.yml" -Raw -Encoding UTF8
    Assert ($workflow.Contains("tags: ['v*']") -and $workflow -notmatch 'pull_request') 'release is tag-only'
    Assert ($workflow.Contains('persist-credentials: false')) 'checkout does not retain credentials'
    Assert ($workflow -match '\$env:TAG -cnotmatch ''([^'']+)''') 'release tag format is checked'
    $format = $Matches[1]
    Assert ('v1.2.3' -cmatch $format -and 'v0.0.1-test' -cmatch $format -and 'v1' -cnotmatch $format) 'release tag format'
    foreach ($action in [regex]::Matches($workflow, 'uses:\s*(\S+)')) {
        Assert ($action.Groups[1].Value -match '@[0-9a-f]{40}\z') 'workflow actions pinned to full revisions'
    }
    $jobs = $workflow -split '(?m)^  publish:\s*$', 2
    Assert ($jobs.Count -eq 2 -and $jobs[0] -match 'contents: read' -and $jobs[0] -notmatch ':\s*write\b') 'build is read-only'
    Assert ($jobs[1] -match 'needs: build' -and $jobs[1] -match 'contents: write' -and $jobs[1] -notmatch 'actions/checkout') 'publish only after build, without checking out code'
    Assert ($jobs[0].Contains('Build-Msix.ps1') -and $jobs[0] -match '(?m)^\s*path: dist/Windowseat-Setup\.exe\s*$') 'CI checks Store packaging but transfers only the installer'
    Assert ($jobs[1].Contains('dist\Windowseat-Setup.exe dist\SHA256SUMS.txt') -and $workflow -notmatch '\.msix\b') 'release contains only the installer and checksum'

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
    [IO.File]::WriteAllText("$import\LivelyInfo.json", '{"Type":7,"FileName":"clip.mp4"}')
    [IO.File]::WriteAllText("$import\clip.mp4", 'one')
    [IO.File]::WriteAllText("$work\Library\WallpaperLayout.json", '[]')
    $record = @{ createdImports = @($import); imports = @{ 'clip.mp4|3' = $import } }
    Assert ((Find-LivelyImport $lively ([IO.FileInfo]::new("$import\clip.mp4")) $import) -eq $import) 'verified import reuse'
    Assert (-not (Test-WsImportFolder $lively $root)) 'only the current library is eligible'
    # A matching video next to a LivelyInfo.json that opens something else must never reach Lively.
    & {
        $script:setwpCalls = 0
        function Start-Process($FilePath, $ArgumentList, [switch]$PassThru, $WindowStyle) {
            $script:setwpCalls++
            [pscustomobject]@{} | Add-Member ScriptMethod WaitForExit { $true } -PassThru
        }
        $clip = [IO.FileInfo]::new("$import\clip.mp4")
        $stub = @{ Exe = 'stub'; WallpaperDir = $lively.WallpaperDir; DataDir = $lively.DataDir }
        Assert (Invoke-LivelySetwp $stub $import) 'a real video import is passed to Lively'
        [IO.File]::WriteAllText("$import\evil.exe", 'x')
        foreach ($json in '{"Type":0,"FileName":"evil.exe"}', '{"Type":7,"FileName":"evil.exe"}', '{"Type":0,"FileName":"clip.mp4"}',
                          '{"Type":7,"FileName":"C:\\evil\\clip.mp4","IsAbsolutePath":true}', '{"Type":7,"FileName":"..\\clip.mp4"}', '{}', 'not json') {
            [IO.File]::WriteAllText("$import\LivelyInfo.json", $json)
            Assert (-not (Find-LivelyImport $lively $clip $import)) "decoy cached import is not reused: $json"
            Assert (-not (Find-LivelyImport $lively $clip)) "decoy import is not found by scan: $json"
            Assert (-not (Invoke-LivelySetwp $stub $import)) "decoy import is not passed to Lively: $json"
        }
        Assert ($script:setwpCalls -eq 1) 'Lively started only for the real import'
        [IO.File]::WriteAllText("$import\other.mp4", 'two')
        [IO.File]::WriteAllText("$import\LivelyInfo.json", '{"Type":7,"FileName":"other.mp4"}')
        Assert (-not (Find-LivelyImport $lively $clip $import)) 'an import of another video is not reused'
        [IO.File]::Delete("$import\evil.exe")
        [IO.File]::Delete("$import\other.mp4")
        [IO.File]::WriteAllText("$import\LivelyInfo.json", '{"Type":7,"FileName":"clip.mp4"}')
    }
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

    # --- More adversarial cases (scratch only) ---

    # Web / markdown handlers: only http(s) reach the browser helper.
    foreach ($bad in 'javascript:alert(1)', 'file:///C:/Windows/notepad.exe', 'ms-msdt:', 'search-ms:', 'ms-settings:display',
                     'mailto:a@b.c', '\\server\share', 'C:\Windows\System32\cmd.exe', 'ftp://example.com/x') {
        Assert (-not (Test-WsWebUrl $bad)) "browser helper rejects $bad"
    }
    Assert (Test-WsWebUrl 'https://example.com/ok') 'https pages may open'
    Assert (Test-WsWebUrl 'http://example.com/ok') 'http pages may open'
    Assert (-not (Get-WsMarkdownLink '[x](javascript:alert(1))')) 'markdown javascript link is ignored'
    Assert (-not (Get-WsMarkdownLink '[x](file:///C:/Windows/notepad.exe)')) 'markdown file link is ignored'

    # Config extremes: XML-ish dailyTime, locale path, Windows folder, empty/UTF-16/huge/BOM-less.
    Save-Json @{ dailyTime = '09:00</Time><Exec>evil</Exec>'; mode = 'daily' } $WsConfigPath
    $cfg = Get-Config
    Assert ($cfg.dailyTime -eq '09:00' -and $cfg.mode -eq 'daily') 'dailyTime XML text is not accepted'
    Save-Json @{ language = '..\..\Windows\win'; wallpaperFolder = $env:WINDIR } $WsConfigPath
    $cfg = Get-Config
    Assert ($cfg.language -eq 'auto' -and $cfg.wallpaperFolder -eq $WsDefaultWallpaperFolder) 'locale and Windows paths stay defaults'
    [IO.File]::WriteAllText($WsConfigPath, '')
    Assert ((Get-Config).mode -eq 'unlock') 'empty config uses defaults'
    [IO.File]::WriteAllBytes($WsConfigPath, [Text.Encoding]::Unicode.GetBytes('{"mode":"daily"}'))
    Assert ((Get-Config).mode -eq 'unlock') 'UTF-16 config is ignored'
    [IO.File]::WriteAllText((Join-Path $work 'huge.json'), ('{"x":"' + ('a' * 5MB) + '"}'))
    Assert ($null -eq (Read-Json (Join-Path $work 'huge.json'))) 'oversized JSON is ignored'
    $bomless = [Text.Encoding]::UTF8.GetBytes('{"mode":"manual","version":1}')
    [IO.File]::WriteAllBytes($WsConfigPath, $bomless)
    Assert ((Get-Config).mode -eq 'manual') 'BOM-less UTF-8 config still loads'

    # Forged import outside wptmp must not be deleted.
    $decoyImport = Join-Path $work 'outside-import'
    [void][IO.Directory]::CreateDirectory($decoyImport)
    [IO.File]::WriteAllText("$decoyImport\clip.mp4", 'abc')
    [IO.File]::WriteAllText("$decoyImport\LivelyInfo.json", '{}')
    $lib = Join-Path $work 'Library'
    [void][IO.Directory]::CreateDirectory("$lib\SaveData\wptmp")
    [IO.File]::WriteAllText("$lib\WallpaperLayout.json", '[]')
    $lively = @{ WallpaperDir = $lib; DataDir = $lib }
    Assert (-not (Test-WsImportFolder $lively $decoyImport)) 'imports outside wptmp are ineligible'
    Assert (-not (Test-WsImportFolder $lively "$lib\SaveData\wptmp\..\..\outside-import")) 'dot-dot import paths are ineligible'
    Remove-WsImports $lively @{ createdImports = @($decoyImport); imports = @{ 'clip.mp4|3' = $decoyImport } }
    Assert ([IO.File]::Exists("$decoyImport\clip.mp4")) 'forged createdImports outside wptmp survive'

    # Junction inside wallpapers folder: scan must not follow it; decoy must survive.
    $decoy = Join-Path $work 'decoy-wall'
    [void][IO.Directory]::CreateDirectory($decoy)
    [IO.File]::WriteAllBytes((Join-Path $decoy 'secret.mp4'), [byte[]](9,9,9))
    $null = cmd /c "mklink /J `"$root\linked`" `"$decoy`""
    Assert ((cmd /c "if exist `"$root\linked`" echo OK") -match 'OK') 'junction created for scan test'
    $listed = Get-WallpaperFiles $root
    Assert ($listed.Count -eq 1 -and $listed[0] -ceq $name) 'directory junction is not scanned'
    Assert ([IO.File]::Exists((Join-Path $decoy 'secret.mp4'))) 'decoy beyond junction survives scan'

    # Junction as locales during program cleanup: decoy contents must survive.
    $decoyLocales = Join-Path $work 'decoy-locales'
    [void][IO.Directory]::CreateDirectory($decoyLocales)
    [IO.File]::WriteAllText("$decoyLocales\keep.txt", 'safe')
    [IO.File]::WriteAllText("$decoyLocales\en.json", '{"appName":"WindowSeat"}')
    if (Test-Path -LiteralPath "$WsInstallDir\locales") { [IO.Directory]::Delete("$WsInstallDir\locales", $true) }
    $null = cmd /c "mklink /J `"$WsInstallDir\locales`" `"$decoyLocales`""
    [IO.File]::WriteAllText("$WsInstallDir\App.ps1", '# installed')
    Remove-WsProgramFiles
    Assert ([IO.File]::Exists("$decoyLocales\keep.txt") -and [IO.File]::Exists("$decoyLocales\en.json")) 'uninstall does not follow locales junction'
    Assert (-not [IO.File]::Exists("$WsInstallDir\App.ps1")) 'shipped files next to a junction are still removed'

    # Non-media extensions never appear in the wallpaper list.
    foreach ($ext in '.exe', '.html', '.lnk', '.url', '.ps1', '.bat', '.scr') {
        [IO.File]::WriteAllBytes((Join-Path $root "bait$ext"), [byte[]](1))
    }
    Assert ((Get-WallpaperFiles $root).Count -eq 1) 'non-media bait files are ignored'

    # Negative controls (scratch copies of the guards only — never edit production).
    . "$PSScriptRoot\..\src\Get-StarterPack.ps1"
    function Test-WsPackEntry-Broken([string]$Name) {
        if (-not $Name -or $Name.Length -gt 128 -or $Name -ne $Name.Trim() -or
            $Name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0) { return $false }
        $Name -eq 'credits.txt' -or $WsExtensions -contains [IO.Path]::GetExtension($Name)
    }
    Assert ((Test-WsPackEntry-Broken '..evil.mp4') -and -not (Test-WsPackEntry '..evil.mp4')) 'negative control: .. entry name'
    function Test-WsPackUrl-Broken([string]$Url) {
        $u = $null
        [Uri]::TryCreate($Url, [UriKind]::Absolute, [ref]$u) -and $u.Scheme -eq 'https'
    }
    Assert ((Test-WsPackUrl-Broken 'https://evil.example/x.zip') -and -not (Test-WsPackUrl 'https://evil.example/x.zip')) 'negative control: host allow-list'
    function Test-WsWebUrl-Broken([string]$Url) { [bool]$Url }
    Assert ((Test-WsWebUrl-Broken 'javascript:alert(1)') -and -not (Test-WsWebUrl 'javascript:alert(1)')) 'negative control: web URL scheme'

    # Source greps: no runtime expression eval / encoded command in src (ignore comment lines).
    foreach ($src in Get-ChildItem -LiteralPath "$PSScriptRoot\..\src" -Filter '*.ps1') {
        foreach ($line in Get-Content -LiteralPath $src.FullName -Encoding UTF8) {
            $code = ($line -replace '#.*', '')
            Assert ($code -notmatch '(?i)\bInvoke-Expression\b|(?i)(?<![A-Za-z])iex(?![A-Za-z])|\-EncodedCommand\b|\[scriptblock\]::Create') "$($src.Name) has no expression eval"
        }
    }
} finally {
    $env:LOCALAPPDATA = $previous
    if ([IO.Directory]::Exists($work)) {
        Get-ChildItem -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint } |
            ForEach-Object { $_.Delete() }
        [IO.Directory]::Delete($work, $true)
    }
}
