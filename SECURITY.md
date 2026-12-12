# Sicherheitsrichtlinie

## Unterstützte Versionen

Sicherheitsprobleme werden nur in der jeweils **neuesten Version** behoben. Bitte prüfe vor einer Meldung, ob das Problem auch mit dem aktuellen [Release](https://github.com/runFinn/winget-updater/releases/latest) auftritt.

| Version | Unterstützt |
|---|---|
| Neueste Version (siehe Releases) | ✅ |
| Ältere Versionen | ❌ |

## Sicherheitslücke melden

Bitte melde Sicherheitslücken **nicht** in einem öffentlichen Issue, sondern vertraulich über GitHub:

1. Im Repository den Reiter **Security** öffnen.
2. **Report a vulnerability** wählen.
3. Beschreiben, was passiert, wie es sich nachstellen lässt, welche Version betroffen ist und welche Folgen es haben kann.

Die Meldung ist nur für dich und den Projektverantwortlichen sichtbar. Du bekommst so bald wie möglich eine Rückmeldung. Ist die Lücke bestätigt, wird sie in einer neuen Version behoben und danach im CHANGELOG und im Release genannt – auf Wunsch mit Nennung deines Namens.

## Was ist eine Sicherheitslücke?

Das Tool startet einen lokalen Webserver und kann Programme mit Administratorrechten aktualisieren. Besonders wichtig sind daher zum Beispiel:

- Zugriff auf den Server von außerhalb des eigenen PCs (er soll nur auf `localhost` erreichbar sein).
- Umgehen des Zufallsschlüssels, etwa durch fremde Webseiten im Browser.
- Ausführen eigener Befehle oder Installieren von Paketen ohne Bestätigung.
- Ändern von Dateien außerhalb des Programmordners.

Probleme in winget selbst oder in den installierten Programmen bitte direkt an Microsoft bzw. den jeweiligen Hersteller melden.
