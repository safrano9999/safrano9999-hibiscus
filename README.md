# safrano9999-hibiscus

Ein gemeinsames Image für Hibiscus Server und den eigenständig nutzbaren
[HIBISCUS_MCP](https://github.com/safrano9999/HIBISCUS_MCP).

Image: `ghcr.io/safrano9999/safrano9999-hibiscus:latest`

Gepinnt: **Hibiscus Server 2.12.4**, **Jameica 2.12.0**, **HBCI4Java 4.1.17**
und die freigegebene **Fedora 45 Beta-1.3** wie in ucores Core-pre-Kaskade.

The MCP uses the [Safrano Supergateway fork](https://github.com/safrano9999/safrano9999-supergateway-multi) based on stable Supergateway 4.4.0. The pinned MCP source selects the exact gateway commit and runs its bearer isolation checks during the build.

Node.js **26.15.0** is installed directly from the official Linux x64 or arm64 binary
archive, pinned by SHA-256 in the Containerfile. It is not installed through
DNF. The build stage uses the matching official Node 26.15.0 Alpine image,
pinned by digest. Runtime `node`, `npm` and `npx` are installed under
`/usr/local`; `/usr/bin` symlinks preserve the existing systemd and CI commands.
The archive is mounted only during the build and is not retained in the image.
The existing GitHub Actions checks verify the Node version, npm/npx, absence
of Fedora Node packages, and MCP/WebUI/XML-RPC behavior before publication.

Kein Wechsel auf Hibiscus-/HBCI4Java-Nightly: Die Versionsprüfung in der stabilen Klasse `HBCI` wird auf
4.1.17 angepasst. `HBCI` und die unveränderte stabile Klasse `HBCIProperties`
werden in GitHub Actions gegen 4.1.17 neu kompiliert: `HBCIUtils.init/initThread`
liefern jetzt einen Client statt `void`, weshalb die JVM-Methodenreferenzen der
alten Binärdateien nicht mehr passen. Die FinTS-Protokolllogik bleibt unverändert.
Die stabile Serverklasse `Settings` wird ebenfalls neu kompiliert: Der Fallback
für `vop.approve` ist `true`, sofern die Konfiguration keinen Wert vorgibt.
Die dadurch ungültigen Upstream-Signaturen werden ausschließlich aus den geänderten
`hibiscus.jar` und `hibiscus.server.jar` entfernt; beide sind Custom-Builds.
Die Signaturprüfung für Java und andere JARs wird nicht abgeschaltet.
Die unveränderte 2.12.4-Distribution wird aus unserem bestehenden Image
`sha256:6004750aa84d5ddbe6c46ea6dce87cb01cdc2af347ca8bab0f181e720ae5a3df`
übernommen, damit Builds nicht von der Erreichbarkeit des Willuhn-Downloadservers
abhängen. Übernommen werden nur Programmdateien, keine Laufzeitdaten oder die
alte Fedora-Basis. Die bisherige Charset-Korrektur bleibt dabei erhalten.

```text
ucore / MCP-Client → :8000/mcp → https://127.0.0.1:8080/xmlrpc/
Webbrowser / Caddy → :8080/hibiscus/
```

Der MCP verwendet XML-RPC für Überweisungen und Kontostände. Sync wird einmal
über `/hibiscus/` gestartet; die begrenzte Abschlussbeobachtung und Rückmeldung
liegen im MCP-Quellrepo. Es gibt keine Änderung am Banking-Protokoll oder eine
separate Veröffentlichung des MCP-Images als Voraussetzung dieses Builds.

## Konfiguration

VoP-Rückfragen werden standardmäßig automatisch bestätigt. Ein vorhandener
Eintrag `vop.approve=true` bleibt wirksam; `vop.approve=false` schaltet die
automatische Bestätigung ausdrücklich ab. Die Einstellung liegt im persistenten
Profil unter `.jameica/cfg/de.willuhn.jameica.hbci.payment.Plugin.properties`.
Das Image ändert nur den Fallback im Servercode und schreibt keine Konfiguration
in bestehende Volumes. Der Standard gilt auch für das aus dem Image vorbereitete
Bare-Metal-System. Die VoP-Prüfung durch die Bank bleibt bestehen.

`config.sh` ist lokal ein Hardlink auf den gemeinsamen Generator aus
`SCRIPTS/safrano9999/config/config.sh`. Die bekannten Skip-/New-Regeln gelten
für die Examples. Git transportiert keine Hardlinks; nach einem neuen Checkout
kann die Verknüpfung zum lokalen SOT mit `ln -f` wiederhergestellt werden.

`env.example`:

| Variable | Bedeutung |
| --- | --- |
| `HIBISCUS_STORE_PASSWORD` | Bestehendes Jameica-Masterpasswort; bei einer Migration unbedingt beibehalten |
| `HIBISCUS_MCP_GATEWAY` | Optionaler separater MCP-Bearer; leer bedeutet direktes Passwort-Passthrough |

`container.example`:

| Variable | Bedeutung |
| --- | --- |
| `CONTAINER_NAME` | Standard `safrano9999-hibiscus` |
| `HIBISCUS_WEBUI_PUBLISH_HOST` | Äußere Bind-Adresse für eine optionale WebUI-Portfreigabe, Standard `127.0.0.1` |
| `HIBISCUS_WEBUI_PUBLISH_PORT` | Äußerer WebUI-Port; leer bedeutet keine Host-Portfreigabe |
| `HIBISCUS_MCP_PUBLISH_HOST` | Äußere Bind-Adresse für eine optionale MCP-Portfreigabe, Standard `127.0.0.1` |
| `HIBISCUS_MCP_PUBLISH_PORT` | Äußerer MCP-Port; leer bedeutet keine Host-Portfreigabe |
| `HIBISCUS_JAMEICA_VOLUMES` | Persistentes Profil nach `/var/lib/hibiscus/.jameica` |
| `HIBISCUS_CFG_VOLUMES` | Persistente Server-Konfiguration nach `/usr/local/hibiscus/cfg` |
| `ADDITIONAL_LINE` | Bestehende wiederholbare Quadlet-Erweiterungen, etwa `Network=rafael` |

Beide Publish-Ports sind standardmäßig leer. Caddy und ucore erreichen die
Dienste im gemeinsamen Podman-Netz auf den festen internen Ports **8080** und
**8000**. Das Veröffentlichen von beispielsweise Host-Port 18080 ändert den
internen Hibiscus-Port nicht. Die statischen `#container-port`-Metadaten in der
Vorlage sorgen dafür; es gibt keine internen Port-/URL-Konfigurationsvariablen.

`config.conf_example` enthält dafür keine weiteren Einstellungen. Die interne
MCP-Verbindung bleibt fest `https://127.0.0.1:8080`. Im Container lauscht der
MCP auf `0.0.0.0:8000`; `/healthz` benötigt keine Authentifizierung, `/mcp`
verwendet den Bearer. Hibiscus WebUI und XML-RPC bleiben auf Port 8080.

## Container

```bash
./setup.sh --container
```

Das Setup erzeugt die geschützten Runtime-Dateien und das Quadlet. Es baut,
startet oder synchronisiert nichts automatisch. Das Image wird über GitHub
Actions gebaut und mit Smart1 gepullt. Owner-Images bleiben auf `:latest`.

Im Image starten diese bisherigen Dienste unter ihrem neuen Namen:

```text
safrano9999-hibiscus.target
├── safrano9999-hibiscus.service      Jameica / Hibiscus
└── safrano9999-hibiscus-mcp.service  MCP / Supergateway
```

Die bestehende Charset-Korrektur für die Hibiscus-/Webadmin-Weboberflächen,
HBCI4Java und die bestehenden MCP-Transport-Patches bleiben erhalten.

## Bestehende Installation übernehmen

Repo-, Image- und Containername dürfen sich ändern; vorhandene Datenvolumes
und `HIBISCUS_STORE_PASSWORD` dürfen dabei nicht durch neue Defaults ersetzt
werden. Bei Rafaels bestehender Installation sind weiterhin zu verwenden:

```dotenv
HIBISCUS_JAMEICA_VOLUMES=hibiscus-fedora44-jameica:/var/lib/hibiscus/.jameica:Z
HIBISCUS_CFG_VOLUMES=hibiscus-fedora44-cfg:/usr/local/hibiscus/cfg:Z
```

Netzwerk-Aliase für bestehende Caddy-Ziele bleiben erhalten. Erst nach einem
geprüften Build und Pull wird der alte gemeinsame Container ersetzt. Nach dem
MCP-Verbindungstest kann der separate `hibiscus-mcp-newest` deaktiviert werden.
Kein zweiter Banking-Prozess darf gleichzeitig auf dasselbe Profil zugreifen.

## Bare Metal

```bash
./setup.sh --bare-metal
```

Die Bare-Metal-Vorbereitung übernimmt die **gleichen getesteten Artefakte aus
dem bereits lokal gepullten gemeinsamen Image**. Podman wird nur zum Entpacken
eines nicht gestarteten Containers benötigt. Zur Laufzeit laufen Java und Node
als normale User-Dienste; es gibt keinen Container und keinen lokalen Image-Build.
Benötigt werden Podman, Python 3, Java 25 und Node.js ab 20.

Versionierte Programmdateien liegen unter `.runtime/`, veränderliche Jameica-
Daten und Server-Konfiguration getrennt unter `.state/`. Vorhandene Konfiguration
wird nicht überschrieben. Die Vorbereitung rendert die User-systemd-Dateien
unter `baremetal/generated/`, startet aber keinen Dienst und keine Bankabfrage.
Der MCP bindet dabei wie der bestehende Standalone-Bare-Metal-Start an
`127.0.0.1:8000`. Die Publish-Einstellungen in `container.example` betreffen
nur die Container-Betriebsart. Genau eine Betriebsart gleichzeitig verwenden.

## Build und Tests

Die SOT liegt in `SCRIPTS/githubactions/safrano9999-hibiscus`; die generierten
Dateien werden hier unter `.github/` eingecheckt. Das `Containerfile` im Repo
ist dieselbe Build-Rezeptur. GitHub Actions lädt `safrano9999/HIBISCUS_MCP` mit
Tiefe 1 vom im Workflow fest gepinnten Commit und vermerkt diesen im Image.
Fedora-Compose und Prüflogik stammen ebenfalls aus einem festen Commit der
ucore-Kaskade; Archiv, Manifest und sämtliche OCI-Blobs werden verifiziert.
Es wird nur das gemeinsame Image veröffentlicht.

Die MCP-Tests laufen beim Build mit simuliertem XML-RPC/HTTP. Der anschließende
Protokolltest läuft ohne Netzwerk und ohne echte Banking-Zugangsdaten; er prüft
Initialisierung, Authentifizierung und Tool-Katalog, führt aber keine Tools aus.
Zusätzlich werden alle HBCI4Java-Methoden- und Feldreferenzen der Plugin-JARs
gegen 4.1.17 aufgelöst. Ein zweiter Test startet den echten Hibiscus-Server mit
einem leeren H2-Profil und Dummy-Passwort in einem Container ohne Netzwerk.
Er prüft WebUI, Authentifizierung, XML-RPC und die rein lesenden MCP-Aufrufe
für leere Konten-/Auftragslisten. Ein nur im Testcontainer geladener Java-Agent
liest den tatsächlichen VoP-Wert im gestarteten Server: fehlender Eintrag ergibt
`true`, explizites `false` bzw. `true` bleibt erhalten. Kein Bank-Sync und keine echten Zugangsdaten.
Release-Tag und `latest` werden erst nach diesen Tests auf den Kandidaten gesetzt.

Das optionale Standalone-Containerfile bleibt im MCP-Quellrepo unter
[`STANDALONE/Containerfile`](https://github.com/safrano9999/HIBISCUS_MCP/blob/main/STANDALONE/Containerfile).
