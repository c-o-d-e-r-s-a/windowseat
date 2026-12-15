# Builds src\WsCaption.dll with the .NET Framework csc.exe (ships with Windows). Maintainer / CI only.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$src = Join-Path $root 'src\WsCaption.cs'
$out = Join-Path $root 'src\WsCaption.dll'
$csc = Join-Path ${env:WINDIR} 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path -LiteralPath $csc)) {
    $csc = Join-Path ${env:WINDIR} 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
}
if (-not (Test-Path -LiteralPath $csc)) { throw 'csc.exe not found' }
$psi = New-Object Diagnostics.ProcessStartInfo $csc, "/nologo /target:library /out:`"$out`" `"$src`""
$psi.UseShellExecute = $false
$p = [Diagnostics.Process]::Start($psi)
$p.WaitForExit()
if ($p.ExitCode -ne 0) { throw "csc failed with exit code $($p.ExitCode)" }
Write-Host "Built $out"