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
    # GetLink.Path is the legacy ANSI path, which a PC whose code page lacks these characters (a CI runner) returns with "?".
    # Target.Path comes from the Unicode item list; the file bytes are the last resort.
    $folderLink = $folder.ParseName('folder.lnk').GetLink
    $leaf = [Text.Encoding]::Unicode.GetBytes((Split-Path -Leaf $dir)) -join ','
    $fileBytes = [IO.File]::ReadAllBytes((Join-Path $dir 'folder.lnk')) -join ','
    Assert (($folderLink.Target.Path -eq $dir) -or $fileBytes.Contains($leaf)) 'shortcut to a non-ANSI folder'

    # Rewriting an unchanged hotkey shortcut can make Explorer drop Ctrl+Alt+W.
    $WsStartMenuDir = Join-Path $dir 'menu'
    Set-WsShortcuts $dir
    $hotkeyLnk = Join-Path $WsStartMenuDir "$(Get-Text 'shortcutChangeNow').lnk"
    $old = [datetime]'2000-01-01'
    [IO.File]::SetLastWriteTime($hotkeyLnk, $old)
    Set-WsShortcuts $dir
    Assert ([IO.File]::GetLastWriteTime($hotkeyLnk) -eq $old) 'unchanged hotkey shortcut is left alone'
    $bytes = [IO.File]::ReadAllBytes($hotkeyLnk); $bytes[64] = 0; [IO.File]::WriteAllBytes($hotkeyLnk, $bytes)
    Set-WsShortcuts $dir
    Assert ([IO.File]::ReadAllBytes($hotkeyLnk)[64] -eq 0x57) 'changed hotkey shortcut is rewritten'
} finally {
    Remove-Item -LiteralPath $dir -Recurse -Force
}
