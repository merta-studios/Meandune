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
    @Environment(\.colorScheme) private var colorScheme
    @State private var mode: Mode = .grid
    /// Custom color tapped in Bearbeiten mode, awaiting "Entfernen".
    @State private var removalSelection: Int?
    /// Hex text field state (Farbcode tab, 0.0.0.48).
    @State private var hexText = ""
    @FocusState private var hexFocused: Bool
    /// Exact finger position while scrubbing the spectrum (0.0.0.47):
    /// the marker follows it 1:1 instead of snapping to the coarse
    /// nearest-sample grid, which read as total jitter.
    @State private var spectrumDragPoint: CGPoint?

    private enum Mode {
        case grid
        case spectrum
        case code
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
                Text("Farbcode").tag(Mode.code)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .accessibilityLabel("Farbansicht")

            switch mode {
            case .grid:
                gridView
            case .spectrum:
                spectrumView
            case .code:
                codeView
            }

            customColorsSection
        }
    }

    // MARK: - Eigene Farben (0.0.0.48: exact grid style, 3 rows)

    /// Header row: "Eigene Farben:" centered between the fields
    /// above and below, Bearbeiten/Fertig glass button at the right.
    /// Editing state lives in the STORE, so reopening the window
    /// restores it (owner). In edit mode tapping a custom color arms
    /// the "Entfernen" bar instead of applying the color.
    private var customColorsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                Text("Eigene Farben:")
                    .font(AppTypography.font(size: 15))
                    .frame(maxWidth: .infinity, alignment: .center)
                HStack {
                    Spacer()
                    editModeButton
                }
            }

            customColorsGrid

            if store.customColorsEditing, removalSelection != nil {
                HStack {
                    Spacer()
                    removeColorButton
                    Spacer()
                }
            }
        }
        .onChange(of: store.customColorsEditing) { editing in
            if !editing { removalSelection = nil }
        }
    }

    private var editModeButton: some View {
        Button {
            store.customColorsEditing.toggle()
            if !store.customColorsEditing { removalSelection = nil }
        } label: {
            Text(store.customColorsEditing ? "Fertig" : "Bearbeiten")
                .font(AppTypography.font(size: 15))
                .foregroundStyle(
                    store.customColorsEditing
                        ? Color.white
                        : ToolbarColors.icon(for: colorScheme)
                )
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(
                            store.customColorsEditing
                                ? Color.green
                                : Color.gray.opacity(0.25)
                        )
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Eigene Farben bearbeiten")
    }

    private var removeColorButton: some View {
        Button {
            if let index = removalSelection {
                store.removeCustomColor(at: index)
                removalSelection = nil
            }
        } label: {
            HStack(spacing: 6) {
                Image("loeschen")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 16, height: 16)
                Text("Entfernen")
                    .font(AppTypography.font(size: 15))
            }
            .foregroundStyle(Color.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 7)
            .background(Capsule().fill(Color.red.opacity(0.9)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Ausgewählte eigene Farbe entfernen")
    }

    /// The custom field mirrors the normal grid exactly (adjacent
    /// square cells, outer rounding + shadow only) with 3 rows.
    /// The plus cell is transparent with an inner gray border,
    /// always the last cell, gone when all 36 slots are full.
    /// The field border never animates in or out (owner).
    private var customColorsGrid: some View {
        GeometryReader { proxy in
            let cell = proxy.size.width / 12
            ZStack(alignment: .topLeading) {
                VStack(spacing: 0) {
                    ForEach(0..<3, id: \\.self) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<12, id: \\.self) { column in
                                customCell(row: row, column: column, cell: cell)
                            }
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: Color.black.opacity(0.28), radius: 10, x: 0, y: 4)

                if let highlighted = highlightedCustomIndex {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(
                            luminance(store.customColors[highlighted]) > 0.55
                                ? Color.black : Color.white,
                            lineWidth: 3
                        )
                        .frame(width: cell, height: cell)
                        .offset(
                            x: CGFloat(highlighted % 12) * cell,
                            y: CGFloat(highlighted / 12) * cell
                        )
                        .allowsHitTesting(false)
                }
            }
            .transaction { $0.animation = nil }
        }
        .frame(height: 84)
    }

    private var highlightedCustomIndex: Int? {
        let candidate: Int?
        if store.customColorsEditing {
            candidate = removalSelection
        } else {
            candidate = store.customColors.firstIndex(where: { color.isEqual($0) })
        }
        // A removal selection can go stale if the list shrinks.
        guard let candidate, candidate < store.customColors.count else { return nil }
        return candidate
    }

    @ViewBuilder
    private func customCell(row: Int, column: Int, cell: CGFloat) -> some View {
        let index = row * 12 + column
        if index < store.customColors.count {
            let custom = store.customColors[index]
            Rectangle()
                .fill(Color(custom))
                .frame(width: cell, height: cell)
                .simultaneousGesture(
                    TapGesture().onEnded {
                        if store.customColorsEditing {
                            removalSelection = index
                        } else {
                            store.setColor(custom, for: option)
                        }
                    }
                )
                .accessibilityLabel(hexLabel(custom))
        } else if index == store.customColors.count && store.canAddCustomColor {
            Rectangle()
                .fill(Color.clear)
                .frame(width: cell, height: cell)
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(Color.gray, lineWidth: 2)
                        .padding(2)
                )
                .overlay {
                    Image("plus")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 15, height: 15)
                        .foregroundStyle(Color.gray)
                }
                .simultaneousGesture(
                    TapGesture().onEnded { store.addCustomColor(color) }
                )
                .accessibilityLabel("Aktuelle Farbe zu Eigenen Farben hinzufügen")
        } else {
            Rectangle()
                .fill(Color.clear)
                .frame(width: cell, height: cell)
        }
    }

    // MARK: - Farbcode (0.0.0.48)

    /// Swatch, "HEX:" label and gray text field side by side. The
    /// swatch gains a white/black shadow only when its color nearly
    /// matches the window background (contrast helper). Typing a
    /// valid 6-digit hex applies it immediately.
    private var codeView: some View {
        let swatchLuminance = luminance(color)
        let backgroundLuminance: CGFloat = colorScheme == .dark ? 0.17 : 0.99
        let needsContrastShadow = abs(swatchLuminance - backgroundLuminance) < 0.18
        return HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(color))
                .frame(width: 56, height: 56)
                .shadow(
                    color: needsContrastShadow
                        ? (backgroundLuminance > 0.5 ? Color.black : Color.white).opacity(0.55)
                        : Color.clear,
                    radius: needsContrastShadow ? 7 : 0
                )
            Text("HEX:")
                .font(AppTypography.font(size: 15))
            TextField("#RRGGBB", text: $hexText)
                .font(AppTypography.font(size: 16))
                .multilineTextAlignment(.center)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .focused($hexFocused)
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.gray.opacity(0.18))
                )
                .onChange(of: hexText) { newValue in
                    applyHex(newValue)
                }
        }
        .frame(height: 72)
        .onAppear { hexText = hexString(color) }
        .onChange(of: color) { _ in
            if !hexFocused { hexText = hexString(color) }
        }
    }

    private func hexString(_ uiColor: UIColor) -> String {
        let c = rgb(uiColor)
        return String(
            format: "#%02X%02X%02X",
            Int((c.0 * 255).rounded()),
            Int((c.1 * 255).rounded()),
            Int((c.2 * 255).rounded())
        )
    }

    private func applyHex(_ text: String) {
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
            .uppercased()
        guard cleaned.count == 6,
              let value = UInt32(cleaned, radix: 16) else { return }
        let parsed = UIColor(
            red: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: 1
        )
        store.setColor(parsed, for: option)
    }

    // MARK: - Gitter (ein kombiniertes Feld, Schatten statt Rahmen)

    private var gridView: some View {
        GeometryReader { proxy in
            let cell = proxy.size.width / CGFloat(Self.columns)
            let selected = nearestGridCell(to: color)
            ZStack(alignment: .topLeading) {
                VStack(spacing: 0) {
                    ForEach(0..<Self.rows, id: \.self) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<Self.columns, id: \.self) { column in
                                let cellColor = Self.gridColors[row][column]
                                // Tap gesture instead of a Button (0.0.0.48,
                                // owner): buttons darken on click — cells
                                // must not animate at all.
                                Rectangle()
                                    .fill(Color(cellColor))
                                    .frame(width: cell, height: cell)
                                    .simultaneousGesture(
                                        TapGesture().onEnded {
                                            store.setColor(cellColor, for: option)
                                        }
                                    )
                                    .accessibilityLabel(hexLabel(cellColor))
                            }
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: Color.black.opacity(0.28), radius: 10, x: 0, y: 4)

                // Selection frame (0.0.0.47, owner): appears INSTANTLY
                // (no fade/hover/click animation), is ROUNDED, and is
                // the one element allowed to leave the field rect —
                // it sits OUTSIDE the clipped field as a sibling, so
                // edge cells show the full frame instead of a clipped
                // half. Animations are stripped for this subtree.
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(selectionFrameColor(for: selected), lineWidth: 3)
                    .frame(width: cell, height: cell)
                    .offset(x: CGFloat(selected.column) * cell,
                            y: CGFloat(selected.row) * cell)
                    .allowsHitTesting(false)
            }
            .transaction { $0.animation = nil }
        }
        .frame(height: gridHeight)
    }

    private var gridHeight: CGFloat {
        // Matches the 12:9 cell aspect at the window's content width
        // (~320pt after the 0.0.0.45 window padding): cells stay square
        // and the field fills the reserved block. The GeometryReader
        // derives the exact cell from the real width; this height is
        // the same proportion (320 × 9/12 = 240) plus rounding slack.
        244
    }

    // MARK: - Spektrum (Sättigung + Helligkeit → Schwarz)

    private var spectrumView: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let marker = spectrumDragPoint ?? nearestSpectrumPoint(to: color, in: size)
            // A pure gray tone cannot be represented in the spectrum
            // (only the white/black ends are gray): the circle hides
            // completely and returns as soon as the field is touched
            // (0.0.0.48, owner).
            let hideMarker = spectrumDragPoint == nil && isGray(color)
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
                // Field treatment EXACTLY like the grid (0.0.0.48):
                // rounded clip + the same shadow. The marker below is
                // a sibling OUTSIDE this clip, so its rim and fill are
                // never cut at the field edges.
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: Color.black.opacity(0.28), radius: 10, x: 0, y: 4)
                .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            spectrumDragPoint = CGPoint(
                                x: min(max(value.location.x, 0), size.width),
                                y: min(max(value.location.y, 0), size.height)
                            )
                            setSpectrumColor(at: value.location, in: size)
                        }
                        .onEnded { _ in
                            spectrumDragPoint = nil
                        }
                )
                .accessibilityLabel("Spektrum")

                if !hideMarker {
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
            }
        }
        .frame(height: gridHeight)
    }

    private func isGray(_ uiColor: UIColor) -> Bool {
        let c = rgb(uiColor)
        return max(c.0, c.1, c.2) - min(c.0, c.1, c.2) < 0.02
    }

    /// One spectrum field color (0.0.0.47, owner mapping): LEFT is
    /// complete white (brightest, no saturation), the CENTER is the
    /// normal hue (full saturation, full brightness), RIGHT is full
    /// black. Left half builds saturation white->hue at full
    /// brightness; right half darkens hue->black at full saturation.
    private func spectrumColor(hue: CGFloat, t: CGFloat) -> UIColor {
        let clamped = min(max(t, 0), 1)
        let saturation: CGFloat
        let brightness: CGFloat
        if clamped < 0.5 {
            saturation = clamped * 2
            brightness = 1
        } else {
            saturation = 1
            brightness = 1 - (clamped - 0.5) * 2
        }
        return UIColor(
            hue: hue,
            saturation: saturation,
            brightness: brightness,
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
        // Center may reach the very edge (0.0.0.47) — no radius inset.
        return CGPoint(
            x: min(max(best.x, 0), size.width),
            y: min(max(best.y, 0), size.height)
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
