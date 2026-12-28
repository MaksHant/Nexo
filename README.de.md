<p align="center">
  <img src="docs/nexo-icon.png" width="180" alt="Nexo">
</p>

<h1 align="center">Nexo</h1>

<p align="center">
  <a href="README.md">English</a> · <a href="README.ru.md">Русский</a> · <b>Deutsch</b> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a>
</p>

Gemeinsame Zwischenablage, Dateien, Bildschirmspiegelung und Fernsteuerung zwischen Android, iPhone, Mac, Windows und
Linux: hier kopieren, dort einfügen, Dateien auf den nächsten Bildschirm ziehen, Anrufe am Rechner annehmen, das Handy
vom Schreibtisch aus bedienen.

Alles läuft über dein eigenes Netz. Kein Konto, keine Cloud, nichts wird gesammelt.

**Releases:** [github.com/MaksHant/AirBridge/releases](https://github.com/MaksHant/AirBridge/releases) ·
**Fehler:** [github.com/MaksHant/AirBridge/issues](https://github.com/MaksHant/AirBridge/issues) ·
**Selbst bauen:** [docs/building.md](docs/building.md) ·
**Protokoll:** [docs/protocol.md](docs/protocol.md)

## Was in diesem Build steckt

- **Über meinen Server verbinden.** Ein eigener Relay: zwei Geräte, die nicht im selben WLAN sind, erreichen sich
  trotzdem (die Bytes laufen über den Server, die Verschlüsselung bleibt Ende-zu-Ende). Der Server liegt in
  [`relay/`](relay/) und startet mit einem `docker compose`.
- **Updates kommen aus diesem Repository.** Die Apps fragen hier nach einer neuen Version.
- Alles aus der Basis-App: Zwischenablage, Dateien jeder Größe, eine Maus und Tastatur, Anrufe und Benachrichtigungen,
  Bildschirme im Fenster, Android per Touch ID entsperren, AirWeb für alle ohne App.

Was wo funktioniert: [docs/what-works-where.md](docs/what-works-where.md).

## Sprachen

English · Deutsch · Français · Español · Русский · 한국어 · 简体中文 · 繁體中文 · العربية, dazu die gesprochenen
Arabisch-Varianten (مصري · شامي · الدارجة · خليجي · عراقي) und हिन्दी · বাংলা · தமிழ் · తెలుగు · मराठी · ગુજરાતી · ಕನ್ನಡ.

In den Einstellungen auf jedem Gerät wählbar.

## Mein Server

1. Den Relay irgendwo erreichbar aufsetzen: [`relay/README.md`](relay/README.md) (Docker, ein Befehl).
2. In der App: **Einstellungen › Über meinen Server verbinden**, Adresse und Schlüssel eintragen, **Testen** drücken —
   es sollte „Der Server antwortet“ erscheinen.
3. Fertig: Geräte in verschiedenen Netzen finden sich über den Server, im selben Netz verbinden sie sich direkt.

## Privatsphäre

Die Geräte sprechen direkt miteinander, und wenn das nicht geht, über deinen eigenen Server. Nach dem Koppeln ist
alles zwischen ihnen verschlüsselt ([wie es funktioniert](docs/protocol.md)). Ins Internet fragt die App nur nach einer
neuen Version — und das lässt sich abschalten.

## Lizenz

GNU AGPL v3 — siehe [LICENSE.md](LICENSE.md). Nexo baut auf einem Open-Source-Projekt auf; Lizenz und
Copyright-Hinweise bleiben, wie die Lizenz es verlangt.
