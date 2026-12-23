# Security

WindowSeat changes your wallpaper automatically. It is built to be small, local, and safe. This page explains what it does, what it does not do, and how to report a problem.

## Report a vulnerability

Please do **not** open a public issue for a security problem.

1. Open this repository's **Security** tab on GitHub.
2. Click **Report a vulnerability**. This sends a private report that only the maintainer can read.
3. Say what you found, how to repeat it, and which version and Windows build you used.

I will answer as soon as I can, fix confirmed problems, and credit you in the release notes if you want that.

Not a security problem? Use a normal [issue](../../issues) for bugs and ideas.

## What WindowSeat does

- It runs only as your user account. It **never asks for administrator rights**.
- It keeps everything under your own profile: `%LOCALAPPDATA%\Windowseat` (settings, state, log, wallpapers) and `%LOCALAPPDATA%\Programs\Windowseat` (program files).
- It adds one scheduled task, named `Windowseat`, for your user only. The task runs `Rotate.ps1` from the program folder above, through the system's `conhost.exe` and `powershell.exe`.
- It has no tray icon and no background service. The app runs only while its window is open.
- It deletes only what it created: its own folders, settings, log, scheduled task, shortcuts, and the Lively imports it made itself. It never deletes your wallpapers.
- It uses Windows PowerShell 5.1 (built into Windows). All the code is readable scripts.

## What WindowSeat does not do

- No telemetry, no accounts, no ads, no update checks.
- No network access while it runs. The only exception happens **only when you ask**: downloading the starter wallpaper pack from this project's own GitHub Release, after you tick the box or click the button. The size is shown first. The download is accepted only from `github.com` and GitHub's own download hosts over HTTPS, only if its SHA256 matches `packs/starter/release.json`, and only the allowed file types are unpacked (no path tricks). A silent install (winget, Store, `/VERYSILENT`) never downloads it.
- **Get Lively Wallpaper** opens Lively's Microsoft Store page in your browser when you click it. WindowSeat does not install Lively for you.
- Links in the app open in your browser only when you click them, and only `https://` and `http://` links are opened.
- It does not run any file from your wallpapers folder. Only picture and video file types are ever passed to Lively.

Lively Wallpaper is a separate app. It has its own update check; see [Lively's page](https://github.com/rocksdanister/lively).

## The limits you should know about

- Another program running as **you** can edit WindowSeat's files, just like it can edit anything else you own. WindowSeat does not try to protect itself from that, but it is designed so that edited files cannot make it delete or run more than it should.
- The setup `.exe` from GitHub is **not code-signed** (signing certificates cost money, I'm broke loll). Windows may warn you the first time. Check the fingerprint as described below. The Microsoft Store version is signed by Microsoft.
- If Windows Smart App Control is on, it blocks unsigned apps with no override. Use the Microsoft Store version.

## Verify your download

Every release has a `SHA256SUMS.txt` file with the fingerprint of `Windowseat-Setup.exe`. In PowerShell, in the folder with the file:

```powershell
(Get-FileHash .\Windowseat-Setup.exe -Algorithm SHA256).Hash
```

The result must match the line in `SHA256SUMS.txt` (capital or small letters do not matter). If it does not, delete the file and download it again from the [Releases page](../../releases).

Release files are built by [GitHub Actions](.github/workflows/release.yml) from a tagged commit, with every tool and action pinned by SHA256 or commit.
