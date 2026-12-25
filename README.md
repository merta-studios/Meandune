# Meandune

**Meandune ist eine iPad-Notizen-App.** Derzeit ist nur das technische Grundgerüst vorhanden: eine minimale SwiftUI-Ansicht mit dem Hinweis „Meandune ist eine App.“ Es gibt noch keine Notizfunktion, kein Datenmodell und keine Speicherlogik.

## Enthaltenes Grundgerüst

- Xcode-Projekt `Meandune.xcodeproj` mit einem gemeinsamen Scheme
- SwiftUI-App-Target, ausschließlich für iPad konfiguriert
- Deployment Target iOS 16.0
- Minimaler Platzhalter-Bildschirm
- Agentenregeln in [AGENTS.md](AGENTS.md)
- Automatische Code-, Struktur- und IPA-Build-Prüfungen

## Lokal öffnen

Voraussetzungen: macOS mit Xcode 16 oder neuer.

1. `Meandune.xcodeproj` in Xcode öffnen.
2. Das Scheme **Meandune** und ein iPad-Simulator auswählen.
3. Mit **Product → Run** starten.

Es werden keine Notizen oder sonstigen App-Funktionen vorausgesetzt.

## Automatische Workflows

| Workflow | Runner | Zweck |
| --- | --- | --- |
| [Code prüfen](.github/workflows/ci.yml) | `macos-latest` | Xcode-Projekt, Plist und Swift-Compilation für den iOS-Simulator prüfen |
| [Repository prüfen](.github/workflows/repository-checks.yml) | `ubuntu-latest` | Schneller, abhängigkeitsfreier Check von Struktur, Plist und Xcode-Referenzen |
| **[IPA für iPad bauen](.github/workflows/ipa.yml)** | `macos-latest` | Signiertes Development-Archiv und installbare `.ipa` für das iPad erstellen |

Die ersten beiden Workflows laufen bei Pushes, Pull Requests und manuell. Der IPA-Workflow läuft manuell oder bei einem Tag, das mit `v` beginnt. Signatur-Geheimnisse werden dabei nicht in Pull-Request-Builds verwendet.

## ⭐ IPA für das iPad bauen

Eine auf einem physischen iPad installierbare `.ipa` benötigt eine gültige Apple-Signatur. Ein unsigned Build oder ein Simulator-Build ist **kein** Ersatz. Der Workflow bricht deshalb kontrolliert ab, wenn die Signatur-Konfiguration fehlt.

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

1. In GitHub **Actions → IPA für iPad bauen → Run workflow** auswählen.
2. Nach erfolgreichem Lauf das Artifact **Meandune-iPad-IPA** herunterladen. Bei einem `v*`-Tag wird das IPA zusätzlich als Datei im GitHub Release bereitgestellt.
3. Das signierte IPA über **Xcode → Window → Devices and Simulators**, Apple Configurator oder ein MDM-System auf dem iPad installieren. Für Development-Builds kann auf dem iPad der Entwicklermodus aktiviert und das Gerät neu gestartet werden müssen.

Ein einfaches Drag-and-drop einer `.ipa` auf das iPad ist nicht ausreichend. Ohne gültiges Apple-Entwicklerprofil kann dieser Workflow bewusst keine installierbare Datei erzeugen.

## Agentenarbeit

Die Regeln für alle Agenten stehen in [AGENTS.md](AGENTS.md). Sie verlangen bei mehreren Auftragspunkten eine vollständige, codebelegte Analyse vor jeder Änderung, ausreichend Zeit statt Hetze sowie nach erfolgreichem Abschluss einen Pull Request und Merge. Copilot erhält einen Verweis über [.github/copilot-instructions.md](.github/copilot-instructions.md).
