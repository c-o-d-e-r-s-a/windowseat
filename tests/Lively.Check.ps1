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
