# Every locale has exactly the keys of en.json, keeps its {0} placeholders, and is valid UTF-8 JSON.
. "$PSScriptRoot\..\src\Common.ps1"

$dir = Join-Path $PSScriptRoot '..\locales'
$strict = New-Object System.Text.UTF8Encoding($false, $true)   # throws on invalid bytes
function Read-Locale($File) {
    $bytes = [IO.File]::ReadAllBytes($File.FullName)
    $text = $strict.GetString($bytes).TrimStart([char]0xFEFF)
    $text | ConvertFrom-Json
}
function Get-Keys($Obj) { @($Obj.PSObject.Properties.Name | Where-Object { $_ -notlike '_*' } | Sort-Object) }
function Get-Placeholders([string]$Text) { @([regex]::Matches($Text, '\{\d+\}') | ForEach-Object Value | Sort-Object -Unique) }

$en = Read-Locale (Get-Item -LiteralPath "$dir\en.json")
$enKeys = Get-Keys $en
$files = Get-ChildItem -LiteralPath $dir -Filter '*.json' | Where-Object Name -ne 'en.json'
Assert ($files.Count -ge 12) "expected at least 12 translations, found $($files.Count)"

foreach ($f in $files) {
    $name = $f.Name
    $loc = Read-Locale $f
    Assert ($loc._language) "$name has no _language"
    $diff = Compare-Object $enKeys (Get-Keys $loc)
    Assert (-not $diff) "$name keys differ from en.json: $(($diff | ForEach-Object { $_.InputObject }) -join ', ')"
    foreach ($key in $enKeys) {
        Assert ($loc.$key -is [string] -and $loc.$key.Trim()) "$name has an empty $key"
        $want = Get-Placeholders $en.$key
        $got = Get-Placeholders $loc.$key
        Assert (($want -join ',') -eq ($got -join ',')) "$name $key placeholders differ: want [$want] got [$got]"
        Assert (($en.$key -split "`n").Count -eq ($loc.$key -split "`n").Count) "$name $key line breaks differ"
    }
    # The text in installDone and livelyManual must name the real shortcuts.
    Assert ($loc.installDone.Contains($loc.shortcutSettings)) "$name installDone does not contain shortcutSettings"
    Assert ($loc.livelyManual.Contains($loc.shortcutChangeNow)) "$name livelyManual does not contain shortcutChangeNow"
    Assert ($loc.shortcutSettings -ceq 'WindowSeat' -and $loc.appName -ceq 'WindowSeat') "$name must keep the app and shortcut name WindowSeat"
    Assert ($loc.shortcutChangeNow -eq $loc.changeNowButton) "$name shortcutChangeNow differs from changeNowButton"
    Assert ($loc.shortcutSettings -notmatch '[\\/:*?"<>|]' -and $loc.shortcutChangeNow -notmatch '[\\/:*?"<>|]' -and $loc.shortcutMyWallpapers -notmatch '[\\/:*?"<>|]') "$name has a shortcut name with characters not allowed in file names"
}

# Fallback chain
Assert ((Get-WsLocaleCodes 'es-MX')[1] -eq 'es') 'es-MX -> es'
Assert ((Get-WsLocaleCodes 'zh-CN') -contains 'zh-Hans') 'zh-CN -> zh-Hans'
Assert ((Get-WsLocaleCodes 'pt-PT') -contains 'pt-BR') 'pt-PT -> pt-BR'
Assert ((Get-WsLocaleCodes 'xx-YY')[-1] -eq 'en') 'unknown -> en'
foreach ($c in 'es-MX', 'zh-CN', 'pt-PT', 'ar-SA', 'ja-JP') {
    Assert (Get-WsLocaleCodes $c | Where-Object { Test-Path -LiteralPath "$dir\$_.json" }) "no locale file reachable for $c"
}
