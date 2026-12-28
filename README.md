<p align="center">
  <img src="docs/nexo-icon.png" width="180" alt="Nexo">
</p>

<h1 align="center">Nexo Astra</h1>

<p align="center">
  <b>English</b> · <a href="README.ru.md">Русский</a> · <a href="README.de.md">Deutsch</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a>
</p>

## What it is

Nexo joins your devices into one working space. A phone on Android, an iPhone or iPad, a Mac, a Windows PC and a
Linux computer see each other, and each of them can use what the others have: copy text here and paste it there, drop
a file onto the next screen, type with one keyboard on every computer, answer a call from the desk, or look at a
phone's screen in a window without picking it up.

It does not care which system is on the other side and it does not need an account, a cloud or the internet: the
devices talk to each other directly over the local network, and every byte between them is encrypted.

Two things can be added on top: **your own server** (a small relay you host, so devices that are not on the same
Wi-Fi still reach each other) and **Nexo Web** (a web page that lets someone without Nexo swap files with you).

## What it can do

**One clipboard.** Text, links, pictures and whole file lists. Copy on one device — on the other it is already in the
clipboard, ready to paste. Sending can be automatic (whatever you copy goes across within a second) or by hand, from
a button, from the text-selection menu (“Send to Nexo”) or from the system's Share sheet for files.

**Files of any size.** Send them to a device, or drag them off the edge of your screen onto the neighbouring one —
they land in Downloads. Speed is limited only by your Wi-Fi (tens of megabytes per second on a 5 GHz link); Windows and
Linux can peek into a received file with the Space bar.

**One mouse and keyboard for everything.** Push the pointer past the right edge of one screen and it turns up on the
next device — across computers and the phone, in the direction you arranged the screens. On Android the phone can be
the target (a cursor with remote input, which needs the accessibility service) or the source: the phone becomes a
trackpad for the computer.

**Calls and notifications on the computer.** Incoming calls ring where you are: answer, decline or mute on the
computer, see who is calling from the first ring. Phone notifications are forwarded too, you can reply or clear them
from the computer. With several computers awake, only the one you are actually using rings.

**Screens in a window.** See and control an Android phone from the computer (with sound, quality and keyboard
settings), or show a computer's screen on a phone. Pro mirroring drives a phone over USB through its own adb link —
no Wi-Fi needed.

**Touch ID for Android.** Unlock the phone with the fingerprint sensor of the Mac, after confirming it is really you.

**Small things that save clicks.** Screen time and battery levels from all devices in one place (including the
macOS widgets), a phone's battery in the Mac's own battery list, a Quick Settings tile for the clipboard, a floating
bubble to push the clipboard from any app.

**Nexo Web.** Open a page on the phone or computer, the other person scans the QR code with any browser and you swap
files — nothing to install on their side.

## Where you can use it

- **At the desk with several computers.** Mac + Windows + Linux, one mouse and keyboard across all of them, one
  clipboard, files by dragging between screens.
- **Phone and computer, side by side.** Copy on the phone, paste on the computer; notifications and calls show up on
  the desk; answer a message from there.
- **Phone in another room, or on the other side of the flat.** A computer can show and control the phone's screen,
  and unlock it with Touch ID.
- **No internet, only a local network.** A router without internet, a hotspot from a phone, a hotel room with a
  travel router — everything except the update check works offline.
- **Different networks (on the road, office and home).** Turn on **Connect through my server**: devices announce
  themselves on your own relay and reach each other from anywhere; if they ever land on the same Wi-Fi, they switch
  to a direct connection by themselves.
- **A guest or a colleague without the app.** Nexo Web: they scan a QR code and send or receive files in the browser.
- **iOS and iPadOS** work too, within what the system allows (they dial out, run in the foreground, and let you share
  files, the clipboard and notifications).

## How it works

Devices find each other on the local network (mDNS `_nexo._tcp`) and speak a small protocol of their own
([docs/protocol.md](docs/protocol.md)): ECDH key exchange, then AES-256-GCM for everything, with a sequence number on
every frame. Pairing is done once — scan a QR code or compare six digits shown on both screens — and after that the
shared key authenticates every session.

Nothing is stored on a server, nothing is sent to the internet except the question “is there a new version?” (which
can be switched off). The relay you run yourself only passes encrypted bytes through; it cannot read them.

## Requirements

| | |
|---|---|
| **Android** | 8 or newer (TV and Google TV too) |
| **Windows** | 10 or newer |
| **macOS** | 26.1, Apple silicon |
| **iOS / iPadOS** | 18 or newer |
| **Linux** | a recent distribution, x86_64 or aarch64 |

Not every system allows everything — the table is in [docs/what-works-where.md](docs/what-works-where.md).

## Get it / build it

Releases: [github.com/MaksHant/Nexo/releases](https://github.com/MaksHant/Nexo/releases). To build from
source, see [docs/building.md](docs/building.md); the relay is in [`relay/`](relay/) and starts with one
`docker compose up`.

## My server

1. Put the relay somewhere reachable: [`relay/README.md`](relay/README.md).
2. In the app: **Settings › Connect through my server**, paste the address and the shared key, press **Test** — it
   should say “The server answers”.
3. Done: devices on different networks find each other through the server, and on the same network they connect
   directly.

## Languages

English · Deutsch · Français · Español · Русский · 한국어 · 简体中文 · 繁體中文 · العربية, the spoken Arabics
(مصري · شامي · الدارجة · خليجي · عراقي) and हिन्दी · বাংলা · தமிழ் · తెలుగు · मराठी · ગુજરાતી · ಕನ್ನಡ.

Pick yours in the settings, on any device.

## Licence

GNU AGPL v3 — see [LICENSE.md](LICENSE.md). Nexo is built on an open-source project; the licence and its copyright
notices stay as the licence requires.
