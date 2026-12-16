# MSIX package (Microsoft Store)

Task 12's real Store build, started as a proof of concept in Task 11. The package is only a delivery vehicle: `App.ps1`
detects it is running from the package (`Test-WsRunningFromPackage` in `Common.ps1`) and on every launch runs
`Install.ps1 -FromPackage`, which copies the package's files to `%LOCALAPPDATA%\Programs\Windowseat\` and writes
`package.json` (package family name, version) there; everything else (schedule, Lively, starter pack) is the app's normal
welcome flow. `Rotate.ps1 -Auto` refreshes that copy when the Store installs a newer version, and runs `Uninstall.ps1
-Silent` if the package is ever removed (see AGENTS.md, "Distribution", and `Common.ps1`'s `Test-WsPackageUpdated` /
`Test-WsPackageRemoved`).

- `AppxManifest.xml`: real Partner Center identity (Name `SaadAgaria.WindowSeatLiveWallpapersAuto-Rotated`, publisher CN
  from the reservation). `Version` is a placeholder (`0.0.0.0`); the build step below replaces it. `runFullTrust` only;
  `unvirtualizedResources` is not needed (see the comment in the file) and Microsoft reserves it for games.
- `Launcher.cs`: the entry point `WindowSeat.exe`. It starts `src\App.ps1` through `conhost.exe --headless`.

`$WsPackageName` in `src\Common.ps1` must stay in sync with `AppxManifest.xml`'s `Identity/Name` if the reservation
ever changes.

## Tools (all free, no admin)

- `makeappx.exe` and `signtool.exe`: in the NuGet package `Microsoft.Windows.SDK.BuildTools`, pinned to version
  `10.0.28000.2957` (SHA256 `B7163FC6F636172726D0985963E4F7F11C41AFE1C7FDFE78F8051877360ED696`) the same way Inno Setup
  is pinned in `release.yml`. A zip; the tools are under `bin\10.0.28000.0\x64\`. No Windows SDK install needed.
- `csc.exe`: ships with Windows in `%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\`.

## Build

`release.yml`'s "Build MSIX package" step is the reference implementation. The package layout mirrors the repo, so
`Install.ps1` and `App.ps1` find their files the same way:

```
<stage>\WindowSeat.exe
<stage>\AppxManifest.xml          (Version="x.y.z.0"; Store packages need revision 0)
<stage>\VERSION                   (plain text, e.g. "1.2.3"; read by the About page before Install.ps1 -FromPackage runs)
<stage>\src\*.ps1, src\WsCaption.dll
<stage>\locales\*.json
<stage>\assets\windowseat.ico, assets\store\*.png
<stage>\docs\wallpaper-sites.md, docs\my-recommendations.md
<stage>\packs\starter\release.json, pack.csv
<stage>\NOTICE, LICENSE
```

```powershell
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:winexe /win32icon:assets\windowseat.ico /out:<stage>\WindowSeat.exe packaging\msix\Launcher.cs
makeappx.exe pack /o /d <stage> /p Windowseat.msix
```

The Store signs the package itself; upload it unsigned. If Partner Center's upload page asks for `.msixupload` instead
of `.msix` (this has changed over time; check at upload time), zip the single `.msix` file and rename it `.msixupload`.

## Sideload test

A self-signed test certificate must be trusted **machine-wide** (`LocalMachine\TrustedPeople`, one UAC prompt);
trusting it only for the current user is rejected with `0x800B0109`. Remove the certificate afterwards. Because the
manifest now carries the real `Identity/Publisher`, the test certificate's `Subject` must match it exactly (a
self-signed certificate can use any subject you choose; it does not need to belong to Microsoft or Saad Agaria for a
local sideload test).

**This package shares real paths with any normal WindowSeat install on the machine**
(`%LOCALAPPDATA%\Programs\Windowseat`, `%LOCALAPPDATA%\Windowseat`, the `Windowseat` scheduled task, the `WindowSeat`
Start menu folder) by design — that's what lets `Rotate.ps1 -Auto` refresh or uninstall a real install from the
package. Back up all four before sideloading if a real install exists, and restore them afterwards.

```powershell
New-SelfSignedCertificate -Type Custom -Subject 'CN=63920687-D55D-47A9-9D43-1020075B9666' -KeyUsage DigitalSignature -CertStoreLocation Cert:\CurrentUser\My -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3','2.5.29.19={text}')
signtool.exe sign /fd SHA256 /sha1 <thumbprint> /s My Windowseat.msix
Add-AppxPackage Windowseat.msix
Start-Process 'shell:AppsFolder\SaadAgaria.WindowSeatLiveWallpapersAuto-Rotated_<hash>!WindowSeat'
```
