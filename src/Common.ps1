# Shared by every Windowseat script: paths, config/state, logging, text, and all Lively access.

$WsInstallDir             = Join-Path $env:LOCALAPPDATA 'Programs\Windowseat'
$WsDataDir                = Join-Path $env:LOCALAPPDATA 'Windowseat'
$WsConfigPath             = Join-Path $WsDataDir 'config.json'
$WsStatePath              = Join-Path $WsDataDir 'state.json'
$WsLogPath                = Join-Path $WsDataDir 'windowseat.log'
$WsOldLogPath             = Join-Path $WsDataDir 'windowseat.old.log'
$WsDefaultWallpaperFolder = Join-Path $WsDataDir 'Wallpapers'
$WsExtensions             = '.mp4', '.webm', '.mkv', '.mov', '.avi', '.wmv', '.gif', '.jpg', '.jpeg', '.png', '.webp', '.bmp'

function Write-Log([string]$Message) {
    try {
        [void][IO.Directory]::CreateDirectory($WsDataDir)
        $log = Get-Item -LiteralPath $WsLogPath -ErrorAction SilentlyContinue
        if ($log -and $log.Length -gt 1MB) { Move-Item -LiteralPath $WsLogPath -Destination $WsOldLogPath -Force }
        Add-Content -LiteralPath $WsLogPath -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $Message" -Encoding UTF8
    } catch {}
}

# Returns the parsed object, or $null if the file is missing, unreadable, or not a JSON object.
function Read-Json([string]$Path) {
    try { $o = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop } catch { return $null }
    if ($o -is [System.Management.Automation.PSCustomObject]) { $o }
}

# Writes to a temp file first so a crash mid-write never leaves a half-written file.
function Save-Json($Object, [string]$Path) {
    [void][IO.Directory]::CreateDirectory((Split-Path $Path))
    $Object | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$Path.tmp" -Encoding UTF8
    Move-Item -LiteralPath "$Path.tmp" -Destination $Path -Force
}

function Get-Config([string]$Path = $WsConfigPath) {
    $config = [ordered]@{ version = 1; mode = 'unlock'; intervalHours = 6; order = 'shuffle'; screens = 'same'
                          wallpaperFolder = $WsDefaultWallpaperFolder; paused = $false; language = 'auto' }
    $file = Read-Json $Path
    if ($file) {
        foreach ($p in $file.PSObject.Properties) {
            $v = $p.Value
            $valid = switch ($p.Name) {
                'mode'            { 'unlock', 'daily', 'hours', 'signin', 'manual' -contains $v }
                'intervalHours'   { $v -is [int] -and $v -ge 1 -and $v -le 24 }
                'order'           { 'shuffle', 'sequential' -contains $v }
                'screens'         { 'same', 'different' -contains $v }
                'wallpaperFolder' { $v -is [string] -and $v -and [IO.Path]::IsPathRooted($v) }
                'paused'          { $v -is [bool] }
                'language'        { $v -is [string] -and $v }
                default           { $true }
            }
            if ($valid) { $config[$p.Name] = $v }
        }
    }
    $config
}

function Save-Config($Config, [string]$Path = $WsConfigPath) { Save-Json $Config $Path }

function Get-State([string]$Path = $WsStatePath) {
    $state = [ordered]@{ played = @(); lastRotation = $null; imports = @{} }
    $file = Read-Json $Path
    if ($file) {
        foreach ($p in $file.PSObject.Properties) {
            switch ($p.Name) {
                'played'       { $state.played = @($p.Value | Where-Object { $_ -is [string] }) }
                'lastRotation' { if ($p.Value -is [string]) { $state.lastRotation = $p.Value } }
                'imports'      {
                    if ($p.Value -is [System.Management.Automation.PSCustomObject]) {
                        foreach ($i in $p.Value.PSObject.Properties) { if ($i.Value -is [string]) { $state.imports[$i.Name] = $i.Value } }
                    }
                }
                default        { $state[$p.Name] = $p.Value }
            }
        }
    }
    $state
}

function Save-State($State, [string]$Path = $WsStatePath) { Save-Json $State $Path }

# Locale files sit next to the scripts once installed, and one level up in the repo.
function Get-Text([string]$Key, [Parameter(ValueFromRemainingArguments = $true)][object[]]$Values) {
    if ($null -eq $script:WsTexts) {
        $script:WsTexts = @()
        $dir = "$PSScriptRoot\locales", "$PSScriptRoot\..\locales" | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
        if ($dir) {
            $lang = (Get-Config).language
            if ($lang -eq 'auto') { $lang = (Get-UICulture).Name }
            $script:WsTexts = @($lang, $lang.Split('-')[0], 'en' | ForEach-Object { Read-Json (Join-Path $dir "$_.json") } | Select-Object -First 1) +
                              @(Read-Json (Join-Path $dir 'en.json'))
        }
    }
    foreach ($table in $script:WsTexts) {
        $text = $table.$Key
        if ($text) { return $(if ($Values) { $text -f $Values } else { $text }) }
    }
    $Key
}

# ---------- Lively: every interaction with Lively lives below this line ----------

# Returns @{ Exe; WallpaperDir } or $null.
# ponytail: installer locations only; the Microsoft Store version's paths are verified in Task 3.
function Find-Lively {
    $exe = "$env:LOCALAPPDATA\Programs\Lively Wallpaper\Lively.exe",
           "$env:LOCALAPPDATA\Lively Wallpaper\Lively.exe",
           "$env:ProgramFiles\Lively Wallpaper\Lively.exe" |
           Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if (-not $exe) { Write-Log 'Lively.exe not found in any known location'; return $null }
    $settings = Read-Json "$env:LOCALAPPDATA\Lively Wallpaper\Settings.json"
    if (-not $settings -or -not $settings.WallpaperDir) { Write-Log 'Lively Settings.json is missing or has no WallpaperDir'; return $null }
    [pscustomobject]@{ Exe = $exe; WallpaperDir = $settings.WallpaperDir }
}

# setwp with a raw file copies it into wptmp every time, so find an earlier copy by file name and size.
# ponytail: a different video with the same name and size would match; hashing would fix that but costs seconds per run.
function Find-LivelyImport($Lively, [IO.FileInfo]$File) {
    Get-ChildItem -LiteralPath (Join-Path $Lively.WallpaperDir 'SaveData\wptmp') -Directory -ErrorAction SilentlyContinue | Where-Object {
        $copy = Get-Item -LiteralPath (Join-Path $_.FullName $File.Name) -ErrorAction SilentlyContinue
        $copy -and $copy.Length -eq $File.Length
    } | Select-Object -First 1 -ExpandProperty FullName
}

# The folder of the wallpaper on the primary screen, or $null.
function Get-LivelyWallpaper {
    try { $layout = Get-Content -LiteralPath "$env:LOCALAPPDATA\Lively Wallpaper\WallpaperLayout.json" -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json } catch { return $null }
    $entries = @($layout | Where-Object { $_.LivelyInfoPath })
    $primary = @($entries | Where-Object { $_.LivelyScreen.IsPrimary }) + $entries | Select-Object -First 1
    if ($primary) { $primary.LivelyInfoPath.TrimEnd('\') }
}

# Returns $true if setwp exited in time. Lively.exe always exits 0, so callers confirm with Get-LivelyWallpaper.
# ponytail: no --monitor, so this sets the primary screen only; multi-monitor numbering is unverified.
function Invoke-LivelySetwp($Lively, [string]$Target) {
    # Lively restores its last wallpaper while starting and would overwrite ours.
    $proc = Get-Process Lively -ErrorAction SilentlyContinue | Select-Object -First 1
    $started = $null
    if ($proc) { try { $started = $proc.StartTime } catch {} }
    if (-not $proc -or ($started -and $started -gt (Get-Date).AddSeconds(-60))) {
        Write-Log 'Lively is not running or started less than 60 s ago; waiting 20 s'
        Start-Sleep -Seconds 20
    }
    $setwp = Start-Process -FilePath $Lively.Exe -ArgumentList @('setwp', '--file', "`"$Target`"") -PassThru -WindowStyle Hidden
    if ($setwp.WaitForExit(15000)) { return $true }
    Write-Log 'Lively setwp did not exit within 15 s; killing it'
    Stop-Process -Id $setwp.Id -Force -ErrorAction SilentlyContinue
    $false
}
