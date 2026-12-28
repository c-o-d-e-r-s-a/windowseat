# Shared by every Windowseat script: paths, config/state, logging, text, and all Lively access.

$WsInstallDir             = Join-Path $env:LOCALAPPDATA 'Programs\Windowseat'
$WsDataDir                = Join-Path $env:LOCALAPPDATA 'Windowseat'
$WsConfigPath             = Join-Path $WsDataDir 'config.json'
$WsStatePath              = Join-Path $WsDataDir 'state.json'
$WsLogPath                = Join-Path $WsDataDir 'windowseat.log'
$WsOldLogPath             = Join-Path $WsDataDir 'windowseat.old.log'
$WsDefaultWallpaperFolder = Join-Path $WsDataDir 'Wallpapers'
$WsExtensions             = '.mp4', '.webm', '.mkv', '.mov', '.avi', '.wmv', '.gif', '.jpg', '.jpeg', '.png', '.webp', '.bmp'
$WsSystemDir              = [Environment]::SystemDirectory
$WsPowerShell             = Join-Path $WsSystemDir 'WindowsPowerShell\v1.0\powershell.exe'

# Check ancestors from the drive down, before looking up anything through a directory link.
# Offline, RecallOnOpen and RecallOnDataAccess can cause Windows to fetch cloud files.
$WsSkipAttributes = [int][IO.FileAttributes]::ReparsePoint -bor [int][IO.FileAttributes]::Offline -bor 0x40000 -bor 0x400000
function Test-WsLocalPath([string]$Path, [switch]$AllowMissing) {
    if ($Path -notmatch '\A[A-Za-z]:\\[^\\]' -or $Path.Length -ge 260 -or
        $Path.Substring(3) -match '[:/*?"<>|\x00-\x1f]|[. ](\\|\z)|(?:^|\\)(?:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:[.\\]|\z)') { return $false }
    try {
        $drive = [IO.DriveInfo]::new($Path.Substring(0, 3))
        if ($drive.DriveType -eq 'NoRootDirectory') { return [bool]$AllowMissing }
        if ($drive.DriveType -notin 'Fixed','Removable','CDRom','Ram') { return $false }
        $current = $Path.Substring(0, 2)
        foreach ($part in $Path.TrimEnd('\').Substring(3).Split('\')) {
            if (-not $part) { return $false }
            $current += "\$part"
            try { $attributes = [IO.File]::GetAttributes($current) }
            catch [IO.FileNotFoundException], [IO.DirectoryNotFoundException] { return [bool]$AllowMissing }
            if ([int]$attributes -band $WsSkipAttributes) { return $false }
        }
        return $true
    } catch { return $false }
}

function Test-WsWallpaperFolder([string]$Path) {
    if (-not (Test-WsLocalPath $Path -AllowMissing)) { return $false }
    $folder = $Path.TrimEnd('\')
    if ($folder -in $env:USERPROFILE, $env:WINDIR -or $folder.StartsWith("$env:WINDIR\", [StringComparison]::OrdinalIgnoreCase)) { return $false }
    -not [IO.File]::Exists($folder)
}

function Write-Log([string]$Message) {
    try {
        if (-not (Test-WsLocalPath $WsLogPath -AllowMissing)) { return }
        [void][IO.Directory]::CreateDirectory($WsDataDir)
        if ($Message.Length -gt 4096) { $Message = $Message.Substring(0, 4096) }
        $Message = $Message -replace '[\p{Cc}\u2028\u2029\u202a-\u202e\u2066-\u2069]', ' '
        $stamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss', [cultureinfo]::InvariantCulture)
        for ($try = 0; $try -lt 2; $try++) {
            try {
                $log = Get-Item -LiteralPath $WsLogPath -ErrorAction SilentlyContinue
                if ($log -and $log.Length -gt 1MB) {
                    if (-not (Test-WsLocalPath $WsOldLogPath -AllowMissing)) { return }
                    Move-Item -LiteralPath $WsLogPath -Destination $WsOldLogPath -Force -ErrorAction Stop
                }
                Add-Content -LiteralPath $WsLogPath -Value "$stamp  $Message" -Encoding UTF8 -ErrorAction Stop
                return
            } catch [IO.IOException] {
                if ($try -eq 0) { Start-Sleep -Milliseconds 30 }
            }
        }
    } catch {}
}

function Get-WsJsonMutex([string]$FullPath) {
    $keyBytes = [Text.Encoding]::UTF8.GetBytes($FullPath.ToLowerInvariant())
    $keyHash = -join ([Security.Cryptography.SHA1]::Create().ComputeHash($keyBytes) | ForEach-Object { $_.ToString('x2') })
    New-Object System.Threading.Mutex($false, "Local\WindowseatJson_$keyHash")
}

# Returns the parsed object, or $null if the file is missing, unreadable, or not a JSON object.
function Read-Json([string]$Path) {
    $mutex = $null
    $owned = $false
    try {
        $Path = [IO.Path]::GetFullPath($Path)
        $mutex = Get-WsJsonMutex $Path
        try { $owned = $mutex.WaitOne(5000) } catch [System.Threading.AbandonedMutexException] { $owned = $true }
        if (-not $owned) { return $null }
        if (-not (Test-WsLocalPath $Path) -or [IO.FileInfo]::new($Path).Length -gt 4MB) { return $null }
        $stream = [IO.File]::Open($Path, 'Open', 'Read', 'ReadWrite, Delete')
        try {
            $reader = [IO.StreamReader]::new($stream, [Text.Encoding]::UTF8, $true)
            try { $text = $reader.ReadToEnd() } finally { $reader.Dispose() }
        } finally { $stream.Dispose() }
        if ($text -notmatch '\A\s*\{') { return $null }
        $o = $text | ConvertFrom-Json -ErrorAction Stop
    } catch { return $null } finally {
        if ($owned) { $mutex.ReleaseMutex() }
        if ($mutex) { $mutex.Dispose() }
    }
    if ($o -is [System.Management.Automation.PSCustomObject]) { $o }
}

# Writes to a unique temp file in the same folder, then replaces atomically under a per-path mutex.
function Save-Json($Object, [string]$Path) {
    $full = [IO.Path]::GetFullPath($Path)
    $tmp = "$full.$([guid]::NewGuid().ToString('N')).tmp"
    if (-not (Test-WsLocalPath $full -AllowMissing) -or -not (Test-WsLocalPath $tmp -AllowMissing)) { throw 'Invalid JSON location' }
    [void][IO.Directory]::CreateDirectory((Split-Path $full))
    $mutex = Get-WsJsonMutex $full
    $owned = $false
    try {
        try { $owned = $mutex.WaitOne(5000) } catch [System.Threading.AbandonedMutexException] { $owned = $true }
        if (-not $owned) { throw 'Timed out waiting to save JSON' }
        $json = $Object | ConvertTo-Json -Depth 5
        [IO.File]::WriteAllText($tmp, $json, (New-Object Text.UTF8Encoding $true))
        for ($try = 0; $try -lt 5; $try++) {
            try {
                if ([IO.File]::Exists($full)) { [IO.File]::Replace($tmp, $full, [NullString]::Value, $true) }
                else { [IO.File]::Move($tmp, $full) }
                return
            } catch [IO.IOException], [UnauthorizedAccessException] {
                if ($try -lt 4) { Start-Sleep -Milliseconds 25 } else { throw }
            }
        }
    } finally {
        if ([IO.File]::Exists($tmp)) { try { [IO.File]::Delete($tmp) } catch {} }
        if ($owned) { $mutex.ReleaseMutex() }
        $mutex.Dispose()
    }
}

function Test-WsDailyTime([string]$Value) {
    if ($Value -match '\A([0-9]{1,2}):([0-9]{2})\z') {
        $h = [int]$Matches[1]
        $m = [int]$Matches[2]
        return $h -ge 0 -and $h -le 23 -and $m -ge 0 -and $m -le 59
    }
    $false
}

function Get-Config([string]$Path = $WsConfigPath) {
    $config = [ordered]@{ version = 1; mode = 'unlock'; intervalHours = 6; dailyTime = '09:00'; order = 'shuffle'; screens = 'same'
                          wallpaperFolder = $WsDefaultWallpaperFolder; paused = $false; language = 'auto'; theme = 'dark'; useLivelyLibrary = $false }
    $file = Read-Json $Path
    if ($file) {
        foreach ($p in $file.PSObject.Properties) {
            $v = $p.Value
            $valid = switch ($p.Name) {
                'version'         { $v -is [int] -and $v -eq 1 }
                'mode'            { $v -is [string] -and $v -in 'unlock', 'daily', 'hours', 'signin', 'manual' }
                'intervalHours'   { $v -is [int] -and $v -ge 1 -and $v -le 24 }
                'dailyTime'       { $v -is [string] -and (Test-WsDailyTime $v) }
                'order'           { $v -is [string] -and $v -in 'shuffle', 'sequential' }
                'screens'         { $v -is [string] -and $v -in 'same', 'different' }
                'wallpaperFolder' { $v -is [string] -and (Test-WsWallpaperFolder $v) }
                'paused'          { $v -is [bool] }
                'language'        { $v -is [string] -and ($v -eq 'auto' -or $v -match '\A[a-z]{2}(-[a-z]{2,4})?\z') }
                'theme'           { $v -is [string] -and $v -in 'dark', 'light' }
                'useLivelyLibrary' { $v -is [bool] }
                default           { $true }
            }
            if ($valid) { $config[$p.Name] = $v }
        }
    }
    $config
}

function Save-Config($Config, [string]$Path = $WsConfigPath) { Save-Json $Config $Path }

function Get-State([string]$Path = $WsStatePath) {
    $state = [ordered]@{ played = @(); lastRotation = $null; imports = @{}; createdImports = @(); playedByMonitor = @{} }
    $file = Read-Json $Path
    if ($file) {
        foreach ($p in $file.PSObject.Properties) {
            switch ($p.Name) {
                'welcomeDone'    { $state.welcomeDone = $p.Value -is [bool] -and $p.Value }
                'starterPack'    { if ($p.Value -is [System.Management.Automation.PSCustomObject]) { $state.starterPack = $p.Value } }
                'starterHashes'  { if ($p.Value -is [System.Management.Automation.PSCustomObject]) { $state.starterHashes = $p.Value } }
                'played'         { if ($p.Value -is [array]) { $state.played = @($p.Value | Where-Object { $_ -is [string] }) } }
                'createdImports' { if ($p.Value -is [array]) { $state.createdImports = @($p.Value | Where-Object { $_ -is [string] }) } }
                'lastRotation' { if ($p.Value -is [string]) { $state.lastRotation = $p.Value } }
                'imports'      {
                    if ($p.Value -is [System.Management.Automation.PSCustomObject]) {
                        foreach ($i in $p.Value.PSObject.Properties) { if ($i.Value -is [string]) { $state.imports[$i.Name] = $i.Value } }
                    }
                }
                'playedByMonitor' {
                    if ($p.Value -is [System.Management.Automation.PSCustomObject]) {
                        foreach ($i in $p.Value.PSObject.Properties) {
                            if ($i.Name -match '\A[0-9]+\z' -and $i.Value -is [array]) { $state.playedByMonitor[$i.Name] = @($i.Value | Where-Object { $_ -is [string] }) }
                        }
                    }
                }
                default        { $state[$p.Name] = $p.Value }
            }
        }
    }
    $state
}

function Save-State($State, [string]$Path = $WsStatePath) { Save-Json $State $Path }

# pack.csv sits next to the scripts once installed; in the repo it lives under packs\starter.
function Get-WsStarterPackManifestPath {
    $nextToScripts = Join-Path $PSScriptRoot 'pack.csv'
    if (Test-Path -LiteralPath $nextToScripts) { return $nextToScripts }
    Join-Path $PSScriptRoot '..\packs\starter\pack.csv'
}

# True when every wallpaper from pack.csv and credits.txt are present under <WallpaperFolder>\Starter pack.
function Test-StarterPackComplete([string]$WallpaperFolder) {
    if (-not (Test-WsWallpaperFolder $WallpaperFolder)) { return $false }
    $manifest = Get-WsStarterPackManifestPath
    if (-not (Test-Path -LiteralPath $manifest)) { return $false }
    $packDir = Join-Path $WallpaperFolder 'Starter pack'
    if (-not (Test-WsLocalPath $packDir) -or -not [IO.Directory]::Exists($packDir)) { return $false }
    try { $rows = Import-Csv -LiteralPath $manifest } catch { return $false }
    foreach ($row in $rows) {
        if (-not $row.file -or $row.file.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0) { return $false }
        $path = Join-Path $packDir $row.file
        if (-not (Test-WsLocalPath $path) -or -not [IO.File]::Exists($path)) { return $false }
        if ((Get-Item -LiteralPath $path).Length -le 0) { return $false }
    }
    $credits = Join-Path $packDir 'credits.txt'
    (Test-WsLocalPath $credits) -and [IO.File]::Exists($credits) -and [IO.FileInfo]::new($credits).Length -gt 0
}

# Locale files to try, best first: "es-MX" -> es, "zh-CN" -> zh-Hans, "pt-PT" -> pt-BR, then en.
function Get-WsLocaleCodes([string]$Lang) {
    $base = $Lang.Split('-')[0]
    $codes = @($Lang)
    if ($Lang -match '^zh-(CN|SG|Hans)') { $codes += 'zh-Hans' }
    $codes += $base
    if ($base -eq 'pt') { $codes += 'pt-BR' }
    $codes + 'en'
}

# Locale files sit next to the scripts once installed, and one level up in the repo.
function Get-Text([string]$Key, [Parameter(ValueFromRemainingArguments = $true)][object[]]$Values) {
    if ($null -eq $script:WsTexts) {
        $script:WsTexts = @()
        $dir = "$PSScriptRoot\locales", "$PSScriptRoot\..\locales" | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
        if ($dir) {
            $lang = (Get-Config).language
            if ($lang -eq 'auto') { $lang = (Get-UICulture).Name }
            $script:WsTexts = @(Get-WsLocaleCodes $lang | ForEach-Object { Read-Json (Join-Path $dir "$_.json") } | Select-Object -First 1) +
                              @(Read-Json (Join-Path $dir 'en.json'))
        }
    }
    foreach ($table in $script:WsTexts) {
        $text = $table.$Key
        if ($text) { return $(if ($Values.Count) { $text -f $Values } else { $text }) }
    }
    $Key
}

# A message box rather than console text: install and uninstall run without a visible console. Returns $true for OK or Yes.
function Show-WsMessage([string]$Text, [switch]$YesNo) {
    [void][Reflection.Assembly]::Load('System.Windows.Forms, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089')
    $buttons, $icon = if ($YesNo) { 'YesNo', 'Question' } else { 'OK', 'Information' }
    'OK', 'Yes' -contains [System.Windows.Forms.MessageBox]::Show($Text, (Get-Text 'appName'), $buttons, $icon)
}

# ---------- MSIX package (Store builds only; a copy outside the package has no package.json, so these never fire) ----------

# Must match packaging\msix\AppxManifest.xml Identity/Name.
$WsPackageName = 'SaadAgaria.WindowSeatLiveWallpapersAuto-Rotated'
$WsPackageFamily = "${WsPackageName}_p3wdeqg05g3q4"

# Only a successful, empty lookup means removal. An error must never initiate cleanup.
function Get-WsPackage {
    $packages = @(Get-AppxPackage -Name $WsPackageName -ErrorAction Stop)
    if (-not $packages.Count) { return $null }
    if ($packages.Count -ne 1 -or $packages[0].PackageFamilyName -ne $WsPackageFamily -or
        -not $packages[0].InstallLocation) { throw 'Ambiguous or unexpected WindowSeat package' }
    $packages[0]
}

function Test-WsPackageRecord($Record) {
    $Record.packageFamilyName -is [string] -and $Record.packageFamilyName -eq $WsPackageFamily -and
        $Record.version -is [string] -and $Record.version -match '\A[0-9]{1,5}(\.[0-9]{1,5}){3}\z'
}

# True once the package Rotate.ps1's copy came from is no longer installed. $Package is Get-WsPackage's result, or a fake
# pscustomobject in tests ($null means gone), so this stays pure and testable without Get-AppxPackage.
function Test-WsPackageRemoved($Package) { -not $Package }

# True when $Package (same shape) reports a newer version than package.json recorded ("1.2.3.4"-style Appx versions).
function Test-WsPackageUpdated($Package, [string]$RecordedVersion) {
    if (-not $Package) { return $false }
    try { [version]"$($Package.Version)" -gt [version]$RecordedVersion } catch { $false }
}

# True when $ScriptRoot (an App.ps1/Install.ps1 $PSScriptRoot, i.e. "...\src") is the installed package's own copy, so the
# script is running from the Store package rather than the stable %LOCALAPPDATA%\Programs\Windowseat copy.
function Test-WsRunningFromPackage([string]$ScriptRoot, $Package) {
    if (-not $Package -or -not $ScriptRoot -or -not $Package.InstallLocation) { return $false }
    $packageSrc = (Join-Path $Package.InstallLocation 'src').TrimEnd('\')
    ([IO.Path]::GetFullPath($ScriptRoot)).TrimEnd('\') -eq $packageSrc
}

# ---------- Lively: every interaction with Lively lives below this line ----------

$WsLivelyView = Join-Path $env:LOCALAPPDATA 'Lively Wallpaper'
# User-facing "get Lively" link (banner, welcome, non-silent Install).
$WsLivelyDownloadPage = 'https://apps.microsoft.com/detail/9ntm2qc6qws7'

# Returns @{ Exe; DataDir; Store } or $null. Works before Lively's first run, when Settings.json doesn't exist yet.
# The Microsoft Store version keeps its data in its package's LocalCache, but sees (and expects in commands) %LOCALAPPDATA%\Lively Wallpaper.
# Verified on Microsoft Store Lively 20262.7.1.0 (2026-12-16): setwp, WallpaperLayout.json, wptmp import reuse, and app --startup true all work.
function Find-LivelyInstall {
    $exe = "$env:LOCALAPPDATA\Programs\Lively Wallpaper\Lively.exe",
           "$env:LOCALAPPDATA\Lively Wallpaper\Lively.exe",
           "$env:ProgramFiles\Lively Wallpaper\Lively.exe" |
           Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($exe) { return [pscustomobject]@{ Exe = $exe; DataDir = $WsLivelyView; Store = $false } }
    $pkg = Get-AppxPackage -Name '12030rocksdanister.LivelyWallpaper' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($pkg) {
        return [pscustomobject]@{ Exe = Join-Path $pkg.InstallLocation 'Build\Lively.exe'; Store = $true
                                  DataDir = "$env:LOCALAPPDATA\Packages\$($pkg.PackageFamilyName)\LocalCache\Local\Lively Wallpaper" }
    }
    Write-Log 'Lively not found (installer locations or Microsoft Store package)'
}

# Returns @{ Exe; DataDir; Store; WallpaperDir } or $null. WallpaperDir is the real path on disk.
function Find-Lively {
    $lively = Find-LivelyInstall
    if (-not $lively) { return $null }
    $settings = Read-Json (Join-Path $lively.DataDir 'Settings.json')
    if ($settings.WallpaperDir -isnot [string]) { Write-Log 'Lively Settings.json is missing or has no WallpaperDir'; return $null }
    $library = ConvertFrom-LivelyPath $lively $settings.WallpaperDir
    if (-not (Test-WsLocalPath $library -AllowMissing)) { Write-Log 'Lively library is not local'; return $null }
    $lively | Add-Member WallpaperDir $library -PassThru
}

function Switch-PathRoot([string]$Path, [string]$From, [string]$To) {
    if ($Path -eq $From -or $Path.StartsWith("$From\", [StringComparison]::OrdinalIgnoreCase)) { return $To + $Path.Substring($From.Length) }
    $Path
}
# Between Lively's own view of its data folder and the real path; a no-op for the installer version.
function ConvertFrom-LivelyPath($Lively, [string]$Path) { Switch-PathRoot $Path $WsLivelyView $Lively.DataDir }
function ConvertTo-LivelyPath($Lively, [string]$Path) { Switch-PathRoot $Path $Lively.DataDir $WsLivelyView }

# The Store exe must be started through its app entry to run inside its package.
function Start-Lively($Lively) {
    if (-not $Lively.Store) { Start-Process -FilePath $Lively.Exe; return }
    $pkg = Get-AppxPackage -Name '12030rocksdanister.LivelyWallpaper' -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $pkg) { return }
    $appId = @((Get-AppxPackageManifest $pkg).Package.Applications.Application)[0].Id
    if ($appId) { Start-Process "shell:AppsFolder\$($pkg.PackageFamilyName)!$appId" }
}

# setwp with a raw file copies it into wptmp every time, so find an earlier copy by file name and size.
# A different video with the same name and size would match; hashing would fix that but costs seconds per run.
function Test-WsImportFolder($Lively, [string]$Path) {
    if (-not $Lively.WallpaperDir -or -not $Path) { return $false }
    $root = [IO.Path]::Combine($Lively.WallpaperDir, 'SaveData\wptmp') + '\'
    if (-not $Path.StartsWith($root, [StringComparison]::OrdinalIgnoreCase) -or $Path.Substring($root.Length).Contains('\')) { return $false }
    (Test-WsLocalPath $Path) -and [IO.Directory]::Exists($Path) -and
        (Test-WsLocalPath "$Path\LivelyInfo.json") -and [IO.File]::Exists("$Path\LivelyInfo.json")
}

# Lively opens what LivelyInfo.json names, so that must be this media file, not just a file lying next to it.
function Test-WsImportOf($Lively, [string]$Path, [IO.FileInfo]$File) {
    $item = Get-LivelyLibraryItem $Lively $Path
    [bool]($item -and [IO.Path]::GetFileName($item.Media) -eq $File.Name -and $item.Length -eq $File.Length)
}

function Find-LivelyImport($Lively, [IO.FileInfo]$File, [string]$Cached) {
    $root = Join-Path $Lively.WallpaperDir 'SaveData\wptmp'
    if (-not (Test-WsLocalPath $root)) { return }
    if ($Cached -and (Test-WsImportFolder $Lively $Cached) -and (Test-WsImportOf $Lively $Cached $File)) { return $Cached }
    foreach ($dir in Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue) {
        if ($dir.FullName.Length -ge 260 -or ([int]$dir.Attributes -band $WsSkipAttributes)) { continue }
        $copy = Join-Path $dir.FullName $File.Name
        $info = Join-Path $dir.FullName 'LivelyInfo.json'
        if ($copy.Length -ge 260 -or $info.Length -ge 260) { continue }
        try {
            if (-not [IO.File]::Exists($copy) -or -not [IO.File]::Exists($info)) { continue }
            if (([int][IO.File]::GetAttributes($copy) -band $WsSkipAttributes) -or
                ([int][IO.File]::GetAttributes($info) -band $WsSkipAttributes)) { continue }
            if ([IO.FileInfo]::new($copy).Length -eq $File.Length -and (Test-WsImportOf $Lively $dir.FullName $File)) { return $dir.FullName }
        } catch {}
    }
}

# Lively's own library: one folder per item, each with a LivelyInfo.json. setwp on such a folder makes no copy (verified on
# Store Lively 20262.8.1.0, 2026-12-18). Lively's window shows two parts: Gallery = <WallpaperDir>\wallpapers (its samples
# and downloads) and My Wallpapers = <WallpaperDir>\SaveData\wptmp (what the user adds with "+"; it also holds WindowSeat's
# own imports). Both are used. Only plain media is used. Type numbers are
# Lively's WallpaperType enum (web 1 and video 7 confirmed in real files): video 7, gif 8, picture 11. Web is skipped
# (its sample items are heavy), app/unity/godot/bizhawk run programs, url/videostream need the network.
function Test-WsLibraryMediaType($Type) {
    if ($Type -is [string] -and $Type -in 'video', 'gif', 'picture') { return $true }
    try { [int]$Type -in 7, 8, 11 } catch { $false }
}

# The two folders that hold Lively's items, with the prefix of their keys.
function Get-LivelyLibraryRoots($Lively) {
    # Long form, to match the long names Get-ChildItem and GetFullPath return for paths under it.
    $dir = $Lively.WallpaperDir
    try { $dir = [IO.Path]::GetFullPath($dir) } catch { }
    @([pscustomobject]@{ Path = [IO.Path]::Combine($dir, 'wallpapers'); Prefix = 'lively:' },
      [pscustomobject]@{ Path = [IO.Path]::Combine($dir, 'SaveData\wptmp'); Prefix = 'lively:my/' })
}

# A folder directly under one of those roots that holds a media wallpaper with its file inside it, as
# @{ Key; Folder; Media; Length; Title; Thumbnail }, else $null. Key is "lively:<folder name>" (Gallery) or
# "lively:my/<folder name>" (My Wallpapers): a file path can't contain ":", so keys never collide with the relative paths
# of files in the wallpaper folder.
function Get-LivelyLibraryItem($Lively, [string]$Path) {
    if (-not $Lively.WallpaperDir -or -not $Path) { return }
    try { $Path = [IO.Path]::GetFullPath($Path).TrimEnd('\') } catch { return }
    $root = $null
    foreach ($candidate in Get-LivelyLibraryRoots $Lively) {
        if ($Path.StartsWith($candidate.Path + '\', [StringComparison]::OrdinalIgnoreCase)) { $root = $candidate; break }
    }
    if (-not $root) { return }
    $name = $Path.Substring($root.Path.Length + 1)
    if ($name.Contains('\') -or $name -match '\A\.*\z') { return }
    if (-not (Test-WsLocalPath $Path) -or -not [IO.Directory]::Exists($Path)) { return }
    $info = Read-Json (Join-Path $Path 'LivelyInfo.json')
    if (-not $info -or -not (Test-WsLibraryMediaType $info.Type)) { return }
    # A plain file name inside the folder; an absolute path would point outside Lively's library.
    if ($info.IsAbsolutePath -eq $true -or $info.FileName -isnot [string] -or $info.FileName -match '[\\/:]') { return }
    if ($WsExtensions -notcontains [IO.Path]::GetExtension($info.FileName)) { return }
    $media = Join-Path $Path $info.FileName
    if (-not (Test-WsLocalPath $media) -or -not [IO.File]::Exists($media)) { return }
    $length = [IO.FileInfo]::new($media).Length
    if ($length -le 0) { return }
    # Lively's own preview picture, used for the list. Optional: without it the app draws a frame itself.
    $thumbnail = $null
    if ($info.Thumbnail -is [string] -and $info.Thumbnail -notmatch '[\\/:]' -and
        [IO.Path]::GetExtension($info.Thumbnail) -in '.jpg', '.jpeg', '.png', '.bmp', '.webp') {
        $candidate = Join-Path $Path $info.Thumbnail
        if ((Test-WsLocalPath $candidate) -and [IO.File]::Exists($candidate) -and [IO.FileInfo]::new($candidate).Length -gt 0) { $thumbnail = $candidate }
    }
    $title = if ($info.Title -is [string] -and $info.Title.Trim()) { $info.Title.Trim() } else { [IO.Path]::GetFileNameWithoutExtension($info.FileName) }
    if ($title.Length -gt 120) { $title = $title.Substring(0, 120) }
    [pscustomobject]@{ Key = "$($root.Prefix)$name"; Folder = $Path; Media = $media; Length = $length; Title = $title; Thumbnail = $thumbnail }
}

function Test-WsLibraryFolder($Lively, [string]$Path) { [bool](Get-LivelyLibraryItem $Lively $Path) }

# SHA-256 of a file as lower-case hex, or $null if it can't be read. Cached for the life of the process by path, size and date.
function Get-WsFileSha256([string]$Path) {
    try {
        if (-not (Test-WsLocalPath $Path)) { return $null }
        if ($null -eq $script:WsHashCache) { $script:WsHashCache = @{} }
        $info = [IO.FileInfo]::new($Path)
        $cacheKey = "$Path|$($info.Length)|$($info.LastWriteTimeUtc.Ticks)"
        if ($script:WsHashCache.ContainsKey($cacheKey)) { return $script:WsHashCache[$cacheKey] }
        $stream = [IO.File]::Open($Path, 'Open', 'Read', 'ReadWrite, Delete')
        try {
            $sha = [Security.Cryptography.SHA256]::Create()
            try { $hash = -join ($sha.ComputeHash($stream) | ForEach-Object { $_.ToString('x2') }) } finally { $sha.Dispose() }
        } finally { $stream.Dispose() }
        $script:WsHashCache[$cacheKey] = $hash
        $hash
    } catch { $null }
}

# Drops library items whose file is identical (same SHA-256) to a file in $FolderFiles (full paths) or to an earlier item,
# so the same video is never listed or rotated twice. The wallpaper folder's own copy wins. Sizes are compared first, so
# only files that could match are read. A file that can't be hashed is kept.
# Hashes are cached in memory only, so a scheduled run re-reads identical pairs (about a second per 100 MB).
function Select-WsUniqueLibraryItems($Items, [string[]]$FolderFiles) {
    $items = @($Items | Where-Object { $_ })
    if (-not $items) { return }
    $wanted = [Collections.Generic.HashSet[long]]::new()
    foreach ($item in $items) { [void]$wanted.Add([long]$item.Length) }
    $bySize = @{}
    foreach ($file in @($FolderFiles)) {
        try { $length = [long][IO.FileInfo]::new($file).Length } catch { continue }
        if (-not $wanted.Contains($length)) { continue }
        if (-not $bySize.ContainsKey($length)) { $bySize[$length] = [Collections.Generic.List[string]]::new() }
        $bySize[$length].Add($file)
    }
    foreach ($item in $items) {
        $length = [long]$item.Length
        if ($bySize.ContainsKey($length)) {
            $hash = Get-WsFileSha256 $item.Media
            if ($hash -and @($bySize[$length] | Where-Object { (Get-WsFileSha256 $_) -eq $hash }).Count) { continue }
        } else {
            $bySize[$length] = [Collections.Generic.List[string]]::new()
        }
        $bySize[$length].Add($item.Media)
        $item
    }
}

# Every usable, non-duplicate media item in Lively's library (Gallery, then My Wallpapers), sorted by folder name. Pass the
# wallpaper folder's files (full paths) as $FolderFiles to drop library items that are copies of them. $SkipFolders are
# the import folders WindowSeat itself made (state.createdImports): they are copies of files in the wallpaper folder, so
# once the user deletes that file the wallpaper must stop rotating. Callers wrap the result in @().
# Reads one LivelyInfo.json per item (about 6 ms each); a library of thousands would slow a rotation by seconds.
function Get-LivelyLibraryItems($Lively, [string[]]$FolderFiles = @(), [string[]]$SkipFolders = @()) {
    $skip = @($SkipFolders | Where-Object { $_ } | ForEach-Object { $p = $_; try { [IO.Path]::GetFullPath($p).TrimEnd('\') } catch { $p.TrimEnd('\') } })
    $found = foreach ($root in Get-LivelyLibraryRoots $Lively) {
        if (-not (Test-WsLocalPath $root.Path) -or -not [IO.Directory]::Exists($root.Path)) { continue }
        foreach ($dir in Get-ChildItem -LiteralPath $root.Path -Directory -ErrorAction SilentlyContinue | Sort-Object Name) {
            if ($skip -contains $dir.FullName) { continue }
            Get-LivelyLibraryItem $Lively $dir.FullName
        }
    }
    Select-WsUniqueLibraryItems $found $FolderFiles
}

# The real folder for a "lively:<name>" or "lively:my/<name>" key if it is still a usable library item, else $null.
function Get-LivelyLibraryFolder($Lively, [string]$Key) {
    if ($Key -notmatch '\Alively:(my/)?([^\\/:]+)\z') { return $null }
    $prefix = if ($Matches[1]) { 'lively:my/' } else { 'lively:' }
    $root = Get-LivelyLibraryRoots $Lively | Where-Object { $_.Prefix -eq $prefix }
    $item = Get-LivelyLibraryItem $Lively (Join-Path $root.Path $Matches[2])
    if ($item) { $item.Folder }
}

# The "lively:<name>" key for the media file of a library item (the app passes that file's path), else $null.
function Get-LivelyLibraryKeyForFile($Lively, [string]$File) {
    try {
        if (-not (Test-WsLocalPath $File)) { return $null }
        $full = [IO.Path]::GetFullPath($File)
        $item = Get-LivelyLibraryItem $Lively ([IO.Path]::GetDirectoryName($full))
    } catch { return $null }
    if ($item -and [string]::Equals($item.Media, $full, [StringComparison]::OrdinalIgnoreCase)) { $item.Key }
}

# Lively monitor numbers for Windows displays, primary first. Lively's number is the one in the display's device name
# (\\.\DISPLAY2 is monitor 2), checked on a two-screen laptop. Pure, so it can be tested; $Screens are Screen objects.
function Get-WsMonitorNumbers($Screens) {
    $numbers = foreach ($s in @($Screens | Sort-Object @{ Expression = { -not $_.Primary } }, DeviceName)) {
        if ($s.DeviceName -match 'DISPLAY(\d+)$') { [int]$Matches[1] }
    }
    @($numbers)
}

# The monitors WindowSeat sets, as Lively numbers, primary first. @(0) means "the primary screen, no --monitor": one screen,
# or Lively set to span or duplicate (then it has no per-screen wallpapers to number).
# Span/duplicate is read from Settings.json but not tested; a gap in the DISPLAY numbers is also untested.
function Get-LivelyMonitors($Lively) {
    $settings = Read-Json (Join-Path $Lively.DataDir 'Settings.json')
    if ($settings -and $settings.WallpaperArrangement -gt 0) { return @(0) }
    [void][Reflection.Assembly]::Load('System.Windows.Forms, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089')
    $numbers = Get-WsMonitorNumbers ([System.Windows.Forms.Screen]::AllScreens)
    if ($numbers.Count -lt 2) { return @(0) }
    $numbers
}

# The real folder of the wallpaper on one monitor (0 = the primary screen), or $null. -All returns every folder on screen.
function Get-LivelyWallpaper($Lively, [int]$Monitor = 0, [switch]$All) {
    try {
        $path = Join-Path $Lively.DataDir 'WallpaperLayout.json'
        if (-not (Test-WsLocalPath $path) -or [IO.FileInfo]::new($path).Length -gt 4MB) { throw 'Lively layout unavailable' }
        $stream = [IO.File]::Open($path, 'Open', 'Read', 'ReadWrite, Delete')
        try {
            $reader = [IO.StreamReader]::new($stream, [Text.Encoding]::UTF8, $true)
            try { $json = $reader.ReadToEnd() } finally { $reader.Dispose() }
        } finally { $stream.Dispose() }
        if ($json -notmatch '\A\s*\[') { throw 'Lively layout is not an array' }
        $layout = $json | ConvertFrom-Json -ErrorAction Stop
    } catch { if ($All) { throw }; return $null }
    $entries = @($layout | Where-Object { $_.LivelyInfoPath })
    if ($All) { return @($entries | ForEach-Object { ConvertFrom-LivelyPath $Lively $_.LivelyInfoPath.TrimEnd('\') }) }
    $entry = if ($Monitor -gt 0) { $entries | Where-Object { $_.LivelyScreen.Index -eq $Monitor } | Select-Object -First 1 }
             else { @($entries | Where-Object { $_.LivelyScreen.IsPrimary }) + $entries | Select-Object -First 1 }
    if ($entry) { ConvertFrom-LivelyPath $Lively $entry.LivelyInfoPath.TrimEnd('\') }
}

# Lively must be running before setwp (calling setwp with no Lively running launches it as the tray app and hangs),
# and restores its last wallpaper while starting. Call once per rotation, before the first setwp.
function Wait-LivelyStartup($Lively) {
    $proc = Get-Process Lively -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $proc) {
        if (-not $Lively) { return $false }
        Write-Log 'Lively is not running; starting it'
        Start-Lively $Lively
        for ($i = 0; $i -lt 30 -and -not $proc; $i++) {
            Start-Sleep -Milliseconds 500
            $proc = Get-Process Lively -ErrorAction SilentlyContinue | Select-Object -First 1
        }
        if (-not $proc) {
            Write-Log 'Lively did not start within 15 s'
            return $false
        }
        Write-Log 'Lively started; waiting 20 s for startup restore'
        Start-Sleep -Seconds 20
        return $true
    }
    $started = $null
    try { $started = $proc.StartTime } catch {}
    if ($started -and $started -gt (Get-Date).AddSeconds(-60)) {
        Write-Log 'Lively started less than 60 s ago; waiting 20 s'
        Start-Sleep -Seconds 20
    }
    $true
}

# Returns $true if setwp exited in time. Lively.exe always exits 0, so callers confirm with Get-LivelyWallpaper.
# -Monitor is a Lively monitor number; 0 passes no --monitor, which targets the primary screen.
function Invoke-LivelySetwp($Lively, [string]$Target, [int]$Monitor = 0) {
    if (-not (Test-WsLocalPath $Target)) { Write-Log 'Lively setwp target path rejected'; return $false }
    $isImport = [IO.Directory]::Exists($Target)
    if ($isImport) {
        # Covers wptmp imports too. Test-WsImportFolder is not enough here: it doesn't read what LivelyInfo.json opens.
        if (-not (Test-WsLibraryFolder $Lively $Target)) { Write-Log 'Lively setwp import folder invalid'; return $false }
    } elseif ([IO.Path]::GetExtension($Target) -notin $WsExtensions -or -not [IO.File]::Exists($Target)) {
        Write-Log 'Lively setwp file missing or unsupported'
        return $false
    }
    $arguments = @('setwp', '--file', "`"$(ConvertTo-LivelyPath $Lively $Target)`"")
    if ($Monitor -gt 0) { $arguments += '--monitor', "$Monitor" }
    $timeoutMs = if ($isImport) { 15000 } else { 60000 }
    $setwp = Start-Process -FilePath $Lively.Exe -ArgumentList $arguments -PassThru -WindowStyle Hidden
    if (-not $setwp) { Write-Log 'Could not start Lively setwp'; return $false }
    try {
        if ($setwp.WaitForExit($timeoutMs)) { return $true }
        Write-Log "Lively setwp did not exit within $($timeoutMs / 1000) s; killing it"
        Stop-Process -Id $setwp.Id -Force -ErrorAction SilentlyContinue
        $false
    } finally { if ($setwp -is [IDisposable]) { $setwp.Dispose() } }
}
