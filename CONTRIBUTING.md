# Contributing to WindowSeat

Thank you for helping. You do not need to be a programmer: translations, wallpaper suggestions and bug reports are all very welcome.

Everyone participating is expected to follow our [Code of Conduct](CODE_OF_CONDUCT.md).

Questions, tips, and ideas belong in [GitHub Discussions](https://github.com/c-o-d-e-r-s-a/windowseat/discussions). Not sure it is a bug? Ask there first; use an issue when you are ready to report steps and a log.

## Translate WindowSeat (the easiest way to help)

WindowSeat speaks 13 languages today, and most of them are machine-translated and need a native speaker to check them. If your language is missing or the wording sounds odd, you can fix it.

**Improve an existing language**
1. Open `locales/<code>.json` (for example `locales/de.json`).
2. Fix the text. Keep the `{0}`-style placeholders and the `\n` line breaks exactly as they are. Do not translate the names **WindowSeat** or **Lively Wallpaper**.
3. If you are a native speaker and you checked the whole file, change `"_review"` to say so (for example `"reviewed by <your name>"`), or delete the line.

**Add a new language**
1. Copy `locales/en.json` to `locales/<code>.json`. Use the Windows language code, such as `nl`, `pl` or `pt-BR`.
2. Set `_language` to the language's name **in that language** (for example `"Nederlands"`). The Settings language list shows this.
3. Translate every value. Keys that start with `_` are notes for you, not text for users. Write `"_review": "needs native review"` if you are not sure.
4. Run `tests\run.ps1`. The check `Locales.Check.ps1` makes sure your file has exactly the same keys and placeholders as `en.json`, is valid UTF-8, and keeps the shortcut names usable as Windows file names.
5. Open a pull request. The maintainer adds the language to the Store package list (`packaging/msix/AppxManifest.xml`).

Translating `docs/README.<code>.md` too is nice, but optional.

Short, simple sentences translate best. If an English sentence is unclear, tell us in an issue: we will simplify it.

## Suggest wallpapers

- **Starter pack** (the free wallpapers that come with WindowSeat): open an issue with a link to the video's page and **proof of its license**. It must be CC0, public domain, or your own work. "Free to use" licenses (Pixabay, Pexels, Mixkit and similar) are **not** enough, because they forbid giving the files away again. **Please do not attach video files to issues or pull requests.** The maintainer adds accepted videos with `tools\New-StarterPack.ps1`.
- **Best websites for wallpapers:** edit [`docs/wallpaper-sites.md`](docs/wallpaper-sites.md) in a pull request. Say why the site is safe and what its license rules are.
- **My recommendations:** these are the owner's personal picks, so please suggest them in an issue instead.

## Report a bug

Open an issue with the **Bug report** template and include:

- your Windows version (press Win + R, type `winver`);
- your Lively Wallpaper version (Lively → About), and whether it is the Store version or the installer version;
- what you did, what you expected, and what happened;
- your log file: in WindowSeat, go to **About → Open log**, or open `%LOCALAPPDATA%\Windowseat\windowseat.log`. Look through it first and remove anything you do not want to share.

For a security problem, do **not** open an issue. Read [SECURITY.md](SECURITY.md).

## Work on the code

1. Clone the repository.
2. Run `tools\Build-WsCaption.ps1` once. It builds `src\WsCaption.dll`, the small helper for the window title bar. It is not stored in git, because it is a build output.
3. Run `tests\run.ps1`. Every check must pass.

You need Windows 10 or 11 and the built-in Windows PowerShell 5.1. Nothing else.

### What matters most

These come first, in this order. When two conflict, the higher one wins.

1. **Local and safe.** No network access while WindowSeat runs. No telemetry, no accounts, no update checks. Never needs administrator rights.
2. **Easy for everyone.** Someone who does not read English well must be able to install, set up and remove it.
3. **Simple code.** The fewest moving parts that work. Boring, readable PowerShell.

### Hard rules in plain words

- **Windows PowerShell 5.1 only.** No PowerShell 7 syntax, no `Add-Type` or runtime compiling, no extra modules. Save every `.ps1` as UTF-8 **with BOM**.
- **No admin.** Everything is per user. If something seems to need admin, stop and ask.
- **No network calls** in the scripts, except the two cases in [AGENTS.md](AGENTS.md) (installing Lively with winget, and the starter pack download), both only after the user agrees.
- **No user-facing text in code.** Every text a user can see comes from `locales/` through `Get-Text`.
- **Never delete user files.** WindowSeat may delete only what it created itself.
- **No wallpaper files in git.** Videos and images (apart from the logo, store images and screenshots) are blocked by `.gitignore`.
- **Zero cost.** Nothing in the project may need a paid service, certificate or subscription.
- Paths must work with spaces, accents and non-Latin characters in user names, other drives, and OneDrive.

The full technical rules, file layout and verified facts about Lively are in [AGENTS.md](AGENTS.md). Please read it before changing code. Non-trivial logic needs one runnable check in `tests/` (a plain assert script, not Pester).

### Pull request checklist

The pull request template asks for the same things:

- [ ] `tests\run.ps1` passes.
- [ ] I tried the change on a real Windows machine (for anything that touches Lively, the scheduled task or the app window), and the description says what I did and what I saw.
- [ ] No new network access, no admin, no hard-coded paths or user names.
- [ ] New user-visible text is in `locales/en.json`, and every other locale has the same keys.
- [ ] No wallpaper videos or other large binaries are included.

### AI-assisted contributions

AI-assisted contributions are welcome if **you** have read, run and verified them. You are responsible for what you submit, as with any pull request.

## License

WindowSeat is released under the [Apache License 2.0](LICENSE). By sending a pull request you agree that your contribution is licensed under the same terms, as described in section 5 of that license ("Submission of Contributions").
