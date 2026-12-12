# Mitmachen

Danke, dass du das WinGet Update-Center verbessern möchtest! Für ein gutes Miteinander gilt der [Verhaltenskodex](CODE_OF_CONDUCT.md).

## Fehler melden

1. Prüfe zuerst, ob es unter [Issues](https://github.com/runFinn/winget-updater/issues) schon eine Meldung dazu gibt.
2. Erstelle sonst ein neues Issue mit der Vorlage **Fehler melden**.
3. Hilfreich sind: Version des Tools (steht oben neben dem Titel), Windows-Version, die genaue Meldung und – falls vorhanden – die Ausgabe aus dem Installationsprotokoll.

Sicherheitslücken bitte **nicht** öffentlich melden, sondern wie in der [Sicherheitsrichtlinie](SECURITY.md) beschrieben.

## Ideen vorschlagen

Neue Funktionen kannst du mit der Vorlage **Idee vorschlagen** einreichen. Beschreibe kurz, welches Problem die Idee löst und wie du dir die Bedienung vorstellst.

## Änderungen einreichen (Pull Request)

1. Repository forken und einen eigenen Branch anlegen.
2. Änderungen im Ordner `WingetUpdater V…/` vornehmen.
3. Testen (siehe unten) und einen Pull Request mit der Vorlage öffnen.

### Technische Regeln

- **Keine Zusatzsoftware:** Das Tool muss mit dem in Windows enthaltenen **Windows PowerShell 5.1** laufen – keine Module, keine Installation.
- **Nur lokal:** Der Server lauscht ausschließlich auf `localhost`; der Zufallsschlüssel für jeden Aufruf bleibt erhalten.
- **Nichts ungefragt:** Installationen nur nach Bestätigung im Browser.
- **Kodierung und Zeilenenden:**
  - `.ps1`: UTF-8 **mit** BOM, Windows-Zeilenenden (CRLF)
  - `.html`, `.txt`, `.cmd`: UTF-8 ohne BOM, CRLF
  - `README.md` und andere Markdown-Dateien: LF
- **Oberfläche:** Texte in der Oberfläche sind auf Deutsch.

### Testen

- Mit `Start-WingetUpdater.cmd` starten und prüfen: Suche, Auswahl, Installation, Blockliste, Beenden.
- Bei Änderungen am Installationsablauf bitte mit einem Programm testen, bei dem ein Update ungefährlich ist.
- Im Pull Request kurz beschreiben, was und wie du getestet hast.

## Versionen

- Neue Funktionen erhöhen die zweite Stelle (V1.5 → V1.6).
- Reine Fehlerbehebungen bekommen eine dritte Stelle (V1.5 → V1.5.1).
- Eine neue Version mit Release gibt es nur, wenn sich der Download ändert. Änderungen an README oder diesen Projektdateien erscheinen ohne neue Version.

Versionsnummer, CHANGELOG und Release pflegt der Projektverantwortliche – im Pull Request musst du daran nichts ändern.

## Lizenz

Mit deinem Beitrag erklärst du dich einverstanden, dass er unter der [MIT-Lizenz](LICENSE) des Projekts veröffentlicht wird.
