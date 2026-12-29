# WindowSeat

**A new view every time.**

English · [Español](docs/README.es.md) · [Português (Brasil)](docs/README.pt-BR.md) · [Français](docs/README.fr.md) · [Deutsch](docs/README.de.md) · [Русский](docs/README.ru.md) · [简体中文](docs/README.zh-Hans.md) · [日本語](docs/README.ja.md) · [한국어](docs/README.ko.md) · [हिन्दी](docs/README.hi.md) · [العربية](docs/README.ar.md) · [Bahasa Indonesia](docs/README.id.md) · [Türkçe](docs/README.tr.md)

WindowSeat gives your Windows desktop a moving wallpaper (a short, looping video, like a train passing at sunset or snow falling on a lake) and changes it for you automatically. Every wallpaper is shown once before any repeats.

> **Status: development complete.** Version 1 is available in the [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J) and on the [Releases page](../../releases). The winget version is waiting for review.

---

## What you need

- A computer with **Windows 10 or Windows 11**
- An internet connection **only while you install it**. After that, everything works offline.

WindowSeat uses the free app [Lively Wallpaper](https://github.com/rocksdanister/lively) to play the videos. If you don't have it, WindowSeat opens its page in the [Microsoft Store](https://apps.microsoft.com/detail/9ntm2qc6qws7) so you can install it.

## Install

Pick one way. All three are free and give you the same app.

- **Microsoft Store** (easiest): open WindowSeat in the [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J) and click **Get**.
- **winget**: open Terminal and type `winget install SaadAgaria.WindowSeat`. *(Waiting for review. Not available yet.)*
- **Download**: get **`Windowseat-Setup.exe`** from the [Releases page](../../releases) and double-click it.
  - If Windows says *"Windows protected your PC"*, click **More info**, then **Run anyway**. This message appears for new apps that are not yet widely known. You can read every line of WindowSeat's code on this page.
  - If Windows says *"An Application Control policy has blocked this file"* (Smart App Control is on), there is no **Run anyway** button. Install WindowSeat from the Microsoft Store instead.

You do not need an administrator password.

The first time you open WindowSeat, a welcome screen asks two things:

1. **When should your wallpaper change?**
2. **Download the starter wallpaper pack?** It's a free collection of public-domain wallpapers (the size is shown next to the box). The box is not ticked at first: tick it if you want these wallpapers. You can also download them later. If you only want to use your own videos, leave it empty.

Click **Start**, and your first wallpaper appears.

### Verify your download

Each release also has a file called `SHA256SUMS.txt`. It holds the fingerprint of the real `Windowseat-Setup.exe`. To check your download, open **PowerShell** in the folder with the file and run:

```powershell
(Get-FileHash .\Windowseat-Setup.exe -Algorithm SHA256).Hash
```

The result must match the fingerprint in `SHA256SUMS.txt` (capital or small letters do not matter). If it does not match, delete the file and download it again from the [Releases page](../../releases).

## The WindowSeat app

Open **WindowSeat** from the Start menu. Everything is in one place:

- **Wallpapers**: see every wallpaper in your folder, preview it, and set the one you like right now.
- **Settings**: choose when wallpapers change, in what order, what happens on several screens, the language, and light or dark.
- **Find more wallpapers**: good websites and my own recommendations.
- **About**: version, credits, and license.

You don't need to keep the app open. Wallpapers keep changing after you close it.

## Choose when it changes

In the app, go to **Settings** and pick one:

| Option | What happens |
|---|---|
| **When I wake or unlock my computer** *(default)* | A new wallpaper when you turn on, wake, or unlock your computer |
| **Once a day** | One new wallpaper per day |
| **Every few hours** | You choose how many hours |
| **Only when I start my computer** | A new wallpaper only after you sign in |
| **Never (I change it myself)** | Use **Change wallpaper now** whenever you like |

To stop automatic changes for a while, pick **Never (I change it myself)**. When you want them back, choose your usual option and click **Save**.

If you just signed in, WindowSeat waits for Lively Wallpaper to finish starting before it changes the wallpaper. The first change after sign-in may take a little while.

## Add or remove wallpapers

- **Add your own:** click **Open my wallpapers folder** in the app and drop videos, GIFs or pictures (`.mp4`, `.webm`, `.gif`, `.jpg`, `.png` and more) into it. WindowSeat picks them up automatically.
- **Use wallpapers you saved in Lively:** in **Settings**, tick **Also use wallpapers from Lively's library**. The videos, GIFs and pictures in Lively's library (the Gallery and My Wallpapers lists) join the rotation. Wallpapers WindowSeat itself added to Lively are not counted twice. Web wallpapers and programs are not used. They are listed on the Wallpapers page too, marked *From Lively's library*. If a video in Lively's library is the same file as one in your wallpapers folder, it is listed only once.
- **Remove one:** delete it from that folder.
- **Remove all the starter wallpapers:** delete the **Starter pack** folder.
- **Get the starter wallpapers later:** click **Download starter wallpapers** on the app's Wallpapers page.

## Find more wallpapers

Open **Find more wallpapers** in the app, or open these pages:

- [Best websites for wallpapers](docs/wallpaper-sites.md): good places to download live wallpapers, and how to stay safe while doing it.
- [My recommendations](docs/my-recommendations.md): my favourite live wallpapers, each linked to the page where you can download it.

Download a video, then drop it into your wallpapers folder. That's it.

## Change it right now

- Click **Change wallpaper now** in the app or in the Start menu, or
- press **Ctrl + Alt + W**.

## Accessibility

- You can use all of WindowSeat with the keyboard.
- It works with Windows Narrator and other screen readers. It was tested with Narrator only.
- It follows Windows high contrast and supports right-to-left languages. Arabic is the one that was tested.
- It has 13 languages.
- The video preview is only for looking. You can do everything it shows from the list and the buttons.
- Press **Ctrl + Alt + W** from anywhere to change the wallpaper.

## Uninstall

Open Windows **Settings → Apps → Installed apps**, find **WindowSeat**, and click **Uninstall**. WindowSeat removes everything it added. Lively Wallpaper stays installed; you can remove it the same way if you want to.

## Your privacy

- WindowSeat **never connects to the internet on its own**. It has no accounts, no ads, no tracking, and no update checks.
- It goes online in only one case, and only if you agree: to download the starter wallpaper pack from this project's GitHub page.
- Clicking **Get Lively Wallpaper** opens Lively's Microsoft Store page in your browser. WindowSeat does not install Lively for you.
- The starter pack is checked against a fingerprint (SHA256) before it's unpacked. If it doesn't match exactly, it's deleted, so you only ever get the files we published.
- Your wallpapers and settings stay on your computer.
- It runs only as your user account, never as administrator.
- Found a security problem? Please read [SECURITY.md](SECURITY.md) and report it privately.
- If you install from the Microsoft Store or winget, they may update WindowSeat for you. That's the Store or winget, not WindowSeat.
- Lively Wallpaper is a separate app with its own update check. See [Lively's page](https://github.com/rocksdanister/lively) for details.

## Questions

**Does it slow down my computer or drain my battery?**
Lively pauses the video when a game or full-screen app is open, and you can make it pause on battery in Lively's settings. WindowSeat itself only runs for about a second when it changes the wallpaper. The app only runs while you have it open.

**I have two screens. What happens?**
You can show the same wallpaper on every screen, or a different one on each (in Settings).

**Can I use my own photos?**
Yes. Pictures and GIFs work too, as long as Lively can play them.

## Contributing

Translations, wallpaper suggestions, and bug reports are welcome.

- [CONTRIBUTING.md](CONTRIBUTING.md) — how to help (translations, starter pack, pull requests).
- [GitHub Discussions](https://github.com/c-o-d-e-r-s-a/windowseat/discussions) — questions, tips, and ideas. Not sure it is a bug? Start here.
- [Code of Conduct](CODE_OF_CONDUCT.md) — how we treat each other in issues, pull requests, and Discussions.
- [SECURITY.md](SECURITY.md) — report security problems privately, not in a public issue.

The easiest way to help is to review the translation for your own language in [`locales/`](locales/).

## Credits

- Made by **Saad Agaria**.
- Wallpaper playback by [Lively Wallpaper](https://github.com/rocksdanister/lively) by rocksdanister.
- Every starter-pack wallpaper is public domain. The author and source of each one are listed in [`packs/starter/pack.csv`](packs/starter/pack.csv) and in `credits.txt` in your Starter pack folder.
- The wallpapers on the recommendation pages belong to their creators and are not included in WindowSeat.

## License

WindowSeat's code is released under the [Apache License 2.0](LICENSE). See [NOTICE](NOTICE) for credits.
