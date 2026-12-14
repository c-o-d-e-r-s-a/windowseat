# Windowseat

**A new view every time you open your laptop.**

English · [Español](docs/README.es.md) · [Português (Brasil)](docs/README.pt-BR.md) · [Français](docs/README.fr.md) · [Deutsch](docs/README.de.md) · [Русский](docs/README.ru.md) · [简体中文](docs/README.zh-Hans.md) · [日本語](docs/README.ja.md) · [한국어](docs/README.ko.md) · [हिन्दी](docs/README.hi.md) · [العربية](docs/README.ar.md) · [Bahasa Indonesia](docs/README.id.md) · [Türkçe](docs/README.tr.md)

Windowseat gives your Windows desktop a moving wallpaper (a short, looping video, like a train passing at sunset or snow falling on a lake) and changes it for you automatically. Every wallpaper is shown once before any repeats.

> **Status: in development.** Not ready to install yet. This page describes how Windowseat will work.

---

## What you need

- A computer with **Windows 10 or Windows 11**
- An internet connection **only while you install it**. After that, everything works offline.

Windowseat uses the free app [Lively Wallpaper](https://github.com/rocksdanister/lively) to play the videos. If you don't have it, the installer gets it for you from the official source.

## Install

1. Download **`Windowseat-Setup.exe`** from the [Releases page](../../releases).
2. Double-click it.
   - If Windows says *"Windows protected your PC"*, click **More info**, then **Run anyway**. This message appears for new apps that are not yet widely known. You can read every line of Windowseat's code on this page.
3. Choose **when your wallpaper should change**.
4. Keep **"Download starter wallpaper pack"** ticked if you want a ready-made collection of free wallpapers (the size is shown next to the box). Untick it if you only want to use your own videos.
5. Click **Install**.

That's all. You do not need an administrator password.

## Choose when it changes

Open **Windowseat Settings** from the Start menu and pick one:

| Option | What happens |
|---|---|
| **Every time I return to my computer** *(default)* | A new wallpaper when you turn on, wake, or unlock your computer |
| **Once a day** | One new wallpaper per day |
| **Every few hours** | You choose how many hours |
| **Only when I start my computer** | A new wallpaper only after you sign in |
| **Never (I change it myself)** | Use **Change wallpaper now** whenever you like |

To stop automatic changes for a while, pick **Never (I change it myself)**. When you want them back, open Settings, choose your usual option, and click **Save**.

## Add or remove wallpapers

- **Add your own:** click **Open my wallpapers folder** in Settings and drop video files (`.mp4`, `.webm`) into it. Windowseat picks them up automatically.
- **Remove one:** delete it from that folder.
- **Remove all the starter wallpapers:** delete the **Starter pack** folder.
- **Get the starter wallpapers later:** click **Download starter wallpapers** in Settings.

## Find more wallpapers

Click **Find more wallpapers** in Settings, or open these pages:

- [Best websites for wallpapers](docs/wallpaper-sites.md): good places to download live wallpapers, and how to stay safe while doing it.
- [My recommendations](docs/my-recommendations.md): my favourite live wallpapers, each linked to the page where you can download it.

Download a video, then drop it into your wallpapers folder. That's it.

## Change it right now

- Click **Change wallpaper now** in the Start menu, or
- press **Ctrl + Alt + W**.

## Uninstall

Open Windows **Settings → Apps → Installed apps**, find **Windowseat**, and click **Uninstall**. Windowseat removes everything it added. Lively Wallpaper stays installed; you can remove it the same way if you want to.

## Your privacy

- Windowseat **never connects to the internet on its own**. It has no accounts, no ads, no tracking, and no update checks.
- It goes online in only two cases, and only if you agree:
  - to install Lively if you don't have it;
  - to download the starter wallpaper pack from this project's GitHub page.
- The starter pack is checked against a fingerprint (SHA256) before it's unpacked. If it doesn't match exactly, it's deleted, so you only ever get the files we published.
- Your wallpapers and settings stay on your computer.
- It runs only as your user account, never as administrator.
- Lively Wallpaper is a separate app with its own update check. See [Lively's page](https://github.com/rocksdanister/lively) for details.

## Questions

**Does it slow down my computer or drain my battery?**
Lively pauses the video when a game or full-screen app is open, and you can make it pause on battery in Lively's settings. Windowseat itself only runs for about a second when it changes the wallpaper.

**I have two screens. What happens?**
You can show the same wallpaper on every screen, or a different one on each (in Settings).

**Can I use my own photos?**
Yes. Pictures and GIFs work too, as long as Lively can play them.

## Credits

- Wallpaper playback by [Lively Wallpaper](https://github.com/rocksdanister/lively) by rocksdanister.
- Every starter-pack wallpaper is public domain. The author and source of each one are listed in [`packs/starter/pack.csv`](packs/starter/pack.csv) and in `credits.txt` in your Starter pack folder.
- The wallpapers on the recommendation pages belong to their creators and are not included in Windowseat.

## License

Windowseat's code is released under the [MIT License](LICENSE).
