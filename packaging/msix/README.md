# MSIX package (Microsoft Store)

Starting point from Task 11 (proof of concept). Task 12 turns it into the real Store build. The package is only a delivery
vehicle: on first run the app copies itself to `%LOCALAPPDATA%\Programs\Windowseat\` and everything runs from there, as
with the setup .exe (see AGENTS.md, "Distribution").

- `AppxManifest.xml`: `runFullTrust` only. `unvirtualizedResources` is not needed (see the comment in the file) and
  Microsoft reserves it for games, so leave it out.
- `Launcher.cs`: the entry point `WindowSeat.exe`. It starts `src\App.ps1` through `conhost.exe --headless`.

## Tools (all free, no admin)

- `makeappx.exe` and `signtool.exe`: in the NuGet package `Microsoft.Windows.SDK.BuildTools` (a zip; `bin\<version>\x64\`).
  No Windows SDK install needed.
- `csc.exe`: ships with Windows in `%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\`.

## Build

The package layout mirrors the repo, so `Install.ps1` and `App.ps1` find their files the same way:

```
<stage>\WindowSeat.exe
<stage>\AppxManifest.xml          (set Version="x.y.z.0")
<stage>\src\*.ps1, src\WsCaption.dll
<stage>\locales\*.json
<stage>\assets\windowseat.ico, assets\store\*.png
<stage>\docs\wallpaper-sites.md, docs\my-recommendations.md
<stage>\packs\starter\release.json, pack.csv
<stage>\NOTICE, LICENSE
```

```powershell
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:winexe /win32icon:assets\windowseat.ico /out:<stage>\WindowSeat.exe packaging\msix\Launcher.cs
makeappx.exe pack /o /d <stage> /p WindowSeat.msix
```

The Store signs the package itself; upload it unsigned.

## Sideload test (this machine only)

A self-signed test certificate must be trusted **machine-wide** (`LocalMachine\TrustedPeople`, one UAC prompt);
trusting it only for the current user is rejected with `0x800B0109`. Remove the certificate afterwards.

```powershell
New-SelfSignedCertificate -Type Custom -Subject 'CN=WindowSeat Test' -KeyUsage DigitalSignature -CertStoreLocation Cert:\CurrentUser\My -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3','2.5.29.19={text}')
signtool.exe sign /fd SHA256 /sha1 <thumbprint> /s My WindowSeat.msix
Add-AppxPackage WindowSeat.msix
Start-Process 'shell:AppsFolder\WindowSeat.Test_<hash>!WindowSeat'
```
