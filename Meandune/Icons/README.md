# Icons der Werkzeugleiste

Quelle: [merta-studios/MeanduneAssets](https://github.com/merta-studios/MeanduneAssets).
Die verwendeten SVGs liegen unverändert in `Source/`. Die PNG-Dateien im
Xcode-Asset-Katalog sind transparente 1x/2x/3x-Renditions dieser SVGs und sind
als Template Images angelegt. Es werden keine Apple-SF-Symbole verwendet.

## Haupt-Tools

1. Stift — `stift.svg`
2. Radierer — `radierer-teil.svg`
3. Lasso — `lasso-frei.svg`
4. Textmarker — `textmarker.svg`
5. Formen — `formen.svg`
6. Text — `text.svg`
7. Extras — `zubehoer.svg`
8. Plus — `plus.svg`

Rückgängig und Vorgängig verwenden `rueckgaengig.svg` beziehungsweise
`wiederholen.svg`.

## Neben-Tools

Füller (`fueller.svg`), Fineliner (`kugelschreiber.svg`), Pinsel
(`pinsel.svg`), Marker (`textmarker.svg`), Bleistift (`buntstift.svg`), Tape
(`klebeband.svg`) und Laser Pointer (`laserpointer.svg`).

Der bereitgestellte `PlatzhalterIcon.PNG` ist als `platzhalter` im Asset-Katalog
enthalten und dient als Laufzeit-Fallback, falls ein künftiges Icon-Asset fehlt.
Greifer, Strichstärken und Farbpunkte werden als eigene SwiftUI-Formen gezeichnet.
