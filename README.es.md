<p align="center">
  <img src="docs/nexo-icon.png" width="180" alt="Nexo">
</p>

<h1 align="center">Nexo</h1>

<p align="center">
  <a href="README.md">English</a> · <a href="README.ru.md">Русский</a> · <a href="README.de.md">Deutsch</a> · <b>Español</b> · <a href="README.fr.md">Français</a>
</p>

Portapapeles compartido, envío de archivos, espejo de pantalla y control remoto entre Android, iPhone, Mac, Windows y
Linux: copias en uno y pegas en otro, arrastras un archivo a la pantalla de al lado, contestas una llamada desde el
ordenador, manejas el móvil desde el escritorio.

Todo va por tu propia red. Sin cuenta, sin nube, no se recoge nada.

**Versiones:** [github.com/MaksHant/AirBridge/releases](https://github.com/MaksHant/AirBridge/releases) ·
**Errores:** [github.com/MaksHant/AirBridge/issues](https://github.com/MaksHant/AirBridge/issues) ·
**Compilarlo tú:** [docs/building.md](docs/building.md) ·
**Protocolo:** [docs/protocol.md](docs/protocol.md)

## Qué trae esta versión

- **Conectar a través de mi servidor.** Un relé propio: dos dispositivos que no están en la misma Wi-Fi se encuentran
  igualmente (los bytes pasan por el servidor, el cifrado sigue siendo de extremo a extremo). El servidor está en
  [`relay/`](relay/) y se levanta con un `docker compose`.
- **Las actualizaciones vienen de este repositorio.** Las apps buscan aquí la versión nueva.
- Todo lo de la app base: portapapeles, archivos de cualquier tamaño, un solo ratón y teclado, llamadas y
  notificaciones, pantallas en una ventana, desbloqueo de Android con Touch ID, AirWeb para quien no tiene la app.

Qué funciona dónde: [docs/what-works-where.md](docs/what-works-where.md).

## Idiomas

English · Deutsch · Français · Español · Русский · 한국어 · 简体中文 · 繁體中文 · العربية, además de las variantes
habladas del árabe (مصري · شامي · الدارجة · خليجي · عراقي) y हिन्दी · বাংলা · தமிழ் · తెలుగు · मराठी · ગુજરાતી · ಕನ್ನಡ.

Se elige en los ajustes, en cualquier dispositivo.

## Mi servidor

1. Poner el relé donde sea alcanzable: [`relay/README.md`](relay/README.md) (Docker, un comando).
2. En la app: **Ajustes › Conectar a través de mi servidor**, pegar la dirección y la clave, pulsar **Probar** — debe
   decir «El servidor responde».
3. Ya está: los dispositivos en redes distintas se encuentran por el servidor, y en la misma se conectan directos.

## Privacidad

Los dispositivos hablan directamente entre ellos, y a través de tu servidor cuando no pueden. Tras emparejarlos,
todo va cifrado ([cómo funciona](docs/protocol.md)). Lo único que la app pregunta a internet es si hay versión nueva,
y eso se puede apagar.

## Licencia

GNU AGPL v3 — ver [LICENSE.md](LICENSE.md). Nexo parte de un proyecto de código abierto; la licencia y los avisos de
copyright se quedan, como exige la licencia.
