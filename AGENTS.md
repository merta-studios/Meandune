# Agentenregeln für Meandune

## Projektziel

Meandune ist eine **iPad-Notizen-App**. Derzeit ist nur das technische Grundgerüst vorhanden. Es gibt bewusst noch keine Notizfunktion, kein Datenmodell und keine Speicherlogik. Neue Funktionen werden nur auf ausdrücklichen Auftrag hin implementiert.

## Grundprinzipien

- Den zugewiesenen Branch verwenden und nicht ohne ausdrückliche Anweisung zu einem anderen Branch wechseln.
- Vor dem Arbeiten die relevanten Projektdateien vollständig lesen, einschließlich Build-, Test- und Release-Konfiguration.
- Keine Geheimnisse, Zertifikate, Provisioning-Profile oder generierten IPA-Dateien ins Repository committen.
- Ergebnisse ehrlich ausweisen: Was wurde ausgeführt, was nicht und warum?

## Pflichtablauf bei Änderungsaufträgen mit mehreren Punkten

Jeder solche Auftrag wird vollständig durcharbeitet. Ein früher Abbruch nach dem ersten Fund ist nicht zulässig.

1. **Auftrag zerlegen:** Alle genannten Punkte und Bugs als eigene Checkliste führen. Auch implizite Folgen und Querverweise einbeziehen.
2. **Code untersuchen:** Vor jeder Änderung alle verantwortlichen Stellen suchen und die betroffenen Dateien, Aufrufketten, Tests und Konfigurationen vollständig lesen.
3. **Code-Belege erstellen:** Für jeden Punkt die verantwortliche Stelle mit Datei, Zeile oder Symbol, kurzem Codeausschnitt und einer nachvollziehbaren Erklärung festhalten. Bei Bugs zusätzlich Ist-Verhalten, Soll-Verhalten und Reproduktionsweg oder Logs dokumentieren, sofern verfügbar.
4. **Erst dann ändern:** Erst wenn alle Punkte und ihre verantwortlichen Stellen gefunden und mit Code-Belegen analysiert sind, werden die Änderungen umgesetzt. Keine spekulativen oder nur oberflächlich geprüften Änderungen.
5. **Gründlich statt hetzen:** So viel Zeit wie nötig einplanen. Nicht nach dem ersten möglichen Fix aufhören und nicht durchhetzen. Wechselwirkungen, Randfälle und bereits vorhandene Muster prüfen.
6. **Änderungen absichern:** Relevante Tests, Builds und Workflows ausführen. Tests bei Bedarf ergänzen oder anpassen. Nicht ausführbare Prüfungen ausdrücklich als solche kennzeichnen.
7. **Abschlusskontrolle:** Alle ursprünglichen Punkte erneut gegen die Code-Belege prüfen und sicherstellen, dass keine Punktliste offen bleibt.

## Pull Request und Merge

Nach erfolgreichem Abschluss eines Änderungsauftrags ist **zwingend ein Pull Request gegen `main` und anschließend das Mergen** durchzuführen. Vor dem Merge müssen die relevanten Checks erfolgreich sein; ungetestete oder rote Änderungen werden nicht gemergt. Eine ausdrückliche andere Anweisung des Eigentümers hat Vorrang.

Die Pull-Request-Beschreibung enthält die Checkliste der Auftragspunkte, die Code-Belege und die ausgeführten Prüfungen.
