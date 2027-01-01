# Agentenregeln für Meandune

## Projektziel

Meandune ist eine **iPad-Notizen-App**. Derzeit ist nur das technische Grundgerüst vorhanden. Es gibt bewusst noch keine Notizfunktion, kein Datenmodell und keine Speicherlogik. Neue Funktionen werden nur auf ausdrücklichen Auftrag hin implementiert.

## Grundprinzipien

- Den zugewiesenen Branch verwenden und nicht ohne ausdrückliche Anweisung zu einem anderen Branch wechseln.
- Vor dem Arbeiten die relevanten Projektdateien vollständig lesen, einschließlich Build-, Test- und Release-Konfiguration.
- Keine Geheimnisse, Zertifikate, Provisioning-Profile oder generierten IPA-Dateien ins Repository committen.
- Lokale Builds erfolgen mit Xcode. Eine optionale Installation erfolgt manuell mit **Sideloadly unter Windows**; Apple-Zugangsdaten gehören nicht ins Repository.
- **Verbindliches Workflow-Verbot:** Es dürfen keine neuen CI-, Test-, Diagnose- oder Repository-Workflows erstellt werden. Für automatisierte Builds und Releases ist ausschließlich der bereits bestehende `.github/workflows/00-ipa.yml` zu verwenden. Andere Workflows sind zu entfernen und dürfen nicht wiederhergestellt werden; auch keine zusätzlichen Diagnose- oder Test-Trigger/Tags dafür anlegen.
- Ergebnisse ehrlich ausweisen: Was wurde ausgeführt, was nicht und warum?

## Icons

- Für die App dürfen ausschließlich eigene Icons aus [merta-studios/MeanduneAssets](https://github.com/merta-studios/MeanduneAssets) verwendet werden. Apple-eigene Icons, SF Symbols und andere von Apple bereitgestellte Icons sind verboten.
- Eigene SwiftUI-Formen für Greifer, Strichstärken und Farbpunkte sind erlaubt. Für ein Icon, das im Icon-Repository noch nicht verfügbar ist, ist ausschließlich der dort bereitgestellte `PlatzhalterIcon.PNG` zu verwenden – niemals ein Apple-Icon als Ersatz.

## Schriftart (strikt)

- **Einzige erlaubte Schriftart der gesamten App ist die über `AppTypography` ausgewählte Schriftfamilie (Helvetica Neue).** Jede Textdarstellung verwendet ausschließlich `AppTypography.font(size:)` / `AppTypography.uiFont(size:)` (bzw. die bestehenden Ableitungen daraus).
- Verboten sind SwiftUI-Dynamic-Type-Textstile (`.font(.caption)`, `.font(.body)`, `.headline`, `.footnote` usw.), `.font(.system(...))` und jede andere direkte Font-Wahl außerhalb von `AppTypography`. Einzige Ausnahme ist der dokumentierte letzte Fallback in `AppTypography` selbst für Geräte ohne Helvetica Neue.
- Neue Texte, Hinweisfenster und UIKit-Labels folgen dieser Regel ausnahmslos (0.0.0.48, Owner-Vorgabe).

## Pflichtablauf bei Änderungsaufträgen mit mehreren Punkten

Jeder solche Auftrag wird vollständig durcharbeitet. Ein früher Abbruch nach dem ersten Fund ist nicht zulässig.

1. **Auftrag zerlegen:** Alle genannten Punkte und Bugs als eigene Checkliste führen. Auch implizite Folgen und Querverweise einbeziehen.
2. **Code untersuchen:** Vor jeder Änderung alle verantwortlichen Stellen suchen und die betroffenen Dateien, Aufrufketten, Tests und Konfigurationen vollständig lesen.
3. **Code-Belege erstellen:** Für jeden Punkt die verantwortliche Stelle mit Datei, Zeile oder Symbol, kurzem Codeausschnitt und einer nachvollziehbaren Erklärung festhalten. Bei Bugs zusätzlich Ist-Verhalten, Soll-Verhalten und Reproduktionsweg oder Logs dokumentieren, sofern verfügbar.
4. **Erst dann ändern:** Erst wenn alle Punkte und ihre verantwortlichen Stellen gefunden und mit Code-Belegen analysiert sind, werden die Änderungen umgesetzt. Keine spekulativen oder nur oberflächlich geprüften Änderungen.
5. **Gründlich statt hetzen:** So viel Zeit wie nötig einplanen. Nicht nach dem ersten möglichen Fix aufhören und nicht durchhetzen. Wechselwirkungen, Randfälle und bereits vorhandene Muster prüfen.
6. **Änderungen absichern:** Relevante Tests und lokale Builds ausführen. Tests bei Bedarf ergänzen oder anpassen. Nicht ausführbare Prüfungen ausdrücklich als solche kennzeichnen. Für einen Release kann der einzige verbleibende IPA-Workflow verwendet werden.
7. **Abschlusskontrolle:** Alle ursprünglichen Punkte erneut gegen die Code-Belege prüfen und sicherstellen, dass keine Punktliste offen bleibt.

## Beta-Version und zwingende Erhöhung

Meandune bleibt **Beta**, bis der Eigentümer ausdrücklich anordnet, dass sich die Regeln ändern sollen.

- Die kanonische Version steht in `VERSION` und hat immer das Format **`0.0.0.N`**. Die ersten drei Zahlen bleiben während der Beta ausschließlich `0`.
- Die initiale Einrichtung startet mit **`0.0.0.1`**. `N` ist eine positive Ganzzahl ohne führende Nullen.
- Nach jedem folgenden regulären abgeschlossenen Durchgang wird **genau einmal** die letzte Zahl um eins erhöht: `0.0.0.1` wird zu `0.0.0.2`, `0.0.0.299` zu `0.0.0.300`. Es gibt keine künstliche Obergrenze für `N`.
- Niemals wird während der Beta eine Zahl vor der letzten erhöht. Auch bei großen Versionszahlen bleiben die ersten drei Positionen `0.0.0`.
- Zuerst werden etwaige für den Durchgang gewünschten IPAs mit der aktuellen Version gebaut. Danach wird mit `python3 scripts/version.py bump` genau eine Erhöhung durchgeführt. Diese Versionserhöhung ist Bestandteil des finalen Pull Requests und Merges.
- `VERSION`, `MARKETING_VERSION` und `CURRENT_PROJECT_VERSION` in Debug und Release müssen synchron bleiben. Verwende dafür das Versionsskript und prüfe mit `python3 scripts/version.py check`.

## Exakte Wiederherstellung einer alten Version

Eine Wiederherstellung erfolgt nur auf ausdrücklichen Befehl des Eigentümers und nur mit der **exakt vollständigen Versionsnummer**, zum Beispiel `0.0.0.7`.

- Die Version wird mit `python3 scripts/version.py restore 0.0.0.7` exakt wiederhergestellt; der Agent errät oder wählt keine andere Version.
- Die Wiederherstellung ist eine ausdrückliche Ausnahme von der automatischen Erhöhung: Die genannte Version bleibt nach diesem Wiederherstellungsauftrag exakt stehen. Die nächste reguläre Erhöhung erfolgt erst beim nächsten regulären Durchgang.
- Danach muss `python3 scripts/version.py check` erfolgreich sein und der Pull Request die wiederhergestellte Version nachweisen.

## Pull Request und Merge

Nach erfolgreichem Abschluss eines Änderungsauftrags ist **zwingend ein Pull Request gegen `main` und anschließend das Mergen** durchzuführen, sofern der Eigentümer nicht ausdrücklich etwas anderes anordnet. Vor dem Merge müssen die relevanten lokalen Checks erfolgreich sein; ungetestete oder rote Änderungen werden nicht gemergt. Der IPA-Workflow wird separat für das Release ausgeführt.

Die Pull-Request-Beschreibung enthält die Checkliste der Auftragspunkte, die Code-Belege, die Versionsnummer und die ausgeführten Prüfungen.
