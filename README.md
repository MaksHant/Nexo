<p align="center">
  <img src="docs/nexo-icon.png" width="180" alt="Nexo">
</p>

<h1 align="center">Nexo</h1>

<p align="center">
  <b>English</b> · <a href="README.ru.md">Русский</a> · <a href="README.de.md">Deutsch</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a>
</p>

Cross-platform clipboard, file transfer, screen mirroring and remote control between Android, iPhone, Mac, Windows and
Linux: copy on one device and paste on another, drag files between screens, answer calls from the computer, control a
phone from the desk.

Everything goes over your own network. No account, no cloud, nothing collected.

**Releases:** [github.com/MaksHant/AirBridge/releases](https://github.com/MaksHant/AirBridge/releases) ·
**Issues:** [github.com/MaksHant/AirBridge/issues](https://github.com/MaksHant/AirBridge/issues) ·
**Build it yourself:** [docs/building.md](docs/building.md) ·
**Protocol:** [docs/protocol.md](docs/protocol.md)

## What's in this build

- **Connect through my server.** A self-hosted relay of your own: two devices that are not on the same Wi-Fi still reach
  each other (bytes go through the relay, the encryption stays end to end). The server lives in [`relay/`](relay/) and
  ships with a `docker compose` file.
- **Updates come from this repository.** The apps check for a new version here, not anywhere else.
- Everything the base app does: clipboard, files of any size, one mouse and keyboard, calls and notifications, screens
  in a window, Touch ID unlock for Android, AirWeb for people without the app.

Not every system allows everything: [docs/what-works-where.md](docs/what-works-where.md) shows what works where.

## Languages

English · Deutsch · Français · Español · Русский · 한국어 · 简体中文 · 繁體中文 · العربية, the spoken Arabics
(مصري · شامي · الدارجة · خليجي · عراقي) and हिन्दी · বাংলা · தமிழ் · తెలుగు · मराठी · ગુજરાતી · ಕನ್ನಡ.

Pick yours in the settings, on any device.

## My server

1. Put the relay somewhere reachable: [`relay/README.md`](relay/README.md) (Docker, one command).
2. In the app: **Settings › Connect through my server**, paste its address and the shared key, press **Test** — it should
   say "The server answers".
3. That's it: devices that are not on the same Wi-Fi find each other through the server and fall back to direct
   connections whenever they can.

## Privacy

Your devices talk straight to each other, and through your own server when they cannot. After pairing, everything
between them is encrypted ([how it works](docs/protocol.md)). The only thing the app asks the internet is whether there's
a new version, and that can be switched off.

## Licence

GNU AGPL v3 — see [LICENSE.md](LICENSE.md). Nexo is built on an open-source project; the licence and its copyright
notices stay as the licence requires.
