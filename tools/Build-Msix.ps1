# Maintainer and CI only. Build the unsigned package for Partner Center, never for GitHub downloads.
param(
    [Parameter(Mandatory)]
    [ValidatePattern('\A[0-9]{1,5}\.[0-9]{1,5}\.[0-9]{1,5}(-[0-9A-Za-z]+([.-][0-9A-Za-z]+)*)?\z')]
    [string]$Version
)

$ErrorActionPreference = 'Stop'
$msixVersion = ($Version -split '-')[0] + '.0'  # The Store reserves the revision.
foreach ($part in $msixVersion.Split('.')) {
    if ([int]$part -gt 65535) { throw 'MSIX version component exceeds 65535' }
}

$work = Join-Path $env:TEMP "ws-msix-$([guid]::NewGuid())"
$stage = Join-Path $work 'stage'
Push-Location -LiteralPath (Split-Path $PSScriptRoot)
try {
    [void][IO.Directory]::CreateDirectory($work)
    # Windows PowerShell Expand-Archive requires a .zip extension.
    $nupkg = Join-Path $work 'sdk.zip'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -UseBasicParsing -Uri 'https://api.nuget.org/v3-flatcontainer/microsoft.windows.sdk.buildtools/10.0.28000.2957/microsoft.windows.sdk.buildtools.10.0.28000.2957.nupkg' -OutFile $nupkg
    if ((Get-FileHash -LiteralPath $nupkg -Algorithm SHA256).Hash -ne 'B7163FC6F636172726D0985963E4F7F11C41AFE1C7FDFE78F8051877360ED696') { throw 'SDK BuildTools hash mismatch' }
    Expand-Archive -LiteralPath $nupkg -DestinationPath "$work\sdk"
    $makeappx = "$work\sdk\bin\10.0.28000.0\x64\makeappx.exe"

    foreach ($dir in 'src','locales','assets\store','docs','packs\starter') {
        [void][IO.Directory]::CreateDirectory("$stage\$dir")
    }
    Copy-Item src\*.ps1, src\WsCaption.dll "$stage\src"
    Copy-Item locales\*.json "$stage\locales"
    Copy-Item assets\windowseat.ico "$stage\assets"
    Copy-Item assets\store\*.png "$stage\assets\store"
    Copy-Item docs\wallpaper-sites.md, docs\my-recommendations.md "$stage\docs"
    # Store build only: leave out sites that can raise the age rating (Store policy 11.11.3).
    foreach ($doc in "$stage\docs\wallpaper-sites.md", "$stage\docs\my-recommendations.md") {
        $lines = Get-Content -LiteralPath $doc -Encoding UTF8 |
            Where-Object { $_ -notmatch 'motionbgs\.com|moewalls\.com|commons\.wikimedia\.org' }
        Set-Content -LiteralPath $doc -Value $lines -Encoding UTF8
    }
    Copy-Item packs\starter\release.json, packs\starter\pack.csv "$stage\packs\starter"
    Copy-Item LICENSE, NOTICE "$stage"
    Set-Content -LiteralPath "$stage\VERSION" -Value $Version -Encoding UTF8 -NoNewline
    (Get-Content packaging\msix\AppxManifest.xml -Raw -Encoding UTF8).Replace('Version="0.0.0.0"', "Version=`"$msixVersion`"") |
        Set-Content -LiteralPath "$stage\AppxManifest.xml" -Encoding UTF8

    & "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:winexe /win32icon:assets\windowseat.ico `
        /out:"$stage\WindowSeat.exe" packaging\msix\Launcher.cs
    if ($LASTEXITCODE -ne 0) { throw 'csc (launcher) failed' }
    [void](New-Item -ItemType Directory -Force -Path dist)
    & $makeappx pack /o /d $stage /p dist\Windowseat.msix
    if ($LASTEXITCODE -ne 0) { throw 'makeappx failed' }
} finally {
    Pop-Location
    if ([IO.Directory]::Exists($work)) { [IO.Directory]::Delete($work, $true) }
}
