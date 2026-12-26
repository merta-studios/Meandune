# Design-Anleitung: iPad Icon Pack (Stand v9)

## Grundregeln
- Raster 24×24 (`viewBox="0 0 24 24"`), Zeichnung etwa zwischen 2 und 22.
- Outline-Stil, einfarbig. Strichstärke **1.25** für alle Linien, `round` Linecap und Linejoin.
- Keine Flächentöne, Schatten, Verläufe oder Hintergrundboxen.
- Füllung nur für kleine Akzente (Buntstiftspitze, Laserpunkt, Bildinhalt) und die schräg geschnittene Linie beim Präzisions-Radierer.
- Ruhig und schlicht: eine Idee pro Icon, keine Deko-Striche.
- Farbe in Einzeldateien `#000` (in der App als Template einfärben). Übersicht: `#2b2b2e` auf `#F7F7F5`.

## Stifte
- Senkrecht und symmetrisch um x=12 konstruieren (Spitze unten), dann `rotate(45 12 12)`: Spitze zeigt nach unten links.
- Kugelschreiber: Druckknopf, schlanker Schaft, seitlicher Clip, Kegelspitze mit Mine.
- Füller: ungefülltes Rechteck oben, Feder mit Schlitz und Loch.
- Pinsel: nach oben schlanker Stiel, Zwinge, geschwungene Borsten.
- Textmarker (`rotate(45)` wie alle Stifte; Spitze lokal im 45°-Winkel schneiden, Korpus kompakt halten): langer Korpus mit runden oberen Ecken, zwei Querstriche als Band, symmetrisch nach innen geschwungener Kopf, schmale Spitze mit auf dem Bildschirm waagerechter Unterkante. Keine Markierlinie, nichts gefüllt. Die Ecke unten links an der Spitze ist abgerundet.

## Radierer (alle drei mit identischem Körper)
- 45° schräg, abgenutzt, flache Unterkante bei y=18 von x=9 bis 12, eine Trennlinie für die Hülle.
- Ecke unten links (frei) **rund**; die beiden Ecken an der Unterkante **eckig**.
- Linien so dick wie alle anderen, ohne Abstand auf y=18.
- Strich: durchgehende gerade Linie.
- Teil: Lücke unter dem abgenutzten Teil (innere Enden bei x=5.3 und 15.7), Enden rund.
- Präzision: wie Teil, aber mit etwas kleinerer Lücke; die inneren Enden 45° schräg geschnitten (Lücke oben breiter, passend zu den Radiererflanken). Kein Bogen.

## Übrige Icons
- Lasso: gestrichelte Ellipse mit Schlaufe und Schwanz; Box-Lasso: gestricheltes abgerundetes Quadrat.
- Formen: nur ein abgerundetes Dreieck.
- Extras/Zubehör: zwei vierzackige Sterne mit eingezogenen Seiten (groß unten links, klein oben rechts).
- Laserpointer: rundum abgerundete Kapsel, Taste, kurzer Strahl, Punkt.
- Klebeband: Rolle mit herausschauendem, gezacktem Streifen.
- Text: Serifen-T. Plus: nur ein Kreuz. Bild: Rahmen mit Sonne und Berg. Rückgängig/Wiederholen: gespiegelte Hakenpfeile.

## Arbeitsweise
1. Nur in `generate_icons.py` ändern, dann ausführen.
2. Nur die genannten Icons ändern, alle anderen unverändert lassen.
3. Referenzbilder zeigen die Idee: sauber und symmetrisch neu konstruieren, nicht nachzeichnen.
4. Ergebnis möglichst gerendert prüfen, besonders in 24–32 pt.

## Xcode
SVGs in den Asset-Katalog ziehen, „Preserve Vector Data“ an, „Render As: Template Image“.
