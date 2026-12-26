# Meandune

**Meandune ist eine iPad-Notizen-App.** Derzeit ist das technische Grundgerüst mit einer schwebenden, interaktiven Werkzeugleiste vorhanden. Es gibt noch keine Notizfunktion, Zeichnen, Datenmodell oder Speicherlogik. Haupt- und Neben-Tools werden unabhängig ausgewählt; Rückgängig/Vorgängig und die Verwendung der Tools auf einer Zeichenfläche sind für diesen Schritt noch nicht verbunden.

## 🌟 Erste IPA und Beta-Version

Die erste IPA mit der Werkzeugleiste wurde mit der Beta-Version **`0.0.0.1`** gebaut. Nach jedem regulär abgeschlossenen Durchgang wird die letzte Versionszahl genau einmal erhöht; diese Erhöhung ist Bestandteil des finalen Pull Requests und Merges.

Die aktuell gültige Version steht immer in [`VERSION`](VERSION). Sie wird mit den Xcode-Einstellungen synchron gehalten.

### Beta-Regeln

- Das Format ist immer `0.0.0.N`; die ersten drei Zahlen bleiben während der Beta `0`.
- Nur die letzte Zahl wird nach jedem regulären Durchgang genau einmal um eins erhöht.
- Es gibt keine künstliche Obergrenze: Auch `0.0.0.299` wird zu `0.0.0.300`.
- Eine alte Version wird nur auf ausdrücklichen Befehl und mit der exakt genannten vollständigen Nummer wiederhergestellt.

Verwende das Versionsskript:

```sh
python3 scripts/version.py show                 # aktuelle Version anzeigen
python3 scripts/version.py bump                 # letzte Zahl um eins erhöhen
python3 scripts/version.py restore 0.0.0.1      # exakt diese Version wiederherstellen
python3 scripts/version.py check                # VERSION und Xcode synchron prüfen
```

Bei einer Wiederherstellung bleibt die ausdrücklich genannte Version exakt stehen; die automatische Erhöhung erfolgt erst beim nächsten regulären Durchgang.

## Enthaltenes Grundgerüst

- Xcode-Projekt `Meandune.xcodeproj` mit einem gemeinsamen Scheme
- SwiftUI-App-Target, ausschließlich für iPad konfiguriert
- Deployment Target iOS 16.0
- Schwebende Werkzeugleiste mit Greifer, Tools, Strichstärken und Farben
- Beta-Versionsdatei und Versionswerkzeug
- Agentenregeln in [AGENTS.md](AGENTS.md)
- Automatische Code-, Struktur-, Versions- und Sideloadly-IPA-Builds

## Eigene Icons

Die Werkzeugleiste verwendet ausschließlich eigene Icons aus [merta-studios/MeanduneIcons](https://github.com/merta-studios/MeanduneIcons). Apple-eigene Icons und SF Symbols sind nicht zulässig. Für später fehlende Icons ist der dort bereitgestellte `PlatzhalterIcon.PNG` vorgesehen; die Regel steht auch in [AGENTS.md](AGENTS.md).

## Lokal öffnen

Voraussetzungen: macOS mit Xcode 16 oder neuer.

1. `Meandune.xcodeproj` in Xcode öffnen.
2. Das Scheme **Meandune** und ein iPad-Simulator auswählen.
3. Mit **Product → Run** starten.

Es werden keine Notizen oder sonstigen App-Funktionen vorausgesetzt.

## Automatische Workflows

| Workflow | Runner | Zweck |
| --- | --- | --- |
| [Code prüfen](.github/workflows/ci.yml) | `macos-15-intel` | Xcode-Projekt, Plist, Versionsabgleich und Swift-Compilation für den iOS-Simulator prüfen |
| [Repository prüfen](.github/workflows/repository-checks.yml) | `ubuntu-latest` | Schneller Check von Struktur, Plist, Versionsregeln und Xcode-Referenzen |
| **[🌟 IPA für Sideloadly unter Windows – Beta](.github/workflows/00-ipa.yml)** | `macos-15-intel` | Ad-hoc-signierte, versionierte IPA für Sideloadly ohne Apple-Secrets erstellen |

Die ersten beiden Workflows laufen bei Pushes, Pull Requests und manuell. Der IPA-Workflow steht mit `00-` und ⭐ besonders hervor und läuft manuell oder bei einem Tag, das mit `v` beginnt.

## 🌟 IPA mit Sideloadly unter Windows

Der Workflow benötigt **keine Apple-Developer-Zertifikate, Provisioning-Profile oder GitHub-Secrets**. Er kompiliert die App ohne Developer-Signatur, vergibt eine ad-hoc-Signatur und packt die IPA. Sideloadly ersetzt diese Signatur mit deiner eigenen Apple-ID.

### Das brauchst du

- Windows und [Sideloadly](https://sideloadly.io/)
- ein USB-Kabel und dein entsperrtes iPad
- eine Apple-ID; ein kostenloses Apple-Konto reicht für den ersten Test
- auf Windows die **Web-Versionen von iTunes und iCloud von Apple**, nicht die Microsoft-Store-Versionen

### Schritt für Schritt

1. Installiere Sideloadly von der offiziellen Seite.
2. Installiere die Web-Versionen von iTunes und iCloud von Apple. Falls bereits Store-Versionen vorhanden sind, deinstalliere diese zuerst und starte Windows neu.
3. Verbinde das iPad per USB, entsperre es und tippe bei der Abfrage **Trust** beziehungsweise **Diesem Computer vertrauen**.
4. Starte nach dem Merge in GitHub **Actions → 🌟 IPA für Sideloadly unter Windows – Beta → Run workflow** und wähle dabei `main` als Branch. Alternativ startet ein `v*`-Tag den Build. Der bereits vorhandene Tag `v0.0.0.1` zeigt auf den älteren Stand und wird dafür nicht wiederverwendet.
5. Lade nach erfolgreichem Lauf das Artifact **`Meandune-Sideloadly-Beta-<Version>`** oder die Release-Datei **`Meandune-<Version>-Sideloadly.ipa`** herunter. Für die erste IPA ist das beispielsweise `Meandune-0.0.0.1-Sideloadly.ipa`.
6. Öffne Sideloadly auf dem Windows-PC und ziehe die IPA in das Fenster.
7. Wähle **Apple ID Sideload** als Installationsart, gib deine Apple-ID ein und klicke auf **Start**. Bei Zwei-Faktor-Authentifizierung gib den von Apple gelieferten Code ein.
8. Auf dem iPad öffnest du **Einstellungen → Allgemein → VPN & Gerätverwaltung**, wählst deine Apple-ID unter **Developer App** aus und tippst auf **Vertrauen**.
9. Falls iOS danach nach dem **Entwicklermodus** fragt: **Einstellungen → Datenschutz & Sicherheit → Entwicklermodus** aktivieren und das iPad neu starten.

**Wichtig:** Wähle für diese IPA **Apple ID Sideload**, nicht „Normal Install“ und nicht „Ad-hoc Sign & Install“. Die ad-hoc-Signatur dient nur der Vorbereitung; Sideloadly signiert mit deiner Apple-ID neu.

Die Bundle-ID ist standardmäßig `com.merta-studios.Meandune`. Eine abweichende, nicht sensible Repository-Variable `APPLE_BUNDLE_ID` wird vom Workflow übernommen; sie ersetzt keine Signatur-Einrichtung.

Mit einem kostenlosen Apple-Konto gilt die Signatur grundsätzlich für sieben Tage und maximal drei sideloadete Apps gleichzeitig. Sideloadly kann die App automatisch erneuern, solange der PC eingeschaltet ist und das iPad per USB oder Wi-Fi erreichbar ist. Ein bezahltes Apple-Developer-Konto verlängert die Signatur und hebt die Grenzen auf.

## Agentenarbeit

Die Regeln für alle Agenten stehen in [AGENTS.md](AGENTS.md). Sie verlangen bei mehreren Auftragspunkten eine vollständige, codebelegte Analyse vor jeder Änderung, ausreichend Zeit statt Hetze, die zwingende Beta-Versionserhöhung nur in der letzten Zahl, die exakte Wiederherstellung ausdrücklich genannter Versionen sowie nach erfolgreichem Abschluss einen Pull Request und Merge. Die Installation erfolgt mit Sideloadly unter Windows; Apple-Zugangsdaten gehören nicht ins Repository oder in den CI-Build. Copilot erhält einen Verweis über [.github/copilot-instructions.md](.github/copilot-instructions.md).
