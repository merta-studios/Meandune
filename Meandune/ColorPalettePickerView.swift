import SwiftUI
import UIKit

/// Farbwahl im Mini-Fenster der Farb-Slots (0.0.0.44, überarbeitet 0.0.0.45).
///
/// Zwei Ansichten, per Segment-Steuerung umschaltbar:
/// - **Gitter**: 12×10 Farbfelder als EIN kombiniertes, nur außen
///   abgerundetes Feld mit Schatten (kein Hintergrund-Rahmen). Erste
///   Zeile Weiß → Schwarz, darunter die zwölf Farbtöne: Sättigung
///   wächst nach unten; ab der Hälfte ist die Farbe normal, darunter
///   wird sie dunkler. Ein Antippen färbt den Slot, dessen Fenster
///   geöffnet ist; das nächstgelegene Feld trägt einen weißen oder
///   schwarzen Rahmen, je nach Helligkeit seiner Umgebung.
/// - **Spektrum**: Freie Fläche, links alle Farbtöne untereinander
///   voll gesättigt, nach rechts werden Sättigung UND Helligkeit bis
///   zu vollem Schwarz abgebaut — die Sättigung ist also als Achse
///   dargestellt. Das Gewählte ist ein gefüllter Kreis mit
///   kontrastpassendem Rand an der nächsten Spektrum-Stelle.
///
/// Der Picker beobachtet den `ToolbarColorPaletteStore` direkt
/// (ObservableObject): Änderungen am Slot werden sofort neu
/// gezeichnet — eine von außen erzeugte manuelle Binding wurde vom
/// Fenster-Host nicht neu evaluiert (0.0.0.44-Bug).
struct ColorPalettePickerView: View {
    @ObservedObject var store: ToolbarColorPaletteStore
    let option: ToolbarColorOption
    @State private var mode: Mode = .grid

    private enum Mode {
        case grid
        case spectrum
    }

    private static let columns = 12
    // MUST match makeGridColors() row count (1 gray + 8 color = 9):
    // a larger value indexed past the array and crashed the color
    // window on open (0.0.0.46, on-device crash in 0.0.0.45).
    private static let rows = 9
    private static let gridColors: [[UIColor]] = makeGridColors()

    private var color: UIColor { store.color(for: option) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Ansicht", selection: $mode) {
                Text("Gitter").tag(Mode.grid)
                Text("Spektrum").tag(Mode.spectrum)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .accessibilityLabel("Farbansicht")

            switch mode {
            case .grid:
                gridView
            case .spectrum:
                spectrumView
            }
        }
    }

    // MARK: - Gitter (ein kombiniertes Feld, Schatten statt Rahmen)

    private var gridView: some View {
        GeometryReader { proxy in
            let cell = proxy.size.width / CGFloat(Self.columns)
            let selected = nearestGridCell(to: color)
            VStack(spacing: 0) {
                ForEach(0..<Self.rows, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<Self.columns, id: \.self) { column in
                            let cellColor = Self.gridColors[row][column]
                            let isSelected = selected.row == row && selected.column == column
                            Button {
                                store.setColor(cellColor, for: option)
                            } label: {
                                Rectangle()
                                    .fill(Color(cellColor))
                                    .frame(width: cell, height: cell)
                                    .overlay(
                                        Rectangle()
                                            .stroke(
                                                isSelected
                                                    ? selectionFrameColor(for: selected)
                                                    : Color.clear,
                                                lineWidth: 3
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(hexLabel(cellColor))
                        }
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: Color.black.opacity(0.28), radius: 10, x: 0, y: 4)
        }
        .frame(height: gridHeight)
    }

    private var gridHeight: CGFloat {
        // Matches the 12:9 cell aspect at the window's content width
        // (~320pt after the 0.0.0.45 window padding): cells stay square
        // and the field fills the reserved block. The GeometryReader
        // derives the exact cell from the real width; this height is
        // the same proportion (320 × 9/12 = 240) plus rounding slack.
        248
    }

    // MARK: - Spektrum (Sättigung + Helligkeit → Schwarz)

    private var spectrumView: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let marker = nearestSpectrumPoint(to: color, in: size)
            ZStack(alignment: .topLeading) {
                Canvas { context, canvasSize in
                    let strips = 120
                    let stripWidth = canvasSize.width / CGFloat(strips)
                    for index in 0..<strips {
                        let t = (CGFloat(index) + 0.5) / CGFloat(strips)
                        let rect = CGRect(
                            x: CGFloat(index) * stripWidth,
                            y: 0,
                            width: stripWidth + 1,
                            height: canvasSize.height
                        )
                        let colors = (0...12).map { step in
                            Color(spectrumColor(hue: CGFloat(step) / 12, t: t))
                        }
                        let shading = GraphicsContext.Shading.linearGradient(
                            Gradient(colors: colors),
                            startPoint: CGPoint(x: 0, y: 0),
                            endPoint: CGPoint(x: 0, y: canvasSize.height)
                        )
                        context.fill(Path(rect), with: shading)
                    }
                }
                // Selected color: filled circle, contrast-matched rim.
                ZStack {
                    Circle()
                        .fill(Color(color))
                    Circle()
                        .stroke(
                            luminance(color) > 0.55 ? Color.black : Color.white,
                            lineWidth: 2.5
                        )
                }
                .frame(width: 30, height: 30)
                .shadow(color: Color.black.opacity(0.35), radius: 4, x: 0, y: 1)
                .offset(x: marker.x - 15, y: marker.y - 15)
                .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: Color.black.opacity(0.28), radius: 10, x: 0, y: 4)
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        setSpectrumColor(at: value.location, in: size)
                    }
            )
            .accessibilityLabel("Spektrum")
        }
        .frame(height: 272)
    }

    /// One spectrum field color: hue around, saturation AND brightness
    /// both fall from 1 (left) to 0 (right, full black) — saturation is
    /// represented as the horizontal axis (0.0.0.45).
    private func spectrumColor(hue: CGFloat, t: CGFloat) -> UIColor {
        let clamped = min(max(t, 0), 1)
        return UIColor(
            hue: hue,
            saturation: 1 - clamped,
            brightness: 1 - clamped,
            alpha: 1
        )
    }

    private func setSpectrumColor(at point: CGPoint, in size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        let t = min(max(point.x / size.width, 0), 1)
        let hue = min(max(point.y / size.height, 0), 0.999)
        store.setColor(spectrumColor(hue: hue, t: t), for: option)
    }

    /// Nearest point of the spectrum field for the current slot color,
    /// sampled on a coarse grid.
    private func nearestSpectrumPoint(to target: UIColor, in size: CGSize) -> CGPoint {
        guard size.width > 0, size.height > 0 else { return .zero }
        let targetRGB = rgb(target)
        var best = (distance: CGFloat.greatestFiniteMagnitude, x: CGFloat(0), y: CGFloat(0))
        let steps = 49
        for xi in 0..<steps {
            let t = CGFloat(xi) / CGFloat(steps - 1)
            for yi in 0..<steps {
                let hue = CGFloat(yi) / CGFloat(steps - 1)
                let field = rgb(spectrumColor(hue: hue, t: t))
                let d = squaredDistance(field, targetRGB)
                if d < best.distance {
                    best = (d, t * size.width, hue * size.height)
                }
            }
        }
        return CGPoint(
            x: min(max(best.x, 15), size.width - 15),
            y: min(max(best.y, 15), size.height - 15)
        )
    }

    // MARK: - Farbmathematik

    private static func makeGridColors() -> [[UIColor]] {
        var rows: [[UIColor]] = []
        // Row 1: Weiß → Schwarz in zwölf Stufen.
        rows.append((0..<columns).map { column in
            UIColor(white: 1 - CGFloat(column) / CGFloat(columns - 1), alpha: 1)
        })
        // Rows below: hues across; saturation grows downward; from the
        // middle the color is normal, below it gets darker (0.0.0.45).
        for row in 1..<9 { // 1 gray row + 8 color rows
            let colorRow = row - 1            // 0...8 below the gray row
            let t = CGFloat(colorRow) / 8     // 0 top → 1 bottom
            let saturation = 0.20 + 0.80 * t
            let brightness: CGFloat = colorRow <= 4
                ? 1
                : 1 - 0.55 * (CGFloat(colorRow - 4) / 4)
            rows.append((0..<columns).map { column in
                UIColor(
                    hue: CGFloat(column) / CGFloat(columns),
                    saturation: saturation,
                    brightness: brightness,
                    alpha: 1
                )
            })
        }
        return rows
    }

    private func nearestGridCell(to target: UIColor) -> (row: Int, column: Int) {
        let targetRGB = rgb(target)
        var best = (distance: CGFloat.greatestFiniteMagnitude, row: 0, column: 0)
        for row in 0..<Self.gridColors.count {
            for column in 0..<Self.columns {
                let d = squaredDistance(rgb(Self.gridColors[row][column]), targetRGB)
                if d < best.distance {
                    best = (d, row, column)
                }
            }
        }
        return (best.row, best.column)
    }

    /// White frame on dark surroundings, black frame on bright ones —
    /// judged by the average luminance of the neighboring cells.
    private func selectionFrameColor(for cell: (row: Int, column: Int)) -> Color {
        var luminanceSum: CGFloat = 0
        var count = 0
        for (dr, dc) in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
            let r = cell.row + dr
            let c = cell.column + dc
            guard r >= 0, r < Self.rows, c >= 0, c < Self.columns else { continue }
            luminanceSum += luminance(Self.gridColors[r][c])
            count += 1
        }
        guard count > 0 else { return .white }
        return luminanceSum / CGFloat(count) > 0.55 ? Color.black : Color.white
    }

    private func rgb(_ color: UIColor) -> (CGFloat, CGFloat, CGFloat) {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (r, g, b)
    }

    private func squaredDistance(
        _ a: (CGFloat, CGFloat, CGFloat),
        _ b: (CGFloat, CGFloat, CGFloat)
    ) -> CGFloat {
        let dr = a.0 - b.0
        let dg = a.1 - b.1
        let db = a.2 - b.2
        return dr * dr + dg * dg + db * db
    }

    private func luminance(_ color: UIColor) -> CGFloat {
        let c = rgb(color)
        return 0.299 * c.0 + 0.587 * c.1 + 0.114 * c.2
    }

    private func hexLabel(_ color: UIColor) -> String {
        let c = rgb(color)
        return String(
            format: "#%02X%02X%02X",
            Int((c.0 * 255).rounded()),
            Int((c.1 * 255).rounded()),
            Int((c.2 * 255).rounded())
        )
    }
}
