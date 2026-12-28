<p align="center">
  <img src="docs/nexo-icon.png" width="180" alt="Nexo">
</p>

<h1 align="center">Nexo</h1>

<p align="center">
  <a href="README.md">English</a> · <a href="README.ru.md">Русский</a> · <a href="README.de.md">Deutsch</a> · <a href="README.es.md">Español</a> · <b>Français</b>
</p>

Presse-papiers partagé, transfert de fichiers, miroir d'écran et contrôle à distance entre Android, iPhone, Mac,
Windows et Linux : copier ici, coller là, glisser un fichier sur l'écran voisin, répondre à un appel depuis
l'ordinateur, piloter le téléphone depuis le bureau.

Tout passe par votre propre réseau. Pas de compte, pas de cloud, rien n'est collecté.

**Versions :** [github.com/MaksHant/AirBridge/releases](https://github.com/MaksHant/AirBridge/releases) ·
**Signaler un bug :** [github.com/MaksHant/AirBridge/issues](https://github.com/MaksHant/AirBridge/issues) ·
**Compiler soi-même :** [docs/building.md](docs/building.md) ·
**Protocole :** [docs/protocol.md](docs/protocol.md)

## Ce que contient cette version

- **Passer par mon serveur.** Un relais à vous : deux appareils qui ne sont pas sur le même Wi-Fi se joignent quand
  même (les octets passent par le serveur, le chiffrement reste de bout en bout). Le serveur est dans [`relay/`](relay/)
  et démarre avec un `docker compose`.
- **Les mises à jour viennent de ce dépôt.** Les applis cherchent une nouvelle version ici.
- Tout le reste de l'appli de base : presse-papiers, fichiers de toute taille, une souris et un clavier, appels et
  notifications, écrans dans une fenêtre, déverrouillage Android par Touch ID, AirWeb pour ceux qui n'ont pas l'appli.

Ce qui marche où : [docs/what-works-where.md](docs/what-works-where.md).

## Langues

English · Deutsch · Français · Español · Русский · 한국어 · 简体中文 · 繁體中文 · العربية, ainsi que les variantes
parlées de l'arabe (مصري · شامي · الدارجة · خليجي · عراقي) et हिन्दी · বাংলা · தமிழ் · తెలుగు · मराठी · ગુજરાતી · ಕನ್ನಡ.

Se choisit dans les réglages, sur n'importe quel appareil.

## Mon serveur

1. Mettre le relais quelque part d'accessible : [`relay/README.md`](relay/README.md) (Docker, une commande).
2. Dans l'appli : **Réglages › Passer par mon serveur**, saisir l'adresse et la clé, appuyer sur **Tester** — il doit
   dire « Le serveur répond ».
3. C'est tout : les appareils sur des réseaux différents se trouvent par le serveur, et sur le même réseau ils se
   connectent directement.

## Confidentialité

Les appareils se parlent directement, et via votre serveur quand ils ne peuvent pas. Après l'appairage, tout est
chiffré entre eux ([comment ça marche](docs/protocol.md)). La seule chose que l'appli demande à internet, c'est s'il y
a une nouvelle version — et ça se coupe.

## Licence

GNU AGPL v3 — voir [LICENSE.md](LICENSE.md). Nexo est bâti sur un projet open source ; la licence et les mentions de
copyright restent, comme la licence l'exige.
