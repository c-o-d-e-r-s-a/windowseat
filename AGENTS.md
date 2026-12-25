# AGENTS.md

The technical contract for everyone who changes WindowSeat: contributors and the coding tools they use. Read it before changing anything. `README.md` describes the product from the user's side; [CONTRIBUTING.md](CONTRIBUTING.md) explains how to send changes.

**Name:** users see **WindowSeat** (capital S) everywhere: app title, shortcuts, installer, Store, docs. Internal identifiers stay `Windowseat` because existing installs use them: the scheduled task, `%LOCALAPPDATA%\Windowseat`, `%LOCALAPPDATA%\Programs\Windowseat`, `windowseat.log`, file names, and the repo folder. Don't rename those.

## What we are building

A free, open-source Windows add-on for [Lively Wallpaper](https://github.com/rocksdanister/lively) that rotates live (video) wallpapers automatically. The **WindowSeat app** keeps everything in one place: the user's wallpapers (with a preview), settings, the pages that help users find more ("Best websites for wallpapers" and "My recommendations"), an optional starter pack of public-domain wallpapers, and About (credits, license, the author: Saad Agaria). It installs with no admin rights from the Microsoft Store, winget, or a GitHub download, and lets anyone, including non-technical people anywhere in the world, choose when wallpapers change and manage their own collection. The app only runs while it's open; the scheduled engine does the rotating.

Priorities, in order. When two conflict, the higher one wins:

1. **Local and safe.** No network access at runtime. No telemetry, no update checks, no accounts. Never needs admin.
2. **Easy for everyone.** A non-technical user who does not read English well must be able to install, configure, and uninstall it.
3. **Simple code.** The fewest moving parts that work. Boring, readable PowerShell.

## Hard rules

- **No network calls** in any runtime script. WindowSeat never installs Lively (users get it from the Microsoft Store; **Get Lively Wallpaper** only opens the Store page in the browser). There is exactly one download exception, and it happens only when the user asks for it:
  1. **The starter pack zip** may be downloaded from this project's own GitHub Release, from the app's welcome screen or Wallpapers page (or `Install.ps1 -StarterPack`), only after the user ticks a box or clicks a button that shows its size. A silent install (winget, Store) never downloads it. Rules:
     - the only allowed URL is the one in `packs/starter/release.json`, `https` on `github.com`, plus GitHub's own download redirect host (`objects.githubusercontent.com` or `release-assets.githubusercontent.com`);
     - write to a `.part` file and accept it only if its SHA256 matches `release.json`; otherwise delete it;
     - extract only entries with allowed wallpaper extensions plus `credits.txt`, and reject any entry path containing `..` or a drive letter;
     - a failure shows a clear message and never stops the install.

  Opening a web page in the browser when the user clicks a link (the wallpaper pages, About) is fine; Windowseat itself fetches nothing. No update checks, no telemetry, no other downloads.
- **Zero cost.** Publishing and running WindowSeat must never need money: no paid service, certificate, subscription, or tool. Free routes only (Inno Setup, GitHub Actions on a public repo, winget-pkgs, a free individual Partner Center account, Microsoft's free signing of Store MSIX packages, SignPath Foundation later if it accepts us). If a step seems to need money, open an issue first.
- **No resident process.** No tray icon, no background service. The app runs only while its window is open; rotation is done by the scheduled task.
- **No admin.** Everything is per-user: files under `%LOCALAPPDATA%`, scheduled tasks for the current user only, never "Run with highest privileges". If something seems to need admin, open an issue instead of working around it.
- **Windows PowerShell 5.1 only** (built into Windows). Do not use PowerShell 7 syntax (`??`, `?:`, `-Parallel`, `ForEach-Object -AsJob`, and so on). .NET Framework 4.8 types are fine: WPF loaded from a XAML string with `[Windows.Markup.XamlReader]` (the app), and WinForms. No `Add-Type` or other runtime compiling (it fails when `%TEMP%` has CJK characters). No third-party modules.
- **Save every `.ps1` as UTF-8 with BOM.** PowerShell 5.1 reads BOM-less files as the system ANSI code page, which corrupts non-English text. Read and write JSON with `-Encoding UTF8`.
- **Paths must work for everyone:** user names with spaces and non-ASCII characters (`C:\Users\José María`, `C:\Users\张伟`), other drive letters, and OneDrive. Always quote paths. Never hardcode `C:\`, a user name, or `C:\Wallpapers`. Use `$env:LOCALAPPDATA`, `$env:USERPROFILE`, and so on.
- **No user-facing text in code.** Every string a user can see comes from `locales/<lang>.json` through the shared `Get-Text` helper. Write English strings in simple, short sentences with no idioms, so they translate well. This rule is for the app. The website (`site/`) is English text written directly in its HTML, in the same simple style.
- **Never delete user files.** The only things Windowseat may delete are files it created itself: its install folder, its config, state, and log, its scheduled task, its shortcuts, and Lively imports it recorded in `state.json`.
- **No wallpaper files (videos, GIFs) in git.** `.gitignore` blocks them, including the maintainer's `free wallpapers/` folder. The only wallpapers we distribute are in the starter pack zip on GitHub Releases.
- **Starter pack: public domain only.** Every file must be CC0, public domain, or a work the maintainer created. Never include Pixabay, Pexels, Mixkit, or similar "free to use" content published under their own licenses: they forbid redistributing files as-is ("standalone"), including as wallpapers. Pixabay content published **before January 9, 2019** is CC0 and allowed. Linking to any wallpaper's page is always fine; that's what the recommendation pages are for. Tests create any media they need under `$env:TEMP` and delete it afterwards.

## Simplicity rules

- Before writing code, check whether it already exists in this repo, in PowerShell, or in Windows. Reuse first.
- No abstractions for single-use code, no speculative options, no frameworks.
- Mark deliberate simplifications with a comment naming the limit and the upgrade path.
- Comments explain constraints the code can't show, never what the next line does.
- Non-trivial logic needs one runnable check in `tests/` (a plain assert script, not Pester). Trivial code needs none.

## Architecture

Scope: **Windows only, built on Lively.** Don't add macOS/Linux code or another playback engine. Every call to Lively (finding it, `setwp`, reading its files) lives in `Common.ps1`, so the engine could be swapped later in one place.

```
windowseat/                     (this repo)
  src/
    Common.ps1                  shared: paths, config/state load+save, logging, Get-Text, Lively discovery
    Rotate.ps1                  the engine; run by the scheduled task and by "Change wallpaper now"
    Schedule.ps1                registers/unregisters the scheduled task for a given mode
    App.ps1                     the WindowSeat app (WPF): Wallpapers, Settings, Find more, About, first-run welcome
    Install.ps1                 per-user install / upgrade (idempotent); called by the setup .exe and the MSIX first run
    Uninstall.ps1               removes everything Windowseat added
    Get-StarterPack.ps1         downloads, verifies, and extracts the starter pack zip from GitHub Releases
    WsCaption.cs                title bar colours; built into WsCaption.dll at build time, never on the user's machine
  locales/
    en.json                     source strings; other languages use the same keys
  packs/
    starter/pack.csv            file, title, source_url, author, license, published, sha256 (no media)
    starter/release.json        url, sha256, size_bytes of the uploaded starter pack zip
  tools/
    New-StarterPack.ps1         maintainer tool: validates pack.csv against the local videos and builds the zip
    New-Icons.ps1               builds the .ico and Store PNGs from assets/logo.png
    Build-WsCaption.ps1         builds src/WsCaption.dll
    Build-Msix.ps1              builds the Store package
    Test-MsixSideload.ps1       maintainer tool: installs, updates and removes the Store package locally
    Build-Site.ps1              builds the website into dist/site: site/ plus its images from docs/ and assets/
  site/                         the public website: one page of plain HTML, CSS and JavaScript; loads nothing from other hosts
  docs/
    wallpaper-sites.md          "Best websites for wallpapers"
    my-recommendations.md       "My recommendations": the author's favourites, linked to their pages
  assets/                       logo master, windowseat.ico, store/ PNGs (with docs/app-*.png and docs/app-trailer.jpg, the only images in git)
  installer/
    windowseat.iss              Inno Setup script (wraps Install.ps1 / Uninstall.ps1)
  packaging/
    msix/                       AppxManifest.xml and the entry launcher for the Store package
    winget/                     winget-pkgs manifests
  tests/
    run.ps1                     runs every check in tests/; exits non-zero on failure
  LICENSE, NOTICE               Apache 2.0 and the attribution notice
  .github/workflows/release.yml on a tag: builds and publishes Windowseat-Setup.exe + SHA256; checks the MSIX build
  .github/workflows/pages.yml   on a push to main that changes the website: publishes it to GitHub Pages
```

### On the user's machine

| What | Where |
|---|---|
| Program files | `%LOCALAPPDATA%\Programs\Windowseat\` |
| Config, state, log | `%LOCALAPPDATA%\Windowseat\config.json`, `state.json`, `windowseat.log` |
| Wallpapers (default) | `%LOCALAPPDATA%\Windowseat\Wallpapers\` (the starter pack goes in a `Starter pack` subfolder) |
| Scheduled task | `Windowseat` in the Task Scheduler root, for the current user only |
| Start menu | `WindowSeat` folder: **WindowSeat** (the app), **Change wallpaper now** (hotkey Ctrl+Alt+W), **My wallpapers**. The Store build has no **WindowSeat** shortcut, because the Store's Start entry is the app. |

The wallpapers folder is under `%LOCALAPPDATA%` on purpose. Known-folder redirection often syncs Documents, Pictures, or Videos to OneDrive, which would upload hundreds of MB and break the "nothing leaves your PC" promise. Users can choose another folder in Settings.

### config.json

| Key | Values | Default | Meaning |
|---|---|---|---|
| `version` | `1` | `1` | schema version |
| `mode` | `unlock`, `daily`, `hours`, `signin`, `manual` | `unlock` | when to rotate (see Scheduling) |
| `intervalHours` | 1-24 | `6` | used only when `mode` is `hours` |
| `dailyTime` | `H:mm` or `HH:mm`, 24-hour | `09:00` | used only when `mode` is `daily`; calendar trigger time |
| `order` | `shuffle`, `sequential` | `shuffle` | shuffle = random, no repeats until all are shown |
| `screens` | `same`, `different` | `same` | multi-monitor behaviour |
| `wallpaperFolder` | absolute path | see table above | scanned recursively |
| `paused` | `true`, `false` | `false` | legacy; not shown in the app. When true, automatic rotation does nothing; "Change now" still works. Saving Settings sets `false`. |
| `language` | `auto` or a locale code (`es`, `pt-BR`, ...) | `auto` | `auto` = Windows display language, falling back to `en` |
| `useLivelyLibrary` | `true`, `false` | `false` | also rotate video, GIF and picture items from Lively's own library, both parts of it: Gallery (`<WallpaperDir>\wallpapers\<id>`, keys `lively:<id>`) and My Wallpapers (`<WallpaperDir>\SaveData\wptmp\<id>`, keys `lively:my/<id>`), as entries in `played`; import folders WindowSeat made itself (`state.createdImports`) are skipped, so deleting a file from the wallpaper folder still removes it from the rotation; a library item with the same SHA-256 as a wallpaper-folder file, or as an earlier library item, is skipped (sizes are compared first, so only possible matches are hashed). Listed on the Wallpapers page, marked with a small line. Web, app, Unity, Godot, BizHawk, URL and stream items are never used. |

A missing or corrupt config means defaults; never crash on it. Unknown keys are kept.

### state.json

`played` (relative paths shown this cycle; used with one monitor or `screens: same`), `playedByMonitor` (map of Lively monitor number to its own played list; used only with `screens: different` and more than one monitor), `lastRotation` (ISO 8601 local time), `imports` (map of `"<relative path>|<size in bytes>"` to the Lively import folder used for it, created or reused), `createdImports` (import folders Windowseat itself caused; the only ones Uninstall deletes), `starterPack` (map of path relative to the wallpapers folder, e.g. `Starter pack\x.mp4`, to size in bytes, for every file Get-StarterPack.ps1 extracted, `credits.txt` included; Uninstall removes the default wallpapers folder only if every file in it matches this map), `welcomeDone` (`true` after the app's first-run welcome finishes; missing or not `true` shows the welcome again, including once for existing installs). Corrupt state means start fresh.

### Wallpapers

Any file in the wallpaper folder (recursively) with an extension Lively can play: `.mp4 .webm .mkv .mov .avi .wmv .gif .jpg .jpeg .png .webp .bmp`. Adding or removing files needs no other step; the engine rescans on every run.

**Starter pack:**
- one zip on a dedicated GitHub Release (tag `starter-pack-v1`), versioned separately from the app so app releases don't re-upload it;
- target **150 MB or less**: 1920x1080, H.264 (hardware-decoded on virtually every PC), 15-30 s loops;
- the zip contains the videos plus a `credits.txt` (title, author, source link, license for each);
- `packs/starter/pack.csv` is the source of truth; `tools/New-StarterPack.ps1` refuses to build if any row's license isn't CC0, public domain, or "own work".

**Finding more:** `docs/wallpaper-sites.md` and `docs/my-recommendations.md` are plain Markdown pages on GitHub and the single source for that content. The app renders the bundled copies on its Find more page. Links open in the browser only when clicked. They link to the sites; we never fetch from them.

### Scheduling

One scheduled task, `Windowseat`, for the current user. Action, verified windowless (VBScript is deprecated, do not use it):

```
conhost.exe --headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File "<install dir>\Rotate.ps1" -Auto
```

`Schedule.ps1` writes triggers that match `mode`. `Rotate.ps1 -Auto` then decides whether enough time has passed:

| mode | Triggers | Rotate when |
|---|---|---|
| `unlock` | sign-in (30 s delay) + session unlock | last rotation is at least 60 seconds ago |
| `daily` | sign-in + unlock + daily at 09:00 | last rotation was not today |
| `hours` | sign-in + unlock + repeating every `intervalHours` | last rotation is at least `intervalHours` ago |
| `signin` | sign-in only | always |
| `manual` | task disabled | never (only "Change now", which runs `Rotate.ps1` without `-Auto`) |

Battery conditions are off: the task must run on battery.

### Distribution

Three channels, all free, two packages built from the same `src/`. One difference: `tools/Build-Msix.ps1` removes MotionBGs, MoeWalls and Wikimedia Commons rows from the Store package's two wallpaper pages (age rating, Store policy 11.11.3); never add them back to the Store build:

| Channel | Package | Signed | How it installs |
|---|---|---|---|
| GitHub Releases | `Windowseat-Setup.exe` (Inno, per-user) | no (SmartScreen warns; SignPath later, optional) | Inno copies files, runs `Install.ps1 -Silent` |
| winget (`winget-pkgs`) | the same `.exe`, silent switches | no (winget doesn't require it) | same, silently: never downloads the starter pack |
| Microsoft Store | MSIX | by Microsoft, free, on submission | see below |

**Only app releases may be "Latest" on GitHub.** The website only links to the Microsoft Store and offers no setup file; `README.md` and its translations send people to the Releases page for `Windowseat-Setup.exe`. If any other release (such as a new starter pack) is marked "Latest", people see that one first and do not find the setup file. Create those releases with `gh release create ... --latest=false`, or untick **Set as the latest release**.

All channels end the same way: the app's first-run welcome asks for the mode and offers the starter pack, so the Inno wizard has no custom pages.

**MSIX is only a delivery vehicle; the runtime is the same as the Inno build.** Details are in [packaging/msix/README.md](packaging/msix/README.md).
- Manifest: `runFullTrust` only, minimum Windows 10 2004 (10.0.19041.0). `unvirtualizedResources` is not needed: PowerShell started through `conhost.exe --headless` runs outside the package, so writes to `%LOCALAPPDATA%` are real.
- For the same reason that PowerShell has no package identity; detect the package by path (`Test-WsRunningFromPackage`).
- The package's install path changes with every version, so nothing runs from it except the app's first start: `Install.ps1` copies the files to `%LOCALAPPDATA%\Programs\Windowseat\` and writes `package.json` (family name, version). The scheduled task points at that stable copy, as with Inno.
- `Rotate.ps1 -Auto`, when `package.json` exists: if the package is newer, refresh the copy by running `Install.ps1` from the package's install location (the installed copy would skip copying onto itself); if the package is gone (`Get-AppxPackage`), run `Uninstall.ps1 -Silent`. An MSIX uninstall can't run our code, so cleanup happens at the next sign-in or unlock.
- These package checks are skipped when `unins*.exe` is present, so test the MSIX without an Inno install on top.
- Lively must never run inside our package context (don't start it as a child of the packaged app).
- The entry point is a small launcher `.exe` (`Launcher.cs`), compiled at build time, never on the user's machine.
- Store only: an MSIX installed outside the Store needs a trusted signature, which costs money, so the MSIX is never offered as a download.

## Verified facts about Lively

Verified in December 2026 with Lively 2.2.1.0 (installer version, unless a line says Store) on Windows 11 Home, build 26300. Do not "fix" code that relies on these without re-verifying.

1. `Lively.exe setwp --file "<video file>"` copies the video into `<WallpaperDir>\SaveData\wptmp\<random>\` **every time**. Daily use once left 49 copies (333 MB). Always reuse an earlier import.
2. `setwp --file "<folder containing LivelyInfo.json>"` is **silently ignored** if the folder is outside Lively's library.
3. `setwp --file "<existing wptmp import folder>"` works and makes no new copy. To find an import, match the media file name **and** size inside `wptmp\*\`.
4. `WallpaperDir` is in `%LOCALAPPDATA%\Lively Wallpaper\Settings.json`.
5. `Lively.exe` always exits with code 0. To confirm a change, read `LivelyInfoPath` in `%LOCALAPPDATA%\Lively Wallpaper\WallpaperLayout.json`.
6. Lively restores its last wallpaper when it starts. Right after sign-in, wait about 20 s before `setwp`, but only if the Lively process started less than 60 s ago, so unlocks feel instant.
7. Without `--monitor`, `setwp` targets the primary screen. Monitor numbers match Lively's control panel (starting at 1).
8. Lively runs its own update check against GitHub (its log shows "AppUpdate status"). That's Lively, not us; mention it in privacy notes, don't try to block it.
9. `setwp --file "<WallpaperDir>\wallpapers\<id>"` (an item already in Lively's library) works and makes no copy (Store Lively 20262.8.1.0, 2026-12-18; Lively's wiki documents it). `LivelyInfo.json` `Type` is a number from Lively's `WallpaperType` enum: app 0, web 1, webaudio 2, url 3, bizhawk 4, unity 5, godot 6, video 7, gif 8, unityaudio 9, videostream 10, picture 11 (web 1 and video 7 seen in real files; the rest from Lively's source). Lively's window shows two lists: Gallery = `wallpapers\` (12 web samples by default, which is why web items are not used) and My Wallpapers = `SaveData\wptmp\` (what the user adds with +, and also WindowSeat's own imports); confirmed 2026-12-18 by the counts in Lively's window (12 and 3) against the folders on disk.
10. Microsoft Store Lively (20262.7.1.0) works with `setwp`, `WallpaperLayout.json`, `wptmp` reuse and `app --startup true`. Its data is under `%LOCALAPPDATA%\Packages\<family>\LocalCache\Local\Lively Wallpaper`, but Lively names and expects paths as `%LOCALAPPDATA%\Lively Wallpaper\...`; `Common.ps1` translates both ways.
11. `Lively.exe app --startup true|false` adds or removes Lively's own "Start with Windows" entry without editing `Settings.json`.
12. `setwp` while Lively is not running can hang, so start Lively first. A first import of a video needs a longer timeout than reusing one.
13. `WallpaperLayout.json` lists only screens that have a wallpaper. .NET's `Screen.AllScreens` reports DPI-scaled bounds, so match monitors by device name, never by bounds.

### Verified facts about Windows

1. Many laptops use **Modern Standby** (S0 low-power idle; no S3 sleep). There, waking logs `Kernel-Power` event 507, **not** `Power-Troubleshooter` event 1, and 507 also fires for background transitions. That's why rotation uses the **session unlock** trigger: every wake ends at the lock screen.
2. A logon trigger for **any user** requires admin to register. Per-user triggers (with `UserId`) don't.
3. `conhost.exe --headless powershell.exe ...` runs without any visible window.
4. `WScript.Shell` shortcuts are ANSI-only (Chinese characters break them), so shortcuts are written as an empty shortcut file and filled in through `Shell.Application`.
5. Explorer can drop a shortcut's hotkey when the `.lnk` is deleted and recreated. Don't rewrite an unchanged hotkey shortcut. To check a hotkey, try `RegisterHotKey`; the `.lnk` alone proves nothing.
6. Programs the app starts inherit its working directory and can keep the program folder from being removed. Shortcuts set none.
7. Dot-sourcing a script that has a `param()` block rebinds those names in the caller's scope.
8. Paths can arrive in 8.3 short form (GitHub runners' `%TEMP%`); normalise with `[IO.Path]::GetFullPath` before comparing or cutting them.
9. Antivirus heuristics: `powershell -EncodedCommand` was blocked, and an unsigned helper DLL doing COM property-store work was flagged by many engines. Use `-File`, and scan any native change on VirusTotal before release. This is why the taskbar still shows PowerShell's icon.
10. Smart App Control blocks the unsigned setup `.exe` with no "Run anyway" button.

### Not yet verified

- Windows 10 2004 to 21H2, and ARM64, with the Store package.
- Windows in S mode blocks `powershell.exe`, so WindowSeat can't run there.
- Lively's span and duplicate arrangements, a gap in the DISPLAY numbers, and library wallpapers on two monitors.
- 150% and 200% display scaling, high contrast by eye, and screen readers other than Narrator.
- Native-speaker review of the translations.

## How to verify your work

- Run `tests\run.ps1`; it must pass.
- For anything touching Lively or Task Scheduler, test on the real machine and read the result back (`windowseat.log`, `WallpaperLayout.json`, `schtasks /query /tn Windowseat /xml`). An exit code of 0 is not proof.
- Final checks for install-related work: run as a second, standard (non-admin) Windows account whose name has a space and a non-ASCII character, such as `José Test`.
