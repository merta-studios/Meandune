import SwiftUI
import UIKit

/// Farbwahl im Mini-Fenster der Farb-Slots (0.0.0.44, Eigentümer-Wunsch).
///
/// Zwei Ansichten, per Segment-Steuerung umschaltbar:
/// - **Gitter**: 12×10 Farbfelder in einem abgerundeten Rechteck. Erste
///   Zeile Weiß → Schwarz, darunter die zwölf Farbtöne mit nach unten
///   wachsender Sättigung. Ein Antippen färbt den Slot, dessen Fenster
///   geöffnet ist. Das aktuell gewählte Feld (bei Nicht-Treffern das
///   nächstgelegene) trägt einen weißen oder schwarzen Rahmen, je nach
///   Helligkeit seiner Umgebung.
/// - **Spektrum**: Freie Fläche, links alle Farbtöne untereinander in
///   voller Sättigung, nach rechts zu vollem Schwarz. Das Gewählte ist
///   ein gefüllter Kreis mit kontrastpassendem Rand an der nächsten
///   Stelle des Spektrums. Ziehen/Antippen färbt den Slot direkt.
struct ColorPalettePickerView: View {
    @Binding var color: UIColor
    @State private var mode: Mode = .grid

    private enum Mode {
        case grid
        case spectrum
    }

    private static let columns = 12
    private static let rows = 10
    private static let gridColors: [[UIColor]] = makeGridColors()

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

    // MARK: - Gitter

    private var gridView: some View {
        GeometryReader { proxy in
            let spacing: CGFloat = 3
            let innerWidth = max(0, proxy.size.width - 20)
            let cell = floor((innerWidth - CGFloat(Self.columns - 1) * spacing) / CGFloat(Self.columns))
            let selected = nearestGridCell(to: color)
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.secondary.opacity(0.10))
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.secondary.opacity(0.22), lineWidth: 1)
                VStack(spacing: spacing) {
                    ForEach(0..<Self.rows, id: \.self) { row in
                        HStack(spacing: spacing) {
                            ForEach(0..<Self.columns, id: \.self) { column in
                                let cellColor = Self.gridColors[row][column]
                                let isSelected = selected.row == row && selected.column == column
                                Button {
                                    color = cellColor
                                } label: {
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .fill(Color(cellColor))
                                        .frame(width: cell, height: cell)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                                .stroke(
                                                    isSelected
                                                        ? selectionFrameColor(for: selected)
                                                        : Color.clear,
                                                    lineWidth: 2.5
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(hexLabel(cellColor))
                            }
                        }
                    }
                }
                .padding(10)
            }
        }
        .frame(height: gridHeight)
    }

    private var gridHeight: CGFloat {
        // Cell size is derived from the width in gridView; this fixed
        // height only reserves the same 12:10-aspect block so the
        // window does not jump when toggling views. The grid centers
        // itself vertically inside via GeometryReader's default.
        292
    }

    // MARK: - Spektrum

    private var spectrumView: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let marker = nearestSpectrumPoint(to: color, in: size)
            ZStack(alignment: .topLeading) {
                // All hues stacked under each other, full saturation.
                LinearGradient(
                    colors: spectrumHueStops,
                    startPoint: .top,
                    endPoint: .bottom
                )
                // Toward the right: fade to full black.
                LinearGradient(
                    colors: [Color.black.opacity(0), Color.black],
                    startPoint: .leading,
                    endPoint: .trailing
                )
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
                .frame(width: 26, height: 26)
                .offset(x: marker.x - 13, y: marker.y - 13)
                .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.secondary.opacity(0.22), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        setSpectrumColor(at: value.location, in: size)
                    }
            )
            .accessibilityLabel("Spektrum")
        }
        .frame(height: 292)
    }

    private var spectrumHueStops: [Color] {
        (0...12).map { Color(UIColor(hue: CGFloat($0) / 12, saturation: 1, brightness: 1, alpha: 1)) }
    }

    private func setSpectrumColor(at point: CGPoint, in size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        let t = min(max(point.x / size.width, 0), 1)
        let hue = min(max(point.y / size.height, 0), 0.999)
        color = UIColor(hue: hue, saturation: 1, brightness: 1 - t, alpha: 1)
    }

    /// Nearest point of the spectrum field (hue × brightness-to-black)
    /// for the current slot color, sampled on a coarse grid.
    private func nearestSpectrumPoint(to target: UIColor, in size: CGSize) -> CGPoint {
        guard size.width > 0, size.height > 0 else { return .zero }
        let targetRGB = rgb(target)
        var best = (distance: CGFloat.greatestFiniteMagnitude, x: CGFloat(0), y: CGFloat(0))
        let steps = 49
        for xi in 0..<steps {
            let t = CGFloat(xi) / CGFloat(steps - 1)
            for yi in 0..<steps {
                let hue = CGFloat(yi) / CGFloat(steps - 1)
                let field = rgb(UIColor(hue: hue, saturation: 1, brightness: 1 - t, alpha: 1))
                let d = squaredDistance(field, targetRGB)
                if d < best.distance {
                    best = (d, t * size.width, hue * size.height)
                }
            }
        }
        return CGPoint(
            x: min(max(best.x, 13), size.width - 13),
            y: min(max(best.y, 13), size.height - 13)
        )
    }

    // MARK: - Farbmathematik

    private static func makeGridColors() -> [[UIColor]] {
        var rows: [[UIColor]] = []
        // Erste Zeile: Weiß → Schwarz in zwölf Stufen.
        rows.append((0..<columns).map { column in
            UIColor(white: 1 - CGFloat(column) / CGFloat(columns - 1), alpha: 1)
        })
        // Darunter die zwölf Farbtöne, Sättigung wächst nach unten.
        for row in 1..<rowsCount {
            let saturation = 0.12 + 0.88 * CGFloat(row - 1) / CGFloat(rowsCount - 2)
            rows.append((0..<columns).map { column in
                UIColor(
                    hue: CGFloat(column) / CGFloat(columns),
                    saturation: saturation,
                    brightness: 1,
                    alpha: 1
                )
            })
        }
        return rows
    }

    private static var rowsCount: Int { rows }

    private func nearestGridCell(to target: UIColor) -> (row: Int, column: Int) {
        let targetRGB = rgb(target)
        var best = (distance: CGFloat.greatestFiniteMagnitude, row: 0, column: 0)
        for row in 0..<Self.rows {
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
        return luminanceSum / CGFloat(count) > 0.55 ? .black : .white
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
