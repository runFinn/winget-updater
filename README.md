# 🔄 WinGet Update-Center

**Alle Programm-Updates deines Windows-PCs auf einen Blick – und mit einem Klick installiert.**

Das WinGet Update-Center zeigt dir im Browser übersichtlich an, für welche installierten Programme es neue Versionen gibt. Du wählst aus, was aktualisiert werden soll, bestätigst – und das Tool erledigt den Rest über den Windows-Paketmanager [winget](https://learn.microsoft.com/de-de/windows/package-manager/winget/).
Kein Tippen von Befehlen in der Eingabeaufforderung mehr, keine Installation zusätzlicher Software.

<picture><img src="https://img.shields.io/badge/Version-1.6-2563eb" alt="Version"></picture>
<picture><img src="https://img.shields.io/badge/Windows-10%20%7C%2011-0078d4" alt="Windows"></picture>
<picture><img src="https://img.shields.io/badge/PowerShell-5.1-5391fe" alt="PowerShell"></picture>
<picture><img src="https://img.shields.io/badge/Installation-nicht%20n%C3%B6tig-15803d" alt="Installation"></picture>
<picture><img src="https://img.shields.io/badge/Lizenz-MIT-6b7280" alt="Lizenz"></picture>

<picture><img src="docs/liste.png" alt="Update-Liste des WinGet Update-Centers" width="820"></picture>

<details>
<summary>🇬🇧 English summary</summary>

WinGet Update-Center shows available updates for your installed Windows programs in your browser and installs the ones you select, using the built-in package manager [winget](https://learn.microsoft.com/windows/package-manager/winget/). Nothing to install: it runs on the PowerShell that ships with Windows and only listens on `localhost`.

- **Download:** the latest `WingetUpdater-V….zip` from [Releases](https://github.com/runFinn/winget-updater/releases/latest), extract it anywhere.
- **Start:** double-click `Desktop-Verknuepfung-erstellen.cmd` once to create a desktop shortcut, or run `Start-WingetUpdater.cmd` directly.
- **Features:** installs only after confirmation, silent mode, live install log, help with known update problems, blocklist for packages you want to skip.
- **Language:** the user interface is German.
- **License:** MIT, use at your own risk.

</details>

---

## ✨ Funktionen

| | |
|---|---|
| 🔍 **Automatische Suche** | Beim Start wird sofort nach Updates gesucht – Ergebnis als übersichtliche Tabelle mit installierter und verfügbarer Version. |
| ✅ **Installieren nur nach Bestätigung** | Updates per Häkchen auswählen, im Dialog bestätigen. Nichts passiert ungefragt. |
| 🤫 **Stille Installation** | Installer laufen auf Wunsch ohne eigene Fenster (`--silent`). |
| 📋 **Installationsprotokoll** | Status je Paket (wartet / läuft / aktualisiert / Fehler) mit Laufzeit und vollständige Ausgabe von winget – bleibt auch nach Neuladen der Seite erhalten. |
| 🛟 **Hilfe bei Problemen** | Scheitert ein Update an einem bekannten Problem (z. B. andere Installationsart, Programm läuft noch), erklärt das Tool die Ursache und bietet „Update abbrechen“ oder „Update fortsetzen“ an. |
| 🔁 **Erneute Suche danach** | Nach der Installation wird automatisch neu gesucht, damit du sofort siehst, was noch offen ist. |
| 🙈 **Blockliste** | Pakete, die du nicht aktualisieren willst, kannst du dauerhaft ausblenden – und jederzeit wieder einblenden. Gespeichert wird die Paket-ID, damit der Eintrag auch bei geändertem Namen greift. |
| ❓ **Unbekannte Versionen** | Auf Wunsch auch Programme anzeigen und aktualisieren, deren installierte Version winget nicht ermitteln kann. Ein Hinweis zeigt, wenn es solche gibt. |
| 🖥️ **Desktop-Verknüpfung** | Per Doppelklick einrichten – danach startet das Tool wie jedes andere Programm. |

<picture><img src="docs/entscheidung.png" alt="Hinweis mit Update abbrechen und Update fortsetzen" width="820"></picture>

---

## 🚀 Schnellstart

1. **Herunterladen:** Unter [**Releases**](https://github.com/runFinn/winget-updater/releases/latest) die neueste `WingetUpdater-V….zip` laden.
2. **Entpacken:** Rechtsklick auf die ZIP → *Alle extrahieren* – den Ordner an einen beliebigen Ort legen (z. B. *Dokumente*).
3. **Einrichten:** Doppelklick auf `Desktop-Verknuepfung-erstellen.cmd`.
4. **Starten:** Doppelklick auf **WinGet Update-Center** auf dem Desktop.
   Der Browser öffnet sich automatisch unter `http://localhost:8765/`.

> [!TIP]
> Ohne Desktop-Verknüpfung geht es auch direkt per Doppelklick auf `Start-WingetUpdater.cmd`.
> Läuft das Tool bereits, öffnet ein erneuter Start einfach wieder die Seite.

### Voraussetzungen

- Windows 10 (ab 1809) oder Windows 11
- **winget** – unter Windows 11 vorinstalliert, sonst *App-Installer* aus dem Microsoft Store
  (prüfen mit `winget --version` in der Eingabeaufforderung)

Mehr nicht: Das Tool nutzt das in Windows enthaltene PowerShell und deinen normalen Browser.

---

## 🛠️ So funktioniert es

```
 Browser (Oberfläche)  ⇄  lokaler Server (PowerShell, nur localhost)  ⇄  winget
```

- `WingetUpdater.ps1` startet einen kleinen Webserver, der **nur auf deinem eigenen PC** erreichbar ist.
- Die Oberfläche (`index.html`) zeigt die Ergebnisse von `winget upgrade` an. Ohne Paketangabe listet dieser Befehl nur auf – installiert wird erst nach deiner Bestätigung, gezielt pro Paket.
- Beenden über den Button **Beenden** oder durch Schließen des Konsolenfensters.

---

## 🔒 Sicherheit

- **Nur lokal:** Der Server lauscht ausschließlich auf `localhost`, nicht im Netzwerk.
- **Zufallsschlüssel:** Jeder Aufruf benötigt einen Schlüssel, der bei jedem Start neu erzeugt wird. Fremde Webseiten können das Tool dadurch nicht fernsteuern.
- **Kontrolliert:** Installiert wird nur, was winget selbst als Update gemeldet hat – und nur nach Bestätigung.
- **Lizenzbedingungen:** Beim Installieren akzeptiert das Tool die Lizenzbedingungen der jeweiligen Programme automatisch (`--accept-package-agreements`) – so wie bei einer Installation ohne Rückfragen üblich.

---

## 📦 Versionen

| Version | Highlights | Download |
|---|---|---|
| **V1.6** | Laufzeit je Update, Hinweis bei langen Downloads, neutrale Meldung bei getrennter Browser-Verbindung | [Release](https://github.com/runFinn/winget-updater/releases/tag/v1.6) |
| V1.5.1 | Fehlerbehebung: Hinweise unter „Zuletzt geprüft“ werden sauber umbrochen | [Release](https://github.com/runFinn/winget-updater/releases/tag/v1.5.1) |
| V1.5 | Hinweis mit „Anzeigen“ bei unbekannten Versionen, Blockliste nach Paket-ID, hervorgehobene nächste Aktion, kleine Fehler behoben | [Release](https://github.com/runFinn/winget-updater/releases/tag/v1.5) |
| V1.4.1 | Fehlerbehebung: Alle Entscheidungen lassen sich sofort treffen, auch während ein Update läuft | [Release](https://github.com/runFinn/winget-updater/releases/tag/v1.4.1) |
| V1.4 | Hinweis mit „Update abbrechen“ / „Update fortsetzen“ bei bekannten Update-Problemen, verständliche Fehlertexte | [Release](https://github.com/runFinn/winget-updater/releases/tag/v1.4) |
| V1.3 | Installationsprotokoll bleibt nach Neuladen der Seite sichtbar | [Release](https://github.com/runFinn/winget-updater/releases/tag/v1.3) |
| V1.2 | Programme mit unbekannter Version lassen sich installieren | [Release](https://github.com/runFinn/winget-updater/releases/tag/v1.2) |
| V1.1 | Hinweis, wenn die Option „Unbekannte Versionen“ geändert wurde | [Release](https://github.com/runFinn/winget-updater/releases/tag/v1.1) |
| V1.0 | Erste Version | [Release](https://github.com/runFinn/winget-updater/releases/tag/v1.0) |

Neue Funktionen erhöhen die zweite Stelle (V1.5), reine Fehlerbehebungen bekommen eine dritte (V1.4.1). Alle Details stehen in der `CHANGELOG.txt` der jeweiligen Version – dort auch V1.4.2 und V1.4.3, die nur Formatierungen geändert haben und keinen eigenen Download haben.

---

## 📁 Aufbau des Projekts

```
winget-updater/
├── README.md
├── LICENSE
├── CONTRIBUTING.md                         Mitmachen: Fehler melden, Ideen, Pull Requests
├── CODE_OF_CONDUCT.md                      Verhaltenskodex
├── SECURITY.md                             Sicherheitslücken vertraulich melden
├── .github/                                Vorlagen für Issues und Pull Requests
├── docs/                                   Bilder für diese Seite
└── WingetUpdater V1.6/                     immer die aktuelle Version
    ├── Start-WingetUpdater.cmd             Startdatei
    ├── Desktop-Verknuepfung-erstellen.cmd  legt die Desktop-Verknüpfung an
    ├── WingetUpdater.ps1                   lokaler Server, ruft winget auf
    ├── index.html                          Oberfläche im Browser
    ├── blocklist.json                      ausgeblendete Pakete
    ├── LIESMICH.txt                        ausführliche Anleitung
    ├── LICENSE.txt                         Lizenz (MIT)
    └── CHANGELOG.txt                       Änderungen je Version
```

Ältere Versionen liegen nicht als eigene Ordner im Projekt, sondern als **Tags** (`v1.0` … `v1.6`) und als ZIP auf den [Release-Seiten](https://github.com/runFinn/winget-updater/releases).

---

## 🩺 Probleme?

| Meldung | Lösung |
|---|---|
| *Port 8765 ist belegt* | Ein anderes Programm nutzt den Port. Beenden oder anderen Port wählen: `Start-WingetUpdater.cmd -Port 8766` |
| *winget wurde nicht gefunden* | *App-Installer* aus dem Microsoft Store installieren bzw. aktualisieren. |
| Seite zeigt *Nicht verbunden* | `index.html` wurde direkt geöffnet – immer über die Verknüpfung bzw. `Start-WingetUpdater.cmd` starten. |
| *Der Computer wurde durch Windows geschützt* | Erscheint beim ersten Start einer heruntergeladenen `.cmd`-Datei: *Weitere Informationen* → *Trotzdem ausführen*. Alternativ vor dem Entpacken: Rechtsklick auf die ZIP → *Eigenschaften* → *Zulassen* ankreuzen. |
| Desktop-Verknüpfung geht nicht mehr | Der Ordner wurde verschoben: `Desktop-Verknuepfung-erstellen.cmd` erneut ausführen. |

Die ausführliche Anleitung liegt als `LIESMICH.txt` in jedem Download.

Fehler gefunden oder eine Idee? Gern als [Issue](https://github.com/runFinn/winget-updater/issues/new/choose) – Details in [CONTRIBUTING.md](CONTRIBUTING.md). Sicherheitslücken bitte vertraulich melden, siehe [SECURITY.md](SECURITY.md).

---

## 📄 Lizenz

Veröffentlicht unter der [MIT-Lizenz](LICENSE) – © 2026 runFinn.\
Du darfst das Tool frei nutzen, verändern und weitergeben, solange der Copyright-Hinweis und der Lizenztext erhalten bleiben.

**Haftungsausschluss:** Die Nutzung erfolgt auf eigene Gefahr. Das Tool wird ohne Gewähr bereitgestellt; für Schäden, etwa durch fehlgeschlagene Installationen, wird keine Haftung übernommen.

> [!NOTE]
> Dieses Tool wurde mit Unterstützung von KI (Claude von Anthropic) entwickelt.
