# Meandune

**Meandune ist eine iPad-Notizen-App.** Derzeit ist nur das technische Grundgerüst vorhanden: eine minimale SwiftUI-Ansicht mit dem Hinweis „Meandune ist eine App.“ Es gibt noch keine Notizfunktion, kein Datenmodell und keine Speicherlogik.

## 🌟 Erste IPA und Beta-Version

Für die **erste IPA ist die Beta-Version `0.0.0.1` vorgesehen**. Nach diesem ersten Durchgang wird die Version genau einmal auf **`0.0.0.2`** erhöht; diese Erhöhung kommt in einen eigenen Pull Request und Merge.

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
- Minimaler Platzhalter-Bildschirm
- Beta-Versionsdatei und Versionswerkzeug
- Agentenregeln in [AGENTS.md](AGENTS.md)
- Automatische Code-, Struktur-, Versions- und IPA-Build-Prüfungen

## Lokal öffnen

Voraussetzungen: macOS mit Xcode 16 oder neuer.

1. `Meandune.xcodeproj` in Xcode öffnen.
2. Das Scheme **Meandune** und ein iPad-Simulator auswählen.
3. Mit **Product → Run** starten.

Es werden keine Notizen oder sonstigen App-Funktionen vorausgesetzt.

## Automatische Workflows

| Workflow | Runner | Zweck |
| --- | --- | --- |
| [Code prüfen](.github/workflows/ci.yml) | `macos-latest` | Xcode-Projekt, Plist, Versionsabgleich und Swift-Compilation für den iOS-Simulator prüfen |
| [Repository prüfen](.github/workflows/repository-checks.yml) | `ubuntu-latest` | Schneller Check von Struktur, Plist, Versionsregeln und Xcode-Referenzen |
| **[🌟 IPA für iPad bauen – Beta](.github/workflows/00-ipa.yml)** | `macos-latest` | Signiertes Beta-IPA mit Versionsdateinamen für das iPad erstellen |

Die ersten beiden Workflows laufen bei Pushes, Pull Requests und manuell. Der IPA-Workflow steht mit `00-` und ⭐ besonders hervor und läuft manuell oder bei einem Tag, das mit `v` beginnt. Signatur-Geheimnisse werden nicht in Pull-Request-Builds verwendet.

## 🌟 IPA für das iPad bauen

Eine auf einem physischen iPad installierbare `.ipa` benötigt Apples Signatur. Ein unsignierter Build oder ein Simulator-Build ist **kein** Ersatz. Der Workflow bricht deshalb kontrolliert ab, wenn die Signatur-Konfiguration fehlt.

### Was bedeutet die Signatur?

Apple muss die App für dein iPad freigeben. Du musst mir **keine Passwörter, Schlüssel oder Zertifikate schicken**. Du trägst die nötigen Werte selbst unter GitHub ein; die Anleitung dazu steht weiter unten.

### 1. Apple-Entwicklerzugang vorbereiten

- Apple Developer Program mit einem Development-Zertifikat verwenden.
- Das iPad mit seiner UDID im Developer Account registrieren.
- Ein **Development Provisioning Profile** für die Bundle-ID `com.merta-studios.Meandune` erstellen.
- Falls eine andere Bundle-ID verwendet wird, die Repository-Variable `APPLE_BUNDLE_ID` setzen und das Provisioning-Profil entsprechend anlegen. Die Bundle-ID im Xcode-Target kann ebenfalls angepasst werden.

### 2. GitHub Secrets eintragen

Unter **Repository → Settings → Secrets and variables → Actions** folgende Secrets anlegen:

| Secret | Inhalt |
| --- | --- |
| `APPLE_TEAM_ID` | Team-ID des Apple Developer Accounts |
| `APPLE_CERTIFICATE_P12_BASE64` | Base64-Text der `.p12`-Datei des Development-Zertifikats einschließlich privatem Schlüssel |
| `APPLE_CERTIFICATE_PASSWORD` | Passwort der `.p12`-Datei |
| `APPLE_PROVISIONING_PROFILE_BASE64` | Base64-Text des Development `.mobileprovision`-Profils |

Die Base64-Werte als einzeiligen Text angeben. Auf einem Mac beispielsweise:

```sh
base64 -i Zertifikat.p12 | tr -d '\r\n' > zertifikat.b64
base64 -i Profil.mobileprovision | tr -d '\r\n' > profil.b64
```

Zertifikate, Profile und deren decodierte Dateien nie ins Repository committen; `.gitignore` schützt die üblichen Dateitypen.

Optional kann die nicht sensible Repository-Variable `APPLE_BUNDLE_ID` gesetzt werden. Ohne sie verwendet der Workflow `com.merta-studios.Meandune`.

### 3. Build starten und installieren

1. In GitHub **Actions → 🌟 IPA für iPad bauen – Beta → Run workflow** auswählen.
2. Nach erfolgreichem Lauf das Artifact **Meandune-iPad-Beta-<Version>** herunterladen. Die IPA-Datei trägt ebenfalls die Version, beispielsweise `Meandune-0.0.0.1.ipa`. Bei einem `v*`-Tag wird das IPA zusätzlich als Datei im GitHub Release bereitgestellt.
3. Das signierte IPA über **Xcode → Window → Devices and Simulators**, Apple Configurator oder ein MDM-System auf dem iPad installieren. Für Development-Builds kann auf dem iPad der Entwicklermodus aktiviert und das Gerät neu gestartet werden müssen.

Ein einfaches Drag-and-drop einer `.ipa` auf das iPad ist nicht ausreichend. Ohne gültiges Apple-Entwicklerprofil kann dieser Workflow bewusst keine installierbare Datei erzeugen.

## Agentenarbeit

Die Regeln für alle Agenten stehen in [AGENTS.md](AGENTS.md). Sie verlangen bei mehreren Auftragspunkten eine vollständige, codebelegte Analyse vor jeder Änderung, ausreichend Zeit statt Hetze, die zwingende Beta-Versionserhöhung nur in der letzten Zahl, die exakte Wiederherstellung ausdrücklich genannter Versionen sowie nach erfolgreichem Abschluss einen Pull Request und Merge. Copilot erhält einen Verweis über [.github/copilot-instructions.md](.github/copilot-instructions.md).
