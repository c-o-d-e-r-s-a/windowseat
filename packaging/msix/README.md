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
  is pinned in `release.yml`. `tools\Build-Msix.ps1` downloads and verifies the SDK tools in a temporary folder.
  No Windows SDK install needed.
- `csc.exe`: ships with Windows in `%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\`.

## Build

Use a clean copy of the release tag. From the repo root in Windows PowerShell 5.1, pass the version without
the leading `v` (for example, `1.2.3` for `v1.2.3`):

```powershell
.\tools\Build-WsCaption.ps1
.\tools\Build-Msix.ps1 -Version 1.2.3
```

Submit `dist\Windowseat.msix` directly to Partner Center. CI runs the same build as a check but does not
upload the unsigned MSIX as a workflow artifact or release asset. The package layout mirrors the repo:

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

The Store signs the package. If Partner Center asks for `.msixupload` instead, check its current packaging
requirements before submitting.

## Before submitting

Two checks, both free and both worth doing on every release:

1. `tools\Test-MsixSideload.ps1` walks the whole lifecycle on this machine: it moves any existing install aside,
   signs a copy of the package with a throwaway certificate, installs it, launches it, checks the program-file
   sync, `package.json`, the Start menu shortcuts and the scheduled task, installs a higher version and confirms
   `Rotate.ps1 -Auto` refreshes the copy, removes the package and confirms the cleanup, then puts the earlier
   install back. It pauses once for the welcome screen, and needs an administrator twice (trusting and deleting
   the test certificate). The packages in `dist\` are left unsigned; only copies are signed.

   ```powershell
   .\tools\Build-Msix.ps1 -Version 1.0.0
   Copy-Item dist\Windowseat.msix dist\Windowseat-1.0.0.msix
   .\tools\Build-Msix.ps1 -Version 1.0.1
   Copy-Item dist\Windowseat.msix dist\Windowseat-1.0.1.msix
   .\tools\Test-MsixSideload.ps1 -Package dist\Windowseat-1.0.0.msix -UpdatePackage dist\Windowseat-1.0.1.msix
   ```

   An existing install is deliberately moved aside rather than installed over: a Store user has no `unins000.exe`,
   and `Rotate.ps1`'s package guards stand down when they find one, so testing on top of an Inno install would
   skip the update and cleanup paths entirely.

2. The **Windows App Certification Kit** runs many of the tests Store certification runs. It is deprecated but
   still works, and it ships only inside the Windows SDK:

   ```powershell
   winsdksetup.exe /features OptionId.WindowsSoftwareLogoToolkit /quiet /norestart
   # elevated, against a test-signed copy:
   & 'C:\Program Files (x86)\Windows Kits\10\App Certification Kit\appcert.exe' reset
   & 'C:\Program Files (x86)\Windows Kits\10\App Certification Kit\appcert.exe' test `
       -appxpackagepath <signed msix> -reportoutputpath report.xml
   ```

   WACK installs and launches the app itself, so move any real install aside first, as the harness does.

   Two results are expected and neither blocks certification:
   - **Blocked executables: FAIL**, flagging `powershell.exe` references in `WindowSeat.exe`, `App.ps1`,
     `Common.ps1`, `Schedule.ps1` and `Uninstall.ps1`. The report marks this test `OPTIONAL="TRUE"`, and
     Microsoft states optional Desktop Bridge tests "are informational only and will not be used to evaluate your
     app during Microsoft Store onboarding". It is the Windows 10 S limitation already known from Task 11:
     S mode blocks `powershell.exe`, so WindowSeat cannot run there.
   - **DPIAwarenessValidation: WARNING**, because `WindowSeat.exe` has no PerMonitorV2 manifest. The launcher
     creates no window at all; the UI is WPF inside `powershell.exe`, which is DPI aware through its own
     manifest. A warning does not fail certification, and manifesting a process that draws nothing would only
     change a compiled binary for no user-visible gain.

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
