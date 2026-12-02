# Temporäre Hetzner-Cloud-Server mit GMAB verwalten

GMAB (»Give Me A Box«) ist ein Kommandozeilenprogramm zum Erstellen und Verwalten kurzlebiger Cloud-Server. Dieses Howto beschreibt den Einsatz mit Hetzner Cloud. Die Befehle sind für Linux und macOS geschrieben.

> **Wichtig:** GMAB löscht Server nach Ablauf der eingestellten Lebensdauer nicht von selbst. Ein abgelaufener Server läuft weiter und kann weiterhin Kosten verursachen. Lösche ihn mit `gmab terminate`, sobald du ihn nicht mehr brauchst.

## Voraussetzungen

Du benötigst:

- ein Hetzner-Cloud-Konto und ein Projekt,
- einen Hetzner-API-Token für dieses Projekt,
- Python und `pipx` oder eine Python-Umgebung mit `pip`,
- einen SSH-Schlüssel.

Es ist sinnvoll, für GMAB ein eigenes Hetzner-Projekt zu verwenden. So bleiben die von GMAB verwalteten Ressourcen von anderen Servern getrennt. Der API-Token ist ein Zugangsschlüssel: Gib ihn nicht weiter und speichere ihn nicht in Skripten oder öffentlichen Repositories.

## SSH-Schlüssel vorbereiten

GMAB überträgt den öffentlichen Schlüssel auf den neuen Server. Der private Schlüssel bleibt auf deinem Rechner.

Prüfe, ob bereits ein öffentlicher Ed25519-Schlüssel vorhanden ist:

```bash
ls -l ~/.ssh/id_ed25519.pub
```

Falls die Datei fehlt, erzeuge ein Schlüsselpaar:

```bash
ssh-keygen -t ed25519 -C "gmab"
```

Du kannst die vorgeschlagenen Dateinamen übernehmen und den privaten Schlüssel mit einer Passphrase schützen. Die Datei `id_ed25519.pub` ist der öffentliche Schlüssel.

## GMAB installieren

Mit `pipx` installierst du GMAB in einer eigenen Python-Umgebung:

```bash
pipx install gmab
```

Alternativ installierst du GMAB in einer virtuellen Umgebung:

```bash
python3 -m venv .venv
. .venv/bin/activate
python -m pip install gmab
```

In diesem Fall führst du GMAB anschließend als `.venv/bin/gmab` aus. Prüfe die Installation:

```bash
gmab --version
gmab --help
```

## Hetzner konfigurieren

Erstelle in der Hetzner Cloud Console ein Projekt und darin einen API-Token. Konfiguriere anschließend GMAB:

```bash
gmab configure -p hetzner
```

Gib den API-Token ein, wenn GMAB danach fragt. Die übrigen Werte kannst du zunächst mit Enter bestätigen. GMAB fragt unter anderem nach Standardregion, Image und Servertyp. Der Konfigurationsassistent richtet außerdem allgemeine Einstellungen wie den SSH-Schlüsselpfad ein.

Die Konfiguration liegt unter Linux und macOS üblicherweise in `~/.config/gmab/`. Mit diesem Befehl kannst du die gespeicherten Einstellungen anzeigen:

```bash
gmab configure --print
```

Behandle die Konfigurationsdateien wie Zugangsdaten und veröffentliche sie nicht.

## Server erstellen

Erstelle einen Server mit den konfigurierten Standardwerten:

```bash
gmab spawn -p hetzner
```

Du kannst Region, Image und Lebensdauer beim Erstellen überschreiben. Die Lebensdauer wird in Minuten angegeben:

```bash
gmab spawn -p hetzner -r nbg1 -i ubuntu-24.04 -t 120
```

Dieser Befehl fordert einen Server in der Region `nbg1` mit Ubuntu 24.04 und einer GMAB-Lebensdauer von 120 Minuten an. Verfügbarkeit und Preise hängen von den bei Hetzner angebotenen Servertypen, Images und Regionen ab.

Notiere dir aus der Ausgabe die **ID** und die **IP-Adresse**. Die ID ist die Hetzner-Server-ID, die du später zum gezielten Löschen brauchst.

## Server auflisten und verbinden

Zeige die von GMAB markierten Hetzner-Server an:

```bash
gmab list -p hetzner
```

Verbinde dich mit der IP-Adresse aus der Ausgabe per SSH:

```bash
ssh root@<IP-Adresse>
```

Ersetze `<IP-Adresse>` durch die tatsächlich angezeigte Adresse. Falls du beim Erzeugen einen anderen SSH-Schlüssel konfiguriert hast, gib ihn bei Bedarf mit `ssh -i` an.

## Server löschen

Zum Löschen verwende die **instance_id** aus `gmab list` oder die angezeigte GMAB-Bezeichnung:

```bash
gmab terminate <instance_id> -p hetzner
```

Beispiel:

```bash
gmab terminate 178663111 -p hetzner
```

GMAB fragt vor dem Löschen nach einer Bestätigung. Mit `-y` überspringst du diese Rückfrage:

```bash
gmab terminate 178663111 -p hetzner -y
```

> **Nicht verwechseln:** `creation_time` ist ein Zeitstempel, keine Server-ID. Verwende zum Löschen den Wert aus `instance_id`.

Du kannst auch alle von GMAB markierten Hetzner-Server zur Löschung auswählen:

```bash
gmab terminate all -p hetzner
```

Prüfe die angezeigte Auswahl sorgfältig, bevor du bestätigst.

## Abgelaufene Server bereinigen

GMAB kennzeichnet Server nach Ablauf ihrer Lebensdauer als abgelaufen. Es löscht sie nicht automatisch. Zeige zunächst die Server an:

```bash
gmab list -p hetzner
```

Lösche anschließend nur die abgelaufenen GMAB-Server:

```bash
gmab terminate expired -p hetzner
```

Auch hier fordert GMAB eine Bestätigung. Für einen automatisierten Ablauf gibt es die Option `-y`:

```bash
gmab terminate expired -p hetzner -y
```

Setze diese Option nur ein, wenn du sicher bist, dass alle abgelaufenen Server gelöscht werden dürfen. Automatisierung, etwa mit `cron`, ist optional; kontrolliere dabei den Befehl und dessen Ausführungsumgebung sorgfältig.

## Fehler suchen

### `Provider 'hetzner' is not configured`

Richte den Provider ein:

```bash
gmab configure -p hetzner
```

### `SSH key not found`

Prüfe, ob der konfigurierte öffentliche Schlüssel existiert:

```bash
ls -l ~/.ssh/id_ed25519.pub
```

Falls du einen anderen Schlüssel verwendest, kontrolliere den in GMAB eingetragenen Pfad.

### `server not found` beim Löschen

Prüfe die aktuelle Server-ID erneut:

```bash
gmab list -p hetzner
```

Verwende den Wert `instance_id` aus dieser Ausgabe. Ein Zeitstempel aus `creation_time` ist keine gültige Server-ID. Falls der Server in der Liste nicht mehr erscheint, ist er möglicherweise bereits gelöscht oder gehört nicht zu den von GMAB gefundenen Ressourcen.

### Fehler `KeyError: 'datacenter'`

Ältere GMAB-Versionen erwarten in Hetzners API-Antworten möglicherweise das Feld `datacenter`. Hetzner stellt die Regionsinformation inzwischen unter `location` bereit. Aktualisiere GMAB, sobald eine passende Version verfügbar ist. Für eine lokale Installation mit dem hier beiliegenden Skript kann der vorübergehende Patch angewendet werden:

```bash
./quickfix-hetzner.sh
```

Das Skript ändert die installierte Python-Datei und legt vor einer Änderung eine Sicherung an. Ein Paket-Upgrade kann den Patch überschreiben.

### Welche Installation wird geändert?

Ohne weitere Angaben wählt das Skript in dieser Reihenfolge:

1. `.venv/bin/python` neben dem Skript, falls vorhanden;
2. andernfalls den Befehl `gmab`, der über `PATH` gefunden wird.

Das ist wichtig, wenn du GMAB mit `pipx` installiert hast. Liegt neben dem Skript eine `.venv`, wird standardmäßig diese lokale Installation geändert – nicht die `pipx`-Installation. Um gezielt die `pipx`-Version zu patchen, übergib den vollständigen Pfad zum gewünschten `gmab`-Befehl:

```bash
GMAB_BIN="$(pipx environment --value PIPX_BIN_DIR)/gmab" ./quickfix-hetzner.sh
```

Alternativ kannst du den Pfad direkt angeben, zum Beispiel:

```bash
GMAB_BIN="$HOME/.local/bin/gmab" ./quickfix-hetzner.sh
```

Das Skript liest den Python-Interpreter aus dem Shebang des ausgewählten `gmab`-Befehls und patcht genau das dazugehörige GMAB-Paket. Es erstellt vor der Änderung eine zeitgestempelte Sicherung und führt danach einen Python-Syntaxcheck aus. Wenn der Patch bereits vorhanden ist, bleibt die Datei unverändert.

Die Skriptlogik wurde in diesem Verzeichnis mit der installierten Version **gmab 0.2.5** geprüft. Dort war der Quickfix bereits angewendet, deshalb wurde bei diesem Test keine erneute Änderung vorgenommen.

## Kurzüberblick

```bash
gmab configure -p hetzner
gmab spawn -p hetzner -t 60
gmab list -p hetzner
ssh root@<IP-Adresse>
gmab terminate <instance_id> -p hetzner
gmab terminate expired -p hetzner
```

Server verursachen möglicherweise Kosten, solange sie bei Hetzner existieren. Die GMAB-Lebensdauer ist eine Kennzeichnung für die Bereinigung, keine automatische Abschaltung oder Löschung.

## Weiterführende Links

- [GMAB auf GitHub](https://github.com/superfishlu/gmab)
- [Hetzner Cloud API: API-Token erstellen](https://docs.hetzner.com/de/cloud/api/getting-started/generating-api-token)
- [Hetzner Cloud Standorte](https://docs.hetzner.com/de/cloud/general/locations/)
- [Hetzner Community: GMAB mit Hetzner Cloud](https://community.hetzner.com/tutorials/give-me-a-box-with-hetzner-cloud/de)
