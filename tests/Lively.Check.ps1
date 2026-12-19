. "$PSScriptRoot\..\src\Common.ps1"

# Microsoft Store Lively: real data under its package, but it names paths as %LOCALAPPDATA%\Lively Wallpaper.
$store = [pscustomobject]@{ DataDir = "$env:LOCALAPPDATA\Packages\12030rocksdanister.LivelyWallpaper_97hta09mmv6hy\LocalCache\Local\Lively Wallpaper" }
$view = "$env:LOCALAPPDATA\Lively Wallpaper\Library\SaveData\wptmp\abc.123"
$real = "$($store.DataDir)\Library\SaveData\wptmp\abc.123"
Assert ((ConvertFrom-LivelyPath $store $view) -eq $real) 'Store: Lively view maps to the real folder'
Assert ((ConvertTo-LivelyPath $store $real) -eq $view) 'Store: real folder maps back to the Lively view'
Assert ((ConvertFrom-LivelyPath $store $view.ToUpper()) -eq ($store.DataDir + $view.ToUpper().Substring("$env:LOCALAPPDATA\Lively Wallpaper".Length))) 'Store: case-insensitive'
Assert ((ConvertFrom-LivelyPath $store "$env:LOCALAPPDATA\Lively Wallpaper2\x") -eq "$env:LOCALAPPDATA\Lively Wallpaper2\x") 'Store: a sibling folder with a longer name is not mapped'
Assert ((ConvertTo-LivelyPath $store 'D:\Vídeos de José\clip.mp4') -eq 'D:\Vídeos de José\clip.mp4') 'Store: files outside Lively data are passed as is'

$installer = [pscustomobject]@{ DataDir = "$env:LOCALAPPDATA\Lively Wallpaper" }
Assert ((ConvertFrom-LivelyPath $installer $view) -eq $view -and (ConvertTo-LivelyPath $installer $view) -eq $view) 'installer version: no mapping'

# Lively's library: only plain media items that really sit in <WallpaperDir>\wallpapers\<id>
Assert (Test-WsLibraryMediaType 7) 'library type: video number'
Assert ((Test-WsLibraryMediaType 8) -and (Test-WsLibraryMediaType 11)) 'library type: gif and picture numbers'
Assert ((Test-WsLibraryMediaType 'video') -and (Test-WsLibraryMediaType 'GIF') -and (Test-WsLibraryMediaType 'picture')) 'library type: names'
foreach ($bad in 0, 1, 2, 3, 4, 5, 6, 9, 10, 12, 'web', 'app', 'url', 'unity', '', $null, $true, @(7), 'x') {
    Assert (-not (Test-WsLibraryMediaType $bad)) "library type rejected: $bad"
}

$base = Join-Path ([IO.Path]::GetFullPath($env:TEMP)) "Lively Lib Tëst 张 $([guid]::NewGuid())"
$lib = [pscustomobject]@{ WallpaperDir = Join-Path $base 'Library' }
$walls = Join-Path $lib.WallpaperDir 'wallpapers'
function New-Item-Lib([string]$Id, [string]$Json, [string]$Media = 'clip.mp4') {
    $d = Join-Path $walls $Id
    [void][IO.Directory]::CreateDirectory($d)
    if ($Json) { [IO.File]::WriteAllText((Join-Path $d 'LivelyInfo.json'), $Json) }
    if ($Media) { [IO.File]::WriteAllText((Join-Path $d $Media), $Id) }   # content differs per item, so nothing is a duplicate by accident
    $d
}
try {
    $ok = New-Item-Lib 'ok.video' '{"Title":"a","Type":7,"FileName":"clip.mp4","IsAbsolutePath":false,"Arguments":null}'
    [void](New-Item-Lib 'ok.gif' '{"Type":"gif","FileName":"clip.gif","IsAbsolutePath":null}' 'clip.gif')
    [void](New-Item-Lib 'ok.pic' '{"Type":11,"FileName":"clip.png"}' 'clip.png')
    [void](New-Item-Lib 'bad.web' '{"Type":1,"FileName":"index.html"}' 'index.html')
    [void](New-Item-Lib 'bad.app' '{"Type":0,"FileName":"game.exe"}' 'game.exe')
    [void](New-Item-Lib 'bad.url' '{"Type":3,"FileName":"https://example.com"}' '')
    [void](New-Item-Lib 'bad.abs' '{"Type":7,"FileName":"C:\\Windows\\clip.mp4","IsAbsolutePath":true}' '')
    [void](New-Item-Lib 'bad.climb' '{"Type":7,"FileName":"..\\clip.mp4"}' '')
    [void](New-Item-Lib 'bad.sub' '{"Type":7,"FileName":"sub/clip.mp4"}' '')
    [void](New-Item-Lib 'bad.nofile' '{"Type":7,"FileName":"missing.mp4"}' '')
    [void](New-Item-Lib 'bad.nofilename' '{"Type":7}' '')
    [void](New-Item-Lib 'bad.json' '{ not json' '')
    [void](New-Item-Lib 'bad.nojson' '' 'clip.mp4')
    [IO.File]::WriteAllText((Join-Path $walls 'stray.txt'), 'x')

    # A junction inside the library must not lead outside it
    $outside = Join-Path $base 'outside'
    [void][IO.Directory]::CreateDirectory($outside)
    [IO.File]::WriteAllText((Join-Path $outside 'LivelyInfo.json'), '{"Type":7,"FileName":"clip.mp4"}')
    [IO.File]::WriteAllText((Join-Path $outside 'clip.mp4'), 'x')
    [void](New-Item -ItemType Junction -Path (Join-Path $walls 'bad.junction') -Target $outside)

    Assert (Test-WsLibraryFolder $lib $ok) 'library folder: valid video item'
    Assert (-not (Test-WsLibraryFolder $lib (Join-Path $walls 'bad.web'))) 'library folder: web item rejected'
    Assert (-not (Test-WsLibraryFolder $lib (Join-Path $walls 'bad.junction'))) 'library folder: junction rejected'
    Assert (-not (Test-WsLibraryFolder $lib $outside)) 'library folder: outside the library rejected'
    Assert (-not (Test-WsLibraryFolder $lib $walls)) 'library folder: the wallpapers folder itself rejected'
    Assert (-not (Test-WsLibraryFolder $lib "$ok\sub")) 'library folder: nested folder rejected'
    Assert (-not (Test-WsLibraryFolder $lib (Join-Path $lib.WallpaperDir 'SaveData\wptmp\x'))) 'library folder: wptmp is not the library'
    Assert (-not (Test-WsLibraryFolder $lib (Join-Path $walls 'nothere'))) 'library folder: missing folder'
    Assert (-not (Test-WsLibraryFolder $lib '')) 'library folder: empty path'
    Assert (-not (Test-WsLibraryFolder ([pscustomobject]@{ WallpaperDir = $null }) $ok)) 'library folder: no Lively data folder'

    [void](New-Item-Lib 'bad.ext' '{"Type":7,"FileName":"clip.xyz"}' 'clip.xyz')
    [void](New-Item-Lib 'bad.empty' '{"Type":7,"FileName":"clip.mp4"}' '')
    [IO.File]::WriteAllText((Join-Path $walls 'bad.empty\clip.mp4'), '')
    $items = @(Get-LivelyLibraryItems $lib)
    $keys = $items.Key
    Assert (($keys | Sort-Object) -join ',' -eq 'lively:ok.gif,lively:ok.pic,lively:ok.video') "library keys: $($keys -join ', ')"
    $first = $items | Where-Object Key -eq 'lively:ok.video'
    Assert ($first.Folder -eq $ok -and $first.Media -eq (Join-Path $ok 'clip.mp4') -and $first.Length -eq 'ok.video'.Length -and $first.Title -eq 'a') 'library item: folder, media, size and title'
    Assert ($null -eq $first.Thumbnail) 'library item: no thumbnail when none is named'
    [IO.File]::WriteAllText((Join-Path $ok 'thumb.jpg'), 'thumb')
    [IO.File]::WriteAllText((Join-Path $ok 'LivelyInfo.json'), '{"Title":"  My Clip  ","Type":7,"FileName":"clip.mp4","Thumbnail":"thumb.jpg"}')
    $withThumb = Get-LivelyLibraryItem $lib $ok
    Assert ($withThumb.Thumbnail -eq (Join-Path $ok 'thumb.jpg') -and $withThumb.Title -eq 'My Clip') 'library item: thumbnail and trimmed title'
    [IO.File]::WriteAllText((Join-Path $ok 'LivelyInfo.json'), '{"Type":7,"FileName":"clip.mp4","Thumbnail":"..\\..\\x.jpg"}')
    Assert ($null -eq (Get-LivelyLibraryItem $lib $ok).Thumbnail) 'library item: a thumbnail path outside the folder is ignored'
    Assert ((Get-LivelyLibraryItem $lib $ok).Title -eq 'clip') 'library item: title falls back to the file name'
    [IO.File]::WriteAllText((Join-Path $ok 'LivelyInfo.json'), '{"Title":"a","Type":7,"FileName":"clip.mp4","IsAbsolutePath":false,"Arguments":null}')

    # Same file (same SHA-256) is listed once: the wallpaper folder wins, then the first library item.
    $folderFiles = Join-Path $base 'mine'
    [void][IO.Directory]::CreateDirectory($folderFiles)
    [IO.File]::WriteAllText((Join-Path $walls 'ok.video\clip.mp4'), 'same video bytes')
    [IO.File]::WriteAllText((Join-Path $walls 'ok.gif\clip.gif'), 'same video bytes')
    [IO.File]::WriteAllText((Join-Path $walls 'ok.pic\clip.png'), 'other video byte')   # same size, different content
    [IO.File]::WriteAllText((Join-Path $folderFiles 'copy.mp4'), 'same video bytes')
    Assert (@(Get-LivelyLibraryItems $lib @()).Count -eq 2) 'duplicates: two identical library items collapse to one'
    Assert (@(Get-LivelyLibraryItems $lib @()).Key -contains 'lively:ok.gif') 'duplicates: the first item (by name) is the one kept'
    $kept = @(Get-LivelyLibraryItems $lib @((Join-Path $folderFiles 'copy.mp4')))
    Assert ($kept.Count -eq 1 -and $kept[0].Key -eq 'lively:ok.pic') "duplicates: a copy of a wallpaper-folder file is dropped (kept: $($kept.Key -join ', '))"
    [IO.File]::WriteAllText((Join-Path $folderFiles 'different.mp4'), 'not the same!!!!')   # same size, different content
    Assert (@(Get-LivelyLibraryItems $lib @((Join-Path $folderFiles 'different.mp4'))).Count -eq 2) 'duplicates: same size but different content is kept'
    Assert (@(Get-LivelyLibraryItems $lib @((Join-Path $folderFiles 'missing.mp4'), 'not a path')).Count -eq 2) 'duplicates: unreadable folder files are ignored'
    Assert ((Get-WsFileSha256 (Join-Path $folderFiles 'copy.mp4')) -eq (Get-WsFileSha256 (Join-Path $walls 'ok.gif\clip.gif'))) 'sha256: identical files match'
    Assert ((Get-WsFileSha256 (Join-Path $folderFiles 'copy.mp4')) -match '\A[0-9a-f]{64}\z') 'sha256: lower-case hex'
    Assert ($null -eq (Get-WsFileSha256 (Join-Path $folderFiles 'missing.mp4'))) 'sha256: missing file gives null'
    [IO.File]::WriteAllText((Join-Path $walls 'ok.gif\clip.gif'), 'changed bytes')
    Assert ((Get-WsFileSha256 (Join-Path $walls 'ok.gif\clip.gif')) -ne (Get-WsFileSha256 (Join-Path $folderFiles 'copy.mp4'))) 'sha256: a changed file is hashed again'
    [IO.File]::WriteAllText((Join-Path $walls 'ok.gif\clip.gif'), 'ok.gif')
    [IO.File]::WriteAllText((Join-Path $walls 'ok.pic\clip.png'), 'ok.pic')
    [IO.File]::WriteAllText((Join-Path $walls 'ok.video\clip.mp4'), 'ok.video')

    # The app passes the media file of an item; Rotate turns it back into the item's key
    Assert ((Get-LivelyLibraryKeyForFile $lib (Join-Path $walls 'ok.video\clip.mp4')) -eq 'lively:ok.video') 'key for file: a library media file'
    Assert (-not (Get-LivelyLibraryKeyForFile $lib (Join-Path $walls 'bad.web\index.html'))) 'key for file: a web item is not accepted'
    Assert (-not (Get-LivelyLibraryKeyForFile $lib (Join-Path $folderFiles 'copy.mp4'))) 'key for file: a file outside the library'
    Assert (-not (Get-LivelyLibraryKeyForFile $lib (Join-Path $walls 'ok.video\other.mp4'))) 'key for file: a file that is not the item media'
    Assert (-not (Get-LivelyLibraryKeyForFile $lib '')) 'key for file: empty path'

    # "My Wallpapers" (SaveData\wptmp): what the user adds in Lively. Keys are lively:my/<id>.
    $mineRoot = Join-Path $lib.WallpaperDir 'SaveData\wptmp'
    foreach ($id in 'mine.a', 'mine.b', 'mine.made-by-windowseat') {
        $d = Join-Path $mineRoot $id
        [void][IO.Directory]::CreateDirectory($d)
        [IO.File]::WriteAllText((Join-Path $d 'LivelyInfo.json'), '{"Title":"' + $id + '","Type":7,"FileName":"clip.mp4"}')
        [IO.File]::WriteAllText((Join-Path $d 'clip.mp4'), $id)
    }
    $all = @(Get-LivelyLibraryItems $lib @())
    Assert (($all.Key | Sort-Object) -join ',' -eq 'lively:my/mine.a,lively:my/mine.b,lively:my/mine.made-by-windowseat,lively:ok.gif,lively:ok.pic,lively:ok.video') "my wallpapers are listed after the gallery items: $($all.Key -join ', ')"
    $madeByUs = Join-Path $mineRoot 'mine.made-by-windowseat'
    $withSkip = @(Get-LivelyLibraryItems $lib @() @($madeByUs, "$madeByUs\"))
    Assert ($withSkip.Key -notcontains 'lively:my/mine.made-by-windowseat' -and $withSkip.Count -eq 5) 'imports made by WindowSeat are skipped'
    Assert ((Get-LivelyLibraryFolder $lib 'lively:my/mine.a') -eq (Join-Path $mineRoot 'mine.a')) 'my wallpapers key resolves to its folder'
    Assert (-not (Get-LivelyLibraryFolder $lib 'lively:my/')) 'my wallpapers key: empty name rejected'
    Assert (-not (Get-LivelyLibraryFolder $lib 'lively:my/mine.a/x')) 'my wallpapers key: nested name rejected'
    Assert (-not (Get-LivelyLibraryFolder $lib 'lively:mine.a')) 'my wallpapers key: needs the my/ prefix'
    Assert ((Get-LivelyLibraryKeyForFile $lib (Join-Path $mineRoot 'mine.b\clip.mp4')) -eq 'lively:my/mine.b') 'key for file: a my wallpapers media file'
    Assert (Test-WsLibraryFolder $lib (Join-Path $mineRoot 'mine.a')) 'library folder: a my wallpapers item'
    [IO.File]::WriteAllText((Join-Path $mineRoot 'mine.b\clip.mp4'), 'ok.pic')   # same bytes as the gallery item ok.pic
    Assert (@(Get-LivelyLibraryItems $lib @()).Key -notcontains 'lively:my/mine.b') 'duplicates: my wallpapers item equal to a gallery item is dropped'
    Assert ((Get-LivelyLibraryFolder $lib 'lively:ok.video') -eq $ok) 'library key resolves to its folder'
    foreach ($bad in 'lively:bad.web', 'lively:', 'lively:..', 'lively:ok.video\..', 'lively:a/b', 'ok.video', 'lively:nothere', '') {
        Assert (-not (Get-LivelyLibraryFolder $lib $bad)) "library key rejected: '$bad'"
    }
    Assert (@(Get-LivelyLibraryItems ([pscustomobject]@{ WallpaperDir = Join-Path $base 'nothing' })).Count -eq 0) 'library items: no library folder gives an empty list'
    [IO.Directory]::Delete((Join-Path $walls 'bad.junction'))
    Remove-Item -LiteralPath (Join-Path $walls 'ok.video') -Recurse -Force
    Assert (-not (Get-LivelyLibraryFolder $lib 'lively:ok.video')) 'library key: item deleted in Lively is gone'

} finally {
    if (Test-Path -LiteralPath (Join-Path $walls 'bad.junction')) { [IO.Directory]::Delete((Join-Path $walls 'bad.junction')) }
    Remove-Item -LiteralPath $base -Recurse -Force
}