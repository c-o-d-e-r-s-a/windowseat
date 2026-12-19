# WsCaption.dll must load and Apply must not throw on a zero HWND.

. (Join-Path $PSScriptRoot '..\src\Common.ps1')

$dll = Join-Path $PSScriptRoot '..\src\WsCaption.dll'
Assert (Test-Path -LiteralPath $dll) 'src\WsCaption.dll is missing; run tools\Build-WsCaption.ps1'
$asm = [Reflection.Assembly]::LoadFrom($dll)
$t = $asm.GetType('Windowseat.WsCaption')
Assert ($null -ne $t) 'Windowseat.WsCaption type not found'
$m = $t.GetMethod('Apply')
Assert ($null -ne $m) 'Apply method not found'
[void]$m.Invoke($null, @([IntPtr]::Zero, $true))
[void]$m.Invoke($null, @([IntPtr]::Zero, $false))
Assert ($null -ne $t.GetMethod('SetAppId')) 'SetAppId method not found'
Assert ($null -ne $t.GetMethod('ClearAppId')) 'ClearAppId method not found'
[void]$t.GetMethod('SetAppId').Invoke($null, @([IntPtr]::Zero, 'x', 'x', 'x', 'x'))
[void]$t.GetMethod('ClearAppId').Invoke($null, @([IntPtr]::Zero))