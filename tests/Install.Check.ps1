. "$PSScriptRoot\..\src\Install.ps1"

# Shortcuts must keep non-ANSI paths intact (user names like 张伟), which WScript.Shell can't.
$dir = Join-Path $env:TEMP "windowseat-test 张伟 José $([guid]::NewGuid())"
[void][IO.Directory]::CreateDirectory($dir)
try {
    $arguments = "--headless powershell.exe -File `"$dir\Rotate.ps1`""
    Save-WsShortcut (Join-Path $dir '更改壁纸.lnk') "$env:SystemRoot\System32\conhost.exe" $arguments $dir 0x0657
    Save-WsShortcut (Join-Path $dir 'folder.lnk') $dir $null $null 0

    $folder = (New-Object -ComObject Shell.Application).NameSpace($dir)
    $link = $folder.ParseName('更改壁纸.lnk').GetLink
    Assert ($link.Path -eq "$env:SystemRoot\System32\conhost.exe") 'shortcut target'
    Assert ($link.Arguments -eq $arguments) 'non-ANSI arguments survive'
    Assert ($link.WorkingDirectory -eq $dir) 'non-ANSI working directory survives'
    Assert ($link.Hotkey -eq 0x0657) 'Ctrl+Alt+W hotkey'
    Assert ($folder.ParseName('folder.lnk').GetLink.Path -eq $dir) 'shortcut to a non-ANSI folder'
} finally {
    Remove-Item -LiteralPath $dir -Recurse -Force
}
