# AGENTS.md

Instructions for AI coding agents working on WindowSeat. Read this whole file before changing anything. `README.md` describes the product from the user's side; this file is the technical contract.

**Name:** users see **WindowSeat** (capital S) everywhere: app title, shortcuts, installer, Store, docs. Internal identifiers stay `Windowseat` because existing installs use them: the scheduled task, `%LOCALAPPDATA%\Windowseat`, `%LOCALAPPDATA%\Programs\Windowseat`, `windowseat.log`, file names, and the repo folder. Don't rename those.

## What we are building

A free, open-source Windows add-on for [Lively Wallpaper](https://github.com/rocksdanister/lively) that rotates live (video) wallpapers automatically. The **WindowSeat app** keeps everything in one place: the user's wallpapers (with a preview), settings, the pages that help users find more ("Best websites for wallpapers" and "My recommendations"), an optional starter pack of public-domain wallpapers, and About (credits, license, the author: Saad Agaria). It installs with no admin rights from the Microsoft Store, winget, or a GitHub download, and lets anyone, including non-technical people anywhere in the world, choose when wallpapers change and manage their own collection. The app only runs while it's open; the scheduled engine does the rotating.

Priorities, in order. When two conflict, the higher one wins:

1. **Local and safe.** No network access at runtime. No telemetry, no update checks, no accounts. Never needs admin.
2. **Easy for everyone.** A non-technical user who does not read English well must be able to install, configure, and uninstall it.
3. **Simple code.** The fewest moving parts that work. Boring, readable PowerShell.

## Hard rules

- **No network calls** in any runtime script. There are exactly two exceptions, and both happen only when the user asks for them:
  1. `Install.ps1` or the app's welcome screen may run `winget` to install Lively, after asking (a silent install counts as having asked, as today).
  2. **The starter pack zip** may be downloaded from this project's own GitHub Release, from the app's welcome screen or Wallpapers page (or `Install.ps1 -StarterPack`), only after the user ticks a box or clicks a button that shows its size. A silent install (winget, Store) never downloads it. Rules:
     - the only allowed URL is the one in `packs/starter/release.json`, `https` on `github.com`, plus GitHub's own download redirect host (`objects.githubusercontent.com` or `release-assets.githubusercontent.com`; verify which);
     - write to a `.part` file and accept it only if its SHA256 matches `release.json`; otherwise delete it;
     - extract only entries with allowed wallpaper extensions plus `credits.txt`, and reject any entry path containing `..` or a drive letter;
     - a failure shows a clear message and never stops the install.

  Opening a web page in the browser when the user clicks a link (the wallpaper pages, About) is fine; Windowseat itself fetches nothing. No update checks, no telemetry, no other downloads.
- **Zero cost.** Publishing and running WindowSeat must never need money: no paid service, certificate, subscription, or tool. Free routes only (Inno Setup, GitHub Actions on a public repo, winget-pkgs, a free individual Partner Center account, Microsoft's free signing of Store MSIX packages, SignPath Foundation later if it accepts us). If a step seems to need money, stop and report it.
- **No resident process.** No tray icon, no background service. The app runs only while its window is open; rotation is done by the scheduled task.
- **No admin.** Everything is per-user: files under `%LOCALAPPDATA%`, scheduled tasks for the current user only, never "Run with highest privileges". If something seems to need admin, stop and report it instead of working around it.
- **Windows PowerShell 5.1 only** (built into Windows). Do not use PowerShell 7 syntax (`??`, `?:`, `-Parallel`, `ForEach-Object -AsJob`, and so on). .NET Framework 4.8 types are fine: WPF loaded from a XAML string with `[Windows.Markup.XamlReader]` (the app), and WinForms. No `Add-Type` or other runtime compiling (it fails when `%TEMP%` has CJK characters). No third-party modules.
- **Save every `.ps1` as UTF-8 with BOM.** PowerShell 5.1 reads BOM-less files as the system ANSI code page, which corrupts non-English text. Read and write JSON with `-Encoding UTF8`.
- **Paths must work for everyone:** user names with spaces and non-ASCII characters (`C:\Users\José María`, `C:\Users\张伟`), other drive letters, and OneDrive. Always quote paths. Never hardcode `C:\`, a user name, or `C:\Wallpapers`. Use `$env:LOCALAPPDATA`, `$env:USERPROFILE`, and so on.
- **No user-facing text in code.** Every string a user can see comes from `locales/<lang>.json` through the shared `Get-Text` helper. Write English strings in simple, short sentences with no idioms, so they translate well.
- **Never delete user files.** The only things Windowseat may delete are files it created itself: its install folder, its config, state, and log, its scheduled task, its shortcuts, and Lively imports it recorded in `state.json`.
- **No wallpaper files (videos, GIFs) in git.** `.gitignore` blocks them. The owner keeps candidate videos in the git-ignored `free wallpapers/` folder; never commit, move, or rename it. The only wallpapers we distribute are in the starter pack zip on GitHub Releases.
- **Starter pack: public domain only.** Every file must be CC0, public domain, or a work the owner created. Never include Pixabay, Pexels, Mixkit, or similar "free to use" content published under their own licenses: they forbid redistributing files as-is ("standalone"), including as wallpapers. Pixabay content published **before January 9, 2019** is CC0 and allowed. Linking to any wallpaper's page is always fine; that's what the recommendation pages are for. Tests create any media they need under `$env:TEMP` and delete it afterwards.
- **Do not run `git commit` or `git push`.** Leave changes for the owner to review.
- **Do not touch the owner's prototype**: `C:\Wallpapers\RotateWallpaper.ps1`, `C:\Wallpapers\history.txt`, and the `LivelyDailyRotation` scheduled task. You may read them for reference. Only the migration task replaces them.

## Simplicity rules

- Before writing code, check whether it already exists in this repo, in PowerShell, or in Windows. Reuse first.
- No abstractions for single-use code, no speculative options, no frameworks.
- Mark deliberate simplifications with a `# ponytail:` comment naming the limit and the upgrade path.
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
  locales/
    en.json                     source strings; other languages use the same keys
  packs/
    starter/pack.csv            file, title, source_url, author, license, published, sha256 (no media)
    starter/release.json        url, sha256, size_bytes of the uploaded starter pack zip
  tools/
    New-StarterPack.ps1         maintainer tool: validates pack.csv against the local videos and builds the zip
  docs/
    wallpaper-sites.md          "Best websites for wallpapers"
    my-recommendations.md       "My recommendations": the owner's 49 favourites, linked to their pages
  assets/                       (Task 7) logo master, windowseat.ico, store/ PNGs; the only images allowed in git
  installer/
    windowseat.iss              Inno Setup script (wraps Install.ps1 / Uninstall.ps1)
  packaging/
    msix/                       (Tasks 10-11) AppxManifest.xml and the entry launcher for the Store package
    winget/                     (Task 13) winget-pkgs manifests
  tests/
    run.ps1                     runs every check in tests/; exits non-zero on failure
  LICENSE, NOTICE               Apache 2.0 and the attribution notice (Task 7; LICENSE is MIT until then)
  .github/workflows/release.yml builds Windowseat-Setup.exe (+ the Store package) + SHA256 on tag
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
| `order` | `shuffle`, `sequential` | `shuffle` | shuffle = random, no repeats until all are shown |
| `screens` | `same`, `different` | `same` | multi-monitor behaviour |
| `wallpaperFolder` | absolute path | see table above | scanned recursively |
| `paused` | `true`, `false` | `false` | legacy; not shown in the app. When true, automatic rotation does nothing; "Change now" still works. Saving Settings sets `false`. |
| `language` | `auto` or a locale code (`es`, `pt-BR`, ...) | `auto` | `auto` = Windows display language, falling back to `en` |

A missing or corrupt config means defaults; never crash on it. Unknown keys are kept.

### state.json

`played` (relative paths shown this cycle), `lastRotation` (ISO 8601 local time), `imports` (map of `"<relative path>|<size in bytes>"` to the Lively import folder used for it, created or reused), `createdImports` (import folders Windowseat itself caused; the only ones Uninstall deletes), `starterPack` (map of path relative to the wallpapers folder, e.g. `Starter pack\x.mp4`, to size in bytes, for every file Get-StarterPack.ps1 extracted, `credits.txt` included; Uninstall removes the default wallpapers folder only if every file in it matches this map), `welcomeDone` (`true` after the app's first-run welcome finishes; missing or not `true` shows the welcome again, including once for existing installs). Corrupt state means start fresh.

### Wallpapers

Any file in the wallpaper folder (recursively) with an extension Lively can play: `.mp4 .webm .mkv .mov .avi .wmv .gif .jpg .jpeg .png .webp .bmp`. Adding or removing files needs no other step; the engine rescans on every run.

**Starter pack:**
- one zip on a dedicated GitHub Release (tag `starter-pack-v1`), versioned separately from the app so app releases don't re-upload it;
- target **150 MB or less**: 1920x1080, H.264 (hardware-decoded on virtually every PC), 15-30 s loops;
- the zip contains the videos plus a `credits.txt` (title, author, source link, license for each);
- `packs/starter/pack.csv` is the source of truth; `tools/New-StarterPack.ps1` refuses to build if any row's license isn't CC0, public domain, or "own work".

**Finding more:** `docs/wallpaper-sites.md` and `docs/my-recommendations.md` are plain Markdown pages on GitHub and the single source for that content. Today Settings has a **Find more wallpapers** button that opens them in the browser; from Task 8 the app renders the bundled copies on its Find more page. Links open in the browser only when clicked. They link to the sites; we never fetch from them.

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

Three channels, all free, two packages built from the same `src/` by `release.yml`:

| Channel | Package | Signed | How it installs |
|---|---|---|---|
| GitHub Releases | `Windowseat-Setup.exe` (Inno, per-user) | no (SmartScreen warns; SignPath later, optional) | Inno copies files, runs `Install.ps1 -Silent` |
| winget (`winget-pkgs`) | the same `.exe`, silent switches | no (winget doesn't require it) | same, silently: never downloads the starter pack |
| Microsoft Store | MSIX | by Microsoft, free, on submission | see below |

All channels end the same way: the app's first-run welcome (Task 8) asks for the mode and offers the starter pack, so the Inno wizard has no custom pages.

**MSIX is only a delivery vehicle; the runtime is the same as the Inno build.** Tasks 10 (proof of concept) and 11 implement it, and Task 10 must confirm each point first:
- Manifest: `runFullTrust` and `unvirtualizedResources`, with `desktop6:FileSystemWriteVirtualization` and `RegistryWriteVirtualization` disabled, minimum Windows 10 2004 (10.0.19041.0). Without that, a packaged app's `%LOCALAPPDATA%` writes are redirected to a private folder that the scheduled task, Lively and Explorer can't see (the same issue as Store Lively).
- The package's install path changes with every version, so nothing runs from it except the app's first start: `Install.ps1` copies the files to `%LOCALAPPDATA%\Programs\Windowseat\` and writes `package.json` (family name, version). The scheduled task points at that stable copy, as with Inno.
- `Rotate.ps1 -Auto`, when `package.json` exists: if the package is newer, refresh the copy from the package's install location; if the package is gone (`Get-AppxPackage`), run `Uninstall.ps1 -Silent`. An MSIX uninstall can't run our code, so cleanup happens at the next sign-in or unlock.
- Lively must never run inside our package context (don't start it as a child of the packaged app).
- The entry point is a small launcher `.exe` (Microsoft's Package Support Framework launcher, or a tiny launcher compiled at build time in CI; never on the user's machine).
- Store only: an MSIX installed outside the Store needs a trusted signature, which costs money, so the MSIX is never offered as a download.

## Verified facts about Lively

Verified on the owner's machine in December 2026 with Lively 2.2.1.0 (installer version, not the Store version) on Windows 11 Home, build 26300. Do not "fix" code that relies on these without re-verifying.

1. `Lively.exe setwp --file "<video file>"` copies the video into `<WallpaperDir>\SaveData\wptmp\<random>\` **every time**. The owner ended up with 49 copies (333 MB). Always reuse an earlier import.
2. `setwp --file "<folder containing LivelyInfo.json>"` is **silently ignored** if the folder is outside Lively's library.
3. `setwp --file "<existing wptmp import folder>"` works and makes no new copy. To find an import, match the media file name **and** size inside `wptmp\*\`.
4. `WallpaperDir` is in `%LOCALAPPDATA%\Lively Wallpaper\Settings.json`.
5. `Lively.exe` always exits with code 0. To confirm a change, read `LivelyInfoPath` in `%LOCALAPPDATA%\Lively Wallpaper\WallpaperLayout.json`.
6. Lively restores its last wallpaper when it starts. Right after sign-in, wait about 20 s before `setwp`, but only if the Lively process started less than 60 s ago, so unlocks feel instant.
7. Without `--monitor`, `setwp` targets the primary screen. Monitor numbers match Lively's control panel (starting at 1).
8. Lively runs its own update check against GitHub (its log shows "AppUpdate status"). That's Lively, not us; mention it in privacy notes, don't try to block it.

### Verified facts about Windows

1. The owner's laptop uses **Modern Standby** (S0 low-power idle; no S3 sleep). Waking logs `Kernel-Power` event 507, **not** `Power-Troubleshooter` event 1, and 507 also fires for background transitions. That's why rotation uses the **session unlock** trigger: every wake ends at the lock screen.
2. A logon trigger for **any user** requires admin to register. Per-user triggers (with `UserId`) should not; verify this when implementing `Schedule.ps1`.
3. `conhost.exe --headless powershell.exe ...` runs without any visible window.

### Unknowns to verify (record findings in the Status log)

- The **Microsoft Store** version of Lively: where its executable and `Settings.json` live, and whether `setwp` works through it or needs Lively's command utility (`livelycu`). Many non-technical users install from the Store.
- Whether Lively must be running for `setwp` to work, and how it behaves on its very first run (welcome screen).
- How to make sure Lively starts with Windows without editing its `Settings.json` while it runs.
- Multi-monitor: enumerating screens and matching them to Lively's numbering.

## How to verify your work

- Run `tests\run.ps1`; it must pass.
- For anything touching Lively or Task Scheduler, test on the real machine and read the result back (`windowseat.log`, `WallpaperLayout.json`, `schtasks /query /tn Windowseat /xml`). An exit code of 0 is not proof.
- Final checks for install-related work: run as a second, standard (non-admin) Windows account whose name has a space and a non-ASCII character, such as `José Test`.

## The owner's prototype (reference only)

`C:\Wallpapers\RotateWallpaper.ps1` is the working prototype this project grew from. It contains the import-reuse logic, the 5-minute double-run guard, and the conditional startup wait. Read it; don't modify it.

## Status log

Each agent appends one entry when it finishes: date, task number, what was done, what was verified and how, new facts learned, and open questions. Keep entries short.

- 2026-12-12: Task 0 (planning). Repo folder, README, AGENTS, TASKS created. No code yet. Starter-pack licensing undecided (see TASKS.md, task 0).
- 2026-12-12: Decisions by the owner: Windows only; build on Lively (not Driftwall or our own player); default mode `unlock`. Measured on the owner's laptop after 44 h of uptime: Lively + Watchdog + mpv use about 380 MB of RAM (mpv is about 200 MB of that) and negligible CPU.
- 2026-12-12: Starter pack decision: no hosting. Opt-in download from motionbgs.com, verified against SHA256 in packs/starter/wallpapers.csv (47 wallpapers, 303 MB; Superman and the moewalls game art dropped as copyrighted characters). Asking motionbgs for permission is a task 0 item; keep the feature easy to disable (a single switch in Install.ps1 and the setup .exe) in case they object.
- 2026-12-13: Superseded the motionbgs download. The owner dropped motionbgs because of the uncertainty. Now the starter pack is public-domain only, shipped as a zip on GitHub Releases. motionbgs wallpapers became link-only (docs/my-recommendations.md, 49 entries, one moewalls link still TODO). The owner's candidates in `free wallpapers/` are 22 Pixabay videos (496 MB). Pixabay's license forbids standalone redistribution "as a ... video ... wallpaper", except CC0 content published before 2019-01-09. Confirmed CC0: Night Sky (6962, 2016-12-31) and DNA (6973, 2017-01-03). Likely CC0, need checking: Particle warp (6797), Car on road (11490), Digital network (12716). Confirmed not CC0: Jellyfish (26818, 2019), Ball rotating (43781, 2020), Moon (44335, 2020), and every higher ID. Added the MIT LICENSE (Saad Agaria) and a .gitignore for media.
- 2026-12-13: Task 1 (engine). Added `src/Common.ps1`, `src/Rotate.ps1`, `locales/en.json`, `tests/run.ps1`, `tests/Config.Check.ps1`, `tests/Rotate.Check.ps1`. Pure logic (`Test-RotationDue`, `Get-WallpaperFiles`, `Select-Wallpaper`) is in `Rotate.ps1`, whose main block skips when dot-sourced, so tests load it directly. Checks: tests pass under PS 5.1. Real runs on Lively 2.2.1.0: 4 runs from a `%TEMP%` folder named with `ë`, `ö`, and `张`, each confirmed through `WallpaperLayout.json`, and `wptmp` stayed at 49 folders. `-Auto` skipped within 5 min. A video never imported before made exactly one new `wptmp` folder; the engine found it, confirmed it, and recorded it in `state.imports`; the next run reused it. A missing folder logs an error and exits with code 1. New facts: when Lively has been running a while, a run takes about 2-5 s. A raw import shows up in `wptmp` and `WallpaperLayout.json` within about 4 s. `hours` mode allows 5 min of slack, because `lastRotation` is saved a few seconds after the trigger and the next trigger would otherwise be skipped. Open: `screens: different` and multi-monitor are not implemented; this laptop has one screen, so `setwp` without `--monitor` sets the primary screen only, and the engine logs that. Microsoft Store Lively paths are not covered (Task 3). Two runs at the same moment (for example "Change now" during a scheduled run) are not locked against each other; Task 2 should set the task's MultipleInstances to IgnoreNew.
- 2026-12-13: Task 2 (scheduling). Added `src/Schedule.ps1` (`Set-WindowseatSchedule`, `Remove-WindowseatSchedule`, and the pure `Get-WsScheduleXml`) and `tests/Schedule.Check.ps1`. The task XML is built as a string (RegistrationInfo → Principals → Settings → Triggers → Actions, matching the order Windows itself exports) and registered with `Register-ScheduledTask -Xml -Force`; `Get-WsScheduleXml` takes `-InstallDir` as a parameter (not the global `$WsInstallDir`) so it stays a pure, testable function. Every `LogonTrigger`/`SessionStateChangeTrigger` carries `<UserId>DOMAIN\user</UserId>`; `CalendarTrigger`/`TimeTrigger` do not take a `UserId` (it isn't a valid element there) but still run as the task's `Principal`, which does. `manual` mode registers with `<Settings><Enabled>false</Enabled></Settings>` rather than deleting the task. Verified non-elevated (`whoami /groups`-free check: `WindowsPrincipal.IsInRole(Administrator)` was `False` the whole time) on this machine: registered all five modes in turn and read each back with `schtasks /query /tn Windowseat /xml`, confirming the right triggers (`unlock`: logon 30s delay + unlock; `daily`: + CalendarTrigger at 09:00 daily; `hours`: + TimeTrigger with `<Interval>PT4H</Interval>` and no Duration, i.e. repeats forever; `signin`: logon only; `manual`: disabled). `Remove-WindowseatSchedule` deletes the task and is a no-op (no error) when it's already gone. Left the task registered in `unlock` mode, staged `src/*.ps1` and `locales/en.json` into `%LOCALAPPDATA%\Programs\Windowseat\` (Install.ps1 will overwrite this in Task 3) so the action's target exists, pointed `config.json.wallpaperFolder` at the real default wallpaper folder with 3 copies of already-imported videos, and ran it once with `Start-ScheduledTask`: `Last Result` 0, `windowseat.log` shows a confirmed rotation reusing an existing `wptmp` import (`wptmp` stayed at 49 folders), `WallpaperLayout.json`'s `LivelyInfoPath` matched. New fact: dot-sourcing a script that has its own `param()` block (like `Rotate.ps1` or `Schedule.ps1`) always rebinds those parameter names in the *caller's* scope, even with no arguments, overwriting any same-named variable the caller already set (e.g. a caller's own `$Mode`). Direct invocation (`& Schedule.ps1 -Mode ...`) or calling the exported functions (`Set-WindowseatSchedule -Mode ...`) right after dot-sourcing, without reusing the bare `$Mode` name afterwards, avoids it; Task 3's `Install.ps1` should keep its own mode value in a differently-named variable (or re-read it from `$config.mode`) if it dot-sources `Schedule.ps1`. Open: did not test the real lock/unlock flow (needs the owner at the keyboard, 5+ minutes); the task is left in `unlock` mode, staged, and pointed at real wallpapers specifically so that check is ready to do by hand.
- 2026-12-13: Task 3 (install/uninstall). Added `src/Install.ps1`, `src/Uninstall.ps1`, `tests/Install.Check.ps1`, `tests/Lively.Check.ps1`; Store-aware `Find-LivelyInstall`/`Find-Lively`, `ConvertFrom/To-LivelyPath`, `Start-Lively`, `Show-WsMessage` in `Common.ps1`; `Rotate.ps1` records `state.createdImports`. Deliberate deviation: Uninstall deletes only `createdImports`, not every `state.imports` entry, because reused imports may predate Windowseat (the owner's 49, or Task 9's pre-fill); it also skips the import on screen so the desktop doesn't go blank. Verified non-elevated on this machine: uninstalled Task 2's staged copy; fresh `Install.ps1 -Silent -Mode daily` (files, config, daily triggers, 3 shortcuts read back, confirmed rotation); pointed config at `%TEMP%\Tëst Wällpapers 张` with 3 videos (one padded by 1 KB to force a new import), ran the real "Change wallpaper now" .lnk: confirmed, wptmp 49→50, recorded in `createdImports`; `Install.ps1 -Mode unlock` again kept folder, order and state and switched triggers; `Uninstall.ps1 -Silent` removed task, Start menu folder, program folder, config/state/log and the created import (wptmp back to 49), kept reused imports, user videos, the temp folder, Lively and its Run value, and `LivelyDailyRotation`. The starter-pack rule was tested with a fake `%LOCALAPPDATA%` (untouched pack: folder removed; user file added, edited file, or no `starterPack` record: folder kept). Left installed in `unlock` mode on the default folder (3 videos). New facts: (1) `WScript.Shell` shortcuts are ANSI-only: a target with `张` throws, CJK arguments silently become `??`, a CJK .lnk name can't be saved. (2) `Add-Type` fails when `%TEMP%` contains CJK characters (csc can't write its output), so no C# either; shortcuts are written as an empty MS-SHLLINK header and filled in through `Shell.Application` (Unicode), verified with a CJK `%TEMP%`. (3) `Lively.exe app --startup true|false` adds/removes the per-user Run value `Lively` (Lively's own "Start with Windows" code, `WindowsStartup.TrySetStartup`) without changing Settings.json; Install calls it unless Settings.json has `Startup: false`. (4) winget's `rocksdanister.LivelyWallpaper` is the same Inno installer from GitHub (per-user) but declares dependencies on VCRedist x64 and WebView2, which install machine-wide: on a PC missing them winget may show a UAC prompt (not tested; Lively wasn't uninstalled). (5) Microsoft Store Lively, from its author (wiki "Command Line Controls", issues #1691 and #1872), not tested here: package `12030rocksdanister.LivelyWallpaper_97hta09mmv6hy`; exe `C:\Program Files\WindowsApps\<package>\Build\Lively.exe` (found via `Get-AppxPackage`; `setwp` through it works for a user in #1872, `livelycu` is only a convenience copy); data `%LOCALAPPDATA%\Packages\<family>\LocalCache\Local\Lively Wallpaper`, but Lively names and expects paths as `%LOCALAPPDATA%\Lively Wallpaper\...`, so Common.ps1 translates both ways. Open: real Store test (setwp, the Store exe reading files under `%LOCALAPPDATA%\Windowseat`, `app --startup` for its startup task, `shell:AppsFolder` launch); first-run behaviour of a freshly winget-installed Lively; non-silent message boxes and the winget/no-winget branches not run; Ctrl+Alt+W hotkey not pressed (stored as 0x0657). For Task 4: call `Set-WsShortcuts` (dot-source Install.ps1) when the wallpaper folder changes. For Task 6: Get-StarterPack.ps1 must write `state.starterPack`. For Task 7: Uninstall.ps1 deletes the program folder itself; check that this doesn't upset Inno's uninstaller running from it.
- 2026-12-13: Task 4 (settings window). Added `src/Settings.ps1` and new keys in `locales/en.json` (including `_language`, used by the language dropdown and, going forward, by every translation per Task 5's own plan). One WinForms window, built from a single `FlowLayoutPanel` (`$outer`, `Dock=Fill`, `FlowDirection=TopDown`) as the Form's only child, with each section (mode, order, screens, folder) a `GroupBox` containing its own `Dock=Fill` `TableLayoutPanel`; everything else (checkbox, language row, buttons, links) is a direct flow child. Dot-sources `Common.ps1`, `Schedule.ps1` (for `Set-WindowseatSchedule`), `Rotate.ps1` (for `Get-WallpaperFiles` only) and `Install.ps1` (for `Set-WsShortcuts` only); all four already guard their main block behind `if ($MyInvocation.InvocationName -eq '.') { return }`, so dot-sourcing them here is side-effect-free. New fact: a `Form.AutoSize=$true` with several Dock=Top/Bottom/Fill siblings (banner/content/links/buttons) under-measures its own size — rows added after a `Dock=Fill` content panel silently never appeared on screen even though they were genuinely in the `Controls` collection (confirmed by logging `RowCount`/`Controls.Count`), and switching the content panel to `Dock=Top` fixed the height but then broke the width (every string got ellipsis-truncated). The fix: give the Form exactly one child, a top-down `FlowLayoutPanel` with `AutoSize=$true`, Dock=Fill — the same single-Dock=Fill-child-of-an-AutoSize-container pattern already used successfully inside each `GroupBox`. Verified on this machine (real install, real config/task, Lively 2.2.1.0 running): launched `Settings.ps1` directly (not through conhost) via `Start-Process` + `Get-Process -MainWindowTitle`/`SetForegroundWindow` since Computer Use has no window picker; screenshotted and saved `docs/settings.png`. Changed every setting (mode → daily with the hours box correctly shown only for "Every few hours" and hiding again, order → sequential, Pause checked) and clicked Save: `config.json` and `schtasks /query /tn Windowseat /xml` both updated correctly (CalendarTrigger appeared for daily), the "Saved" message box appeared, then restored unlock/shuffle/unpaused and confirmed the task XML went back to just Logon+SessionUnlock triggers. "Change wallpaper now" rotated for real (confirmed in the log, reused an existing `wptmp` import, no new copy). "Choose another folder" opens `FolderBrowserDialog` pre-selected at the current folder; Cancel leaves it unchanged (didn't complete a full folder swap — the classic Browse-For-Folder tree has no path box, tedious to drive by coordinates — so Task 5/8 or the owner should click through it by hand once). "Open log" opens `windowseat.log` in Notepad; "About" shows "Windowseat development build" (no `VERSION` file exists yet; falls back to `aboutDevBuild`, real version lands in Task 7) with a Yes/No to open the GitHub page, both answers checked. Simulated "Lively not installed" by renaming Lively's real `Settings.json` aside: the banner ("Lively Wallpaper is not installed...", with a "Get Lively Wallpaper" button) appeared above everything else and the rest of the window still worked; restored the file immediately after. Built and tested one temporary dummy locale with very long strings (window grows to fit, nothing clipped or overlapping) and one RTL Arabic locale (`RightToLeft`/`RightToLeftLayout` mirror the whole window: title and close button swap sides, radios and labels right-align, button order reverses) — both deleted afterward, and `config.language` reset to `auto`. Did not change real display scaling to 150% (editing the owner's live desktop DPI felt too disruptive for an automated pass since Windows may prompt to sign out); `AutoScaleMode=Dpi` plus the all-AutoSize/no-fixed-pixel layout is the same mechanism that absorbed the dummy locale's much longer strings, but a real 150%-scaling check is still open for the owner to do by hand. Also open: a second, real non-English/RTL translation once Task 5 exists; the "About" version once Task 7 defines one.
- 2026-12-13: Task 5 (translations). Reviewed `locales/en.json` (plainer wording: "Every time I return to my computer", "Never (I change it myself)", "...at the next planned time"; added `_comment` notes for context-dependent strings; no keys renamed; README table updated to match). Added 12 machine translations (`es pt-BR fr de ru zh-Hans ja ko hi ar id tr`), each with `_language` and `_review: "machine-translated, needs native review"`, and `docs/README.<code>.md` for each (user sections only), with a language list at the top of `README.md`. `Get-Text` now uses `Get-WsLocaleCodes` in `Common.ps1`: `es-MX`->`es`, `zh-CN/SG/Hans`->`zh-Hans`, `pt-*`->`pt-BR`, then `en`. New `tests/Locales.Check.ps1`: strict UTF-8 JSON, exact key set vs en.json (ignoring `_` keys), same `{n}` placeholders and line breaks, shortcut names match the settings title/button and appear inside `installDone`/`livelyManual`, no characters illegal in file names, fallback chain. `tests\run.ps1` passes. Screenshots of Settings.ps1 in ar (RTL, mirrored correctly), ja, de and hi: nothing clipped; taken against a fake `%LOCALAPPDATA%` (so the real config was untouched), which means the "Lively not installed" banner is showing, the worst case for width. Not verified: real shortcut files with CJK/Arabic/Hindi names (Task 3 found `WScript.Shell` ANSI limits; `Set-WsShortcuts` uses `Shell.Application` but a localized .lnk name was not tested), 150% display scaling, and any native-speaker review. The README translations mention the "Find more wallpapers" and "Download starter wallpapers" buttons, and a starter-pack installer checkbox, which are not built yet (later tasks); their wording is not in `locales/` yet, so those later tasks must reuse the README wording or update both.
- 2026-12-14: Unlock mode debounce: `Test-RotationDue` uses a 60 s minimum since last rotation (was 5 min; brief 0-min experiment). Dedupes logon + unlock at session start; every real return after ~1 min still rotates. Tests updated; `tests\run.ps1` passes.
- 2026-12-14: Starter pack progress UI. Get-StarterPack.ps1 now runs download work inside the form's Shown handler with ShowDialog so the message pump repaints the bar; table layout replaces manual progress bar coordinates. Settings launches Get-StarterPack via conhost --headless (like other shortcuts) instead of powershell -WindowStyle Hidden. Verified: tests\run.ps1 passes.
- 2026-12-14: Starter pack download button visibility. `Test-StarterPackComplete` in Common.ps1 (pack.csv + credits.txt on disk under Starter pack); Settings hides the button when complete and shows it again if files are missing or the user picks another folder; Install.ps1 now ships pack.csv beside release.json. tests\run.ps1 passes.
- 2026-12-14: Task 6 (starter pack, find-more pages). The starter pack is 5 CC0 videos from freenaturestock.com (its license page says Creative Commons Zero, commercial use allowed). The Pixabay and Pexels candidates became link-only: `docs/my-recommendations.md` now has 82 rows (22 Pixabay + 10 Pexels added, sorted). Added `packs/starter/pack.csv`, `release.json`, `tools/New-StarterPack.ps1` (`-UpdateHashes`, `-Reencode`), `src/Get-StarterPack.ps1`, `tests/StarterPack.Check.ps1`, `docs/wallpaper-sites.md` (7 sites), 11 new strings in `locales/*.json` (machine-translated like the rest), and in Settings.ps1 a "Download starter wallpapers (N MB)" button and a "Find more wallpapers" menu. 4 of the 5 source videos were 4K (352 MB in total); with the owner's OK I installed ffmpeg per-user (winget `Gyan.FFmpeg`) and re-encoded them to 1080p H.264 (CRF 23, no audio) in a temp folder, so the zip is 114.7 MB (SHA256 in release.json); originals untouched. Verified: tests pass; the real zip passes the hash and size check and extracts to the expected 6 files; `Get-StarterPack.ps1` against the not-yet-uploaded release fails cleanly (HTTP 404 logged, message box, nothing written, exit 1); Settings.ps1 starts. NOT verified: a real download (release not uploaded yet), the progress window and the new Settings buttons by eye, 150% scaling. Design notes: redirects are followed by hand so every hop is checked against the host list; the progress window lives in Get-StarterPack.ps1, so Settings runs it as a separate process; `state.starterPack` keys are `Starter pack\<file>`; files already in the folder are never overwritten (and not recorded). The `published` column in pack.csv is empty (the site shows no dates). The built zip is `free wallpapers\windowseat-starter-pack.zip` (git-ignored); upload it as release `starter-pack-v1` with exactly that name. Open for Task 7: the setup .exe checkbox must call `Install.ps1 -StarterPack`; the README translations still describe the buttons in their own words.
- 2026-12-14: Removed Settings "Pause automatic changes" checkbox; use **Never (I change it myself)** instead. Save sets `paused=false`; `Rotate.ps1` still honors legacy `paused:true` in config. Dropped `pauseCheckbox` from all locales; README notes temporary-off workflow. Verified: `tests\run.ps1` passes.
- 2026-12-14: Planning after Task 6 (owner decisions, docs only, no code). (1) Display name **WindowSeat**; internal names stay `Windowseat`. (2) A WindowSeat app (WPF from XAML, no `Add-Type`) replaces Settings.ps1: Wallpapers with preview and "Set as wallpaper now" (`Rotate.ps1 -File`), Settings, Find more (renders the bundled docs), About (author, credits, NOTICE/LICENSE). No tray icon. (3) A first-run welcome in the app asks for the mode and offers the starter pack for every channel. This supersedes Task 6's note that the setup .exe checkbox calls `Install.ps1 -StarterPack`: the Inno wizard has no custom pages. (4) Distribution on GitHub, winget and the Microsoft Store, at zero cost (new hard rule). The Store gets an MSIX, signed free by Microsoft, used only as a delivery vehicle (see "Distribution"). GitHub and winget get the unsigned Inno .exe. SignPath Foundation is optional and later; it is not a gate, because it favours established projects. (5) License moves from MIT to Apache 2.0 with a NOTICE crediting Saad Agaria (Task 7). (6) The owner makes the logo. TASKS.md was renumbered: 7 license/name/logo, 8 app, 9 setup .exe + CI, 10 MSIX proof of concept, 11 Store package, 12 review, 13 release (GitHub, winget, Store), 14 migration. README.md describes the app and the three install channels. The translated docs/README.*.md files are not updated yet (Task 7 for the name and license, Task 8 for the app).- 2026-12-14: Task 7 (license, name, logo). LICENSE is now the unmodified Apache License 2.0 (fetched from apache.org); NOTICE added (repo URL from `git remote get-url origin`); README.md and the 12 `docs/README.<code>.md` license lines say Apache 2.0. Every user-visible `Windowseat` became `WindowSeat` in all 13 `locales/*.json`, README.md and `docs/*.md` (`Windowseat-Setup.exe` file name kept). `Install.ps1`: Start menu folder is `WindowSeat`; `Set-WsShortcuts` renames an older `Windowseat` folder through a temporary name; copies `assets\windowseat.ico` to the install dir; the settings and Change-now shortcuts use it as icon (`SetIconLocation`). New `tools/New-Icons.ps1` builds `assets/windowseat.ico` (16, 20, 24, 32, 40, 48, 64, 256 px PNG images in a hand-written ICO container) and `assets/store/logo-WxH.png` (44, 50, 71, 150, 310x150, 310, 300) from `assets/logo.png` (1024 px; SVG not supported). Verified: `tests\run.ps1` passes; ran Install.ps1 over the real install: folder was renamed to `WindowSeat` (listed from the parent folder), 3 shortcuts present, icons extracted from the .lnk files show the logo, task XML byte-identical to before, config.json content unchanged. New facts: PowerShell `-ne` and `Select-String` are case-insensitive (use `-cne` and `-CaseSensitive` for case checks); `Get-Item` echoes the requested spelling of a path, so list the parent to see the real on-disk case. Open: the master logo has an opaque orange background, so the Store PNGs are not transparent; the 310x150 tile is the square logo centred on a transparent canvas. The localized READMEs still call the product Windowseat-Setup.exe and describe the pre-app flow (Task 8).
- 2026-12-14: Task 8 (WindowSeat app). Added `src/App.ps1` (WPF from a XAML string, left nav, Wallpapers with muted `MediaElement`/`Image` preview, Settings with in-window Save confirmation, Find more rendering bundled `wallpaper-sites.md`/`my-recommendations.md`, About with NOTICE/LICENSE/credits, first-run welcome with mode + starter-pack checkbox and optional winget Lively install). Deleted `src/Settings.ps1`. `Rotate.ps1 -File` plus `Get-WallpaperRelativePath` and `tests/Rotate.Check.ps1` cases. `Install.ps1`: Start menu **WindowSeat** opens `App.ps1`, ships docs/NOTICE/LICENSE, `Install-WsLively`/`Initialize-WsLively` shared with welcome; `Uninstall.ps1` removes the `WindowSeat` Start menu folder. Mutex for single instance; RTL for ar/he/fa/ur. Thirty new locale keys in all 13 languages; `shortcutSettings` is `WindowSeat` everywhere; 12 `docs/README.<code>.md` updated. Screenshots: `docs/app-*.png`. Verified: `tests\run.ps1` passes; silent `Install.ps1` over the real install (shortcut args point at installed `App.ps1`, 5 starter-pack wallpapers); welcome on a fake `%LOCALAPPDATA%` with starter pack ticked (404 message, then Wallpapers) and unticked (`welcomeDone`, no download log line); Save in Settings switched task to daily+CalendarTrigger then back to unlock; second launch exit 0 with one window; **Set as wallpaper now** on `freenaturestock-red-sunset.mp4` reused `wptmp\3zpo5xzj.jm5`, `WallpaperLayout.json` matched, wptmp stayed at 8; preview ~568 MB working set with video, no `WindowSeat` process after close; ar/ja/de screenshots (ar RTL). Lively-missing banner captured with `Settings.json` renamed aside and restored. Starter pack on this machine: local zip unpacked like a real download (hash in `release.json`). Open: 150% DPI by hand; Lively-missing + winget branch not driven end-to-end; upload `starter-pack-v1` so welcome download succeeds; fake welcome test briefly repointed the `Windowseat` task at a temp `Rotate.ps1` until `Schedule.ps1 -Mode unlock` was run again.
