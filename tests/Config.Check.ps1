. "$PSScriptRoot\..\src\Common.ps1"

$dir = Join-Path $env:TEMP "windowseat-test-$([guid]::NewGuid())"
[void][IO.Directory]::CreateDirectory($dir)
try {
    $path = Join-Path $dir 'config.json'

    $c = Get-Config $path
    Assert ($c.mode -eq 'unlock' -and $c.intervalHours -eq 6 -and $c.dailyTime -eq '09:00' -and $c.order -eq 'shuffle' -and $c.screens -eq 'same') 'missing file gives defaults'
    Assert ($c.paused -eq $false -and $c.language -eq 'auto' -and $c.version -eq 1) 'missing file gives defaults (2)'
    Assert ($c.wallpaperFolder -eq $WsDefaultWallpaperFolder) 'default wallpaper folder'

    Set-Content -LiteralPath $path -Value '{ this is not json' -Encoding UTF8
    Assert ((Get-Config $path).mode -eq 'unlock') 'corrupt file gives defaults'
    Set-Content -LiteralPath $path -Value '"just a string"' -Encoding UTF8
    Assert ((Get-Config $path).mode -eq 'unlock') 'non-object JSON gives defaults'
    Set-Content -LiteralPath $path -Value '' -Encoding UTF8
    Assert ((Get-Config $path).mode -eq 'unlock') 'empty file gives defaults'

    Set-Content -LiteralPath $path -Value '{ "mode": "daily", "intervalHours": 99, "order": "bogus", "paused": "yes", "wallpaperFolder": "relative\\path", "myKey": 7 }' -Encoding UTF8
    $c = Get-Config $path
    Assert ($c.mode -eq 'daily') 'valid value is read'
    Assert ($c.intervalHours -eq 6 -and $c.dailyTime -eq '09:00' -and $c.order -eq 'shuffle' -and $c.paused -eq $false -and $c.wallpaperFolder -eq $WsDefaultWallpaperFolder) 'invalid values fall back to defaults'

    Assert ($c.useLivelyLibrary -eq $false) 'useLivelyLibrary is off by default'
    Set-Content -LiteralPath $path -Value '{ "useLivelyLibrary": true }' -Encoding UTF8
    Assert ((Get-Config $path).useLivelyLibrary -eq $true) 'useLivelyLibrary true is read'
    Set-Content -LiteralPath $path -Value '{ "useLivelyLibrary": "yes" }' -Encoding UTF8
    Assert ((Get-Config $path).useLivelyLibrary -eq $false) 'non-boolean useLivelyLibrary falls back to off'

    Set-Content -LiteralPath $path -Value '{ "dailyTime": "21:30" }' -Encoding UTF8
    Assert ((Get-Config $path).dailyTime -eq '21:30') 'dailyTime is read'
    Set-Content -LiteralPath $path -Value '{ "dailyTime": "25:99" }' -Encoding UTF8
    Assert ((Get-Config $path).dailyTime -eq '09:00') 'invalid dailyTime falls back'

    $c.mode = 'hours'
    $c.wallpaperFolder = 'D:\Fotos de José'
    Save-Config $c $path
    $c = Get-Config $path
    Assert ($c.mode -eq 'hours' -and $c.myKey -eq 7) 'save round-trips and keeps unknown keys'
    Assert ($c.wallpaperFolder -eq 'D:\Fotos de José') 'non-ASCII survives save'

    $statePath = Join-Path $dir 'state.json'
    Set-Content -LiteralPath $statePath -Value 'garbage' -Encoding UTF8
    $s = Get-State $statePath
    Assert ($s.played.Count -eq 0 -and $null -eq $s.lastRotation -and $s.imports.Count -eq 0) 'corrupt state starts fresh'
    $s.played = @('a\b.mp4')
    $s.lastRotation = '2026-12-13T10:00:00'
    $s.imports['a\b.mp4|123'] = 'C:\x\wptmp\abc'
    Save-State $s $statePath
    $s = Get-State $statePath
    Assert ($s.played.Count -eq 1 -and $s.played[0] -eq 'a\b.mp4') 'single played entry stays an array'
    Assert ($s.lastRotation -eq '2026-12-13T10:00:00' -and $s.imports['a\b.mp4|123'] -eq 'C:\x\wptmp\abc') 'state round-trips'

    Assert ($s.playedByMonitor.Count -eq 0) 'playedByMonitor defaults to empty'
    $s.playedByMonitor['2'] = @('x.mp4')
    $s.playedByMonitor['1'] = @('a.mp4', 'b.mp4')
    Save-State $s $statePath
    $s = Get-State $statePath
    Assert ($s.playedByMonitor['2'].Count -eq 1 -and $s.playedByMonitor['2'][0] -eq 'x.mp4') 'playedByMonitor single entry stays an array'
    Assert ($s.playedByMonitor['1'].Count -eq 2) 'playedByMonitor round-trips'
    Set-Content -LiteralPath $statePath -Value '{ "playedByMonitor": 5, "myKey": 1 }' -Encoding UTF8
    $s = Get-State $statePath
    Assert ($s.playedByMonitor.Count -eq 0 -and $s.myKey -eq 1) 'corrupt playedByMonitor is ignored, unknown keys kept'

    Assert ((Get-Text 'appName') -ceq 'WindowSeat') 'Get-Text reads en.json'
    Assert ((Get-Text 'noSuchKey') -eq 'noSuchKey') 'Get-Text falls back to the key'
    Assert ((Get-Text 'folderCount' 0) -ceq '0 wallpapers in this folder') 'Get-Text fills in a count of 0'
    Assert ((Get-Text 'folderCount' 7) -ceq '7 wallpapers in this folder') 'Get-Text fills in a count'
} finally {
    Remove-Item -LiteralPath $dir -Recurse -Force
}
