import SwiftUI
import UIKit
import Combine
import UniformTypeIdentifiers

enum MainTool: String, CaseIterable {
    case pencil = "Stift"
    case eraser = "Radierer"
    case lasso = "Lasso"
    case shapes = "Formen"
    case text = "Text"
    case extras = "Extras"
    case plus = "Plus"

    var assetName: String {
        switch self {
        case .pencil: return "stift"
        case .eraser: return "radierer-teil"
        case .lasso: return "lasso-frei"
        case .shapes: return "formen"
        case .text: return "text"
        case .extras: return "zubehoer"
        case .plus: return "plus"
        }
    }
}

enum Subtool: String, CaseIterable {
    case fountainPen = "Füller"
    case ballpoint = "Fineliner/Kugelschreiber"
    case brush = "Pinsel"
    case marker = "Marker"
    case pencil = "Bleistift"
    case tape = "Tape"
    case laserPointer = "Laser Pointer"

    var isPenDetailed: Bool {
        switch self {
        case .fountainPen, .ballpoint, .brush: return true
        default: return false
        }
    }

    var assetName: String {
        switch self {
        case .fountainPen: return "fueller"
        case .ballpoint: return "kugelschreiber"
        case .brush: return "pinsel"
        case .marker: return "textmarker"
        case .pencil: return "buntstift"
        case .tape: return "klebeband"
        case .laserPointer: return "laserpointer"
        }
    }
}

enum EraserSubtool: String, CaseIterable {
    case precision = "Präzisionsradierer"
    case standard = "Standardradierer"
    case stroke = "Strichradierer"

    var title: String {
        switch self {
        case .precision: return "Präzision"
        case .standard: return "Standard"
        case .stroke: return "Strich"
        }
    }

    var assetName: String {
        switch self {
        case .precision: return "radierer-praezision"
        case .standard: return "radierer-teil"
        case .stroke: return "radierer-strich"
        }
    }
}

/// Eraser size selector shown right of the eraser page's last divider:
/// three transparent circles with gray borders (selected: app-blue border),
/// growing by x1.5 per step (1 : 1.5 : 2.25). The largest stays inside the
/// bar's section height.
enum EraserSize: String, CaseIterable {
    case small = "Klein"
    case medium = "Mittel"
    case large = "Groß"

    var diameter: CGFloat {
        // 32 / 48 / 72pt — each step x1.5; smallest deliberately tiny,
        // largest comfortably inside the bar's section height.
        let base: CGFloat = 32
        switch self {
        case .small: return base
        case .medium: return base * 1.5
        case .large: return base * 1.5 * 1.5
        }
    }
}

enum LineWidth: String, CaseIterable {
    case veryThin = "Sehr dünn"
    case mediumThin = "Mittel-dünn"
    case mediumThick = "Mittel-dick"
    case thick = "Dick"

    var lineWidth: CGFloat {
        switch self {
        case .veryThin: return 2
        case .mediumThin: return 3.5
        case .mediumThick: return 5.5
        case .thick: return 8
        }
    }

    // Only the toolbar preview is enlarged. The actual width values above stay
    // unchanged so this visual refinement does not alter drawing behavior.
    var previewLineWidth: CGFloat {
        switch self {
        case .veryThin: return 3
        case .mediumThin: return 6
        case .mediumThick: return 8
        case .thick: return 16
        }
    }
}

enum ToolbarColorOption: String, CaseIterable {
    case black = "Schwarz"
    case darkBlue = "Dunkelblau"
    case red = "Rot"
    case green = "Grün"
    case turquoise = "Türkis"
    case purple = "Lila"
    case orange = "Orange"
    case yellow = "Gelb"
    case pink = "Pink"
    case skyBlue = "Himmelblau"

    func uiColor(for colorScheme: ColorScheme?) -> Color {
        // Color choices are content, not chrome. Dark Mode changes the bar,
        // icons and width glyphs, but must not recolor the selected colors.
        _ = colorScheme
        switch self {
        case .black: return .black
        case .darkBlue: return Color(red: 0.08, green: 0.16, blue: 0.36)
        case .red: return Color(red: 0.82, green: 0.16, blue: 0.18)
        case .green: return Color(red: 0.18, green: 0.55, blue: 0.28)
        case .turquoise: return Color(red: 0.10, green: 0.68, blue: 0.68)
        case .purple: return Color(red: 0.52, green: 0.30, blue: 0.68)
        case .orange: return Color(red: 0.95, green: 0.48, blue: 0.12)
        case .yellow: return Color(red: 0.98, green: 0.78, blue: 0.16)
        case .pink: return Color(red: 0.93, green: 0.35, blue: 0.58)
        case .skyBlue: return Color(red: 0.25, green: 0.58, blue: 0.88)
        }
    }

    /// The slot's starting color as a UIColor (0.0.0.44: slots carry
    /// editable colors now; the palette picker writes into them).
    var initialUIColor: UIColor {
        switch self {
        case .black: return .black
        case .darkBlue: return UIColor(red: 0.08, green: 0.16, blue: 0.36, alpha: 1)
        case .red: return UIColor(red: 0.82, green: 0.16, blue: 0.18, alpha: 1)
        case .green: return UIColor(red: 0.18, green: 0.55, blue: 0.28, alpha: 1)
        case .turquoise: return UIColor(red: 0.10, green: 0.68, blue: 0.68, alpha: 1)
        case .purple: return UIColor(red: 0.52, green: 0.30, blue: 0.68, alpha: 1)
        case .orange: return UIColor(red: 0.95, green: 0.48, blue: 0.12, alpha: 1)
        case .yellow: return UIColor(red: 0.98, green: 0.78, blue: 0.16, alpha: 1)
        case .pink: return UIColor(red: 0.93, green: 0.35, blue: 0.58, alpha: 1)
        case .skyBlue: return UIColor(red: 0.25, green: 0.58, blue: 0.88, alpha: 1)
        }
    }

    static var initialSlotColors: [ToolbarColorOption: UIColor] {
        Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0.initialUIColor) })
    }

    func innerBorderColor(for colorScheme: ColorScheme?) -> Color {
        // The inner rim always stays darker than its actual palette color.
        // The white selected ring is a separate indicator, not this rim.
        _ = colorScheme
        switch self {
        case .black: return .black
        case .darkBlue: return Color(red: 0.03, green: 0.08, blue: 0.20)
        case .red: return Color(red: 0.55, green: 0.07, blue: 0.09)
        case .green: return Color(red: 0.08, green: 0.34, blue: 0.15)
        case .turquoise: return Color(red: 0.04, green: 0.43, blue: 0.45)
        case .purple: return Color(red: 0.32, green: 0.16, blue: 0.46)
        case .orange: return Color(red: 0.72, green: 0.28, blue: 0.05)
        case .yellow: return Color(red: 0.72, green: 0.52, blue: 0.06)
        case .pink: return Color(red: 0.65, green: 0.16, blue: 0.35)
        case .skyBlue: return Color(red: 0.12, green: 0.36, blue: 0.62)
        }
    }
}

/// Observable palette state (0.0.0.45): order + per-slot colors.
///
/// An ObservableObject (not manual Bindings) so every observer — the
/// bar dots AND the mini-window picker hosted outside the toolbar —
/// redraws the moment a color or the order changes. The 0.0.0.44
/// manual-Binding picker never updated its selection marker because
/// the floating-window host does not re-evaluate stored content.
///
/// Deliberately in-memory only for now (owner: palette is not yet
/// stored in app data).
final class ToolbarColorPaletteStore: ObservableObject {
    @Published var order: [ToolbarColorOption] = ToolbarColorOption.allCases
    @Published var colors: [ToolbarColorOption: UIColor] = ToolbarColorOption.initialSlotColors
    /// Own colors collected in the picker (0.0.0.47 preparation,
    /// completed 0.0.0.48): in-memory only — NOT persisted, per
    /// owner. The grid mirrors the normal color grid with 3 rows
    /// (12 columns = 36 slots). Reordering customs is deliberately
    /// NOT built yet (owner will specify later).
    @Published private(set) var customColors: [UIColor] = []
    static let customColorsCapacity = 36
    /// Bearbeiten/Fertig mode of the custom-colors section. Lives in
    /// the store so the state is RESTORED when a color window is
    /// reopened (0.0.0.48, owner).
    @Published var customColorsEditing = false

    var canAddCustomColor: Bool { customColors.count < Self.customColorsCapacity }

    func addCustomColor(_ color: UIColor) {
        guard canAddCustomColor else { return }
        customColors.append(color)
    }

    func removeCustomColor(at index: Int) {
        guard customColors.indices.contains(index) else { return }
        customColors.remove(at: index)
    }

    func color(for option: ToolbarColorOption) -> UIColor {
        colors[option] ?? option.initialUIColor
    }

    func setColor(_ color: UIColor, for option: ToolbarColorOption) {
        colors[option] = color
    }

    func move(_ dragged: ToolbarColorOption, onto target: ToolbarColorOption) {
        guard dragged != target,
              let from = order.firstIndex(of: dragged),
              let to = order.firstIndex(of: target) else { return }
        order.remove(at: from)
        order.insert(dragged, at: to)
    }
}

extension UIColor {
    /// A darker shade of the same hue, for a slot's inner rim
    /// (0.0.0.44: works for picker-chosen colors, not just defaults).
    func darkerColor(factor: CGFloat = 0.62) -> UIColor {
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0
        guard getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha) else {
            return self
        }
        return UIColor(
            hue: hue,
            saturation: min(1, saturation * 1.05),
            brightness: brightness * factor,
            alpha: alpha
        )
    }
}

enum ToolbarEdgeAnchor: Equatable {
    case leading
    case trailing
}

enum ToolbarLayout {
    static let naturalHeight: CGFloat = 104
    static let sectionHeight: CGFloat = 96
    static let outerPadding: CGFloat = 4
    static let buttonSize: CGFloat = 40
    static let colorButtonSize: CGFloat = 36
    static let iconSize: CGFloat = 28
    static let colorDotSize: CGFloat = 26
    static let gripperDotSize: CGFloat = 4.5
    static let gripperRowCount = 3
    static let gripperColumnCount = 2
    static var gripperDotCount: Int { gripperRowCount * gripperColumnCount }
    static let gridSpacing: CGFloat = 4
    static let gripperWidth: CGFloat = 40
    static let gripperGap: CGFloat = 2
    static let gripperPadding: CGFloat = 4
    /// Extra local trailing space before the divider in a side dock. After
    /// the quarter-turn this is the visible gap below Undo/Redo.
    static let sideDockHistoryDividerGap: CGFloat = 8
    static let historyButtonSize: CGFloat = 40
    static let historySpacing: CGFloat = 2
    // The input anchor is the center of the six-dot glyph. Keeping this at
    // zero makes the glyph and its hit frame use exactly the same center.
    static let gripperDotHorizontalOffset: CGFloat = 0
    // Selection and press circles use the complete original button footprint.
    static let buttonBackgroundInset: CGFloat = 0
    static let gripperGridWidth: CGFloat = (CGFloat(gripperColumnCount) * gripperDotSize)
        + (CGFloat(gripperColumnCount - 1) * gridSpacing)
    static let gripperGridHeight: CGFloat = (CGFloat(gripperRowCount) * gripperDotSize)
        + (CGFloat(gripperRowCount - 1) * gridSpacing)
    // Keep the decorative backdrop inside the inner bar rim. In particular it
    // must not tint the gray rim or extend over it during press/hover.
    static let gripperBackdropInset: CGFloat = 3
    static let gripperBackdropLeftExtension: CGFloat = outerPadding + gripperPadding - gripperBackdropInset
    static let gripperBackdropTopExtension: CGFloat = outerPadding - gripperBackdropInset
    static let gripperBackdropRightExtension: CGFloat = 4
    // Extend through the lower rounded corner. The toolbar clip keeps the
    // backdrop inside the bar while the border remains visible above it.
    static let gripperBackdropBottomExtension: CGFloat = outerPadding + gripperPadding
    static var gripperBackdropSize: CGSize {
        CGSize(
            width: gripperWidth + gripperBackdropLeftExtension + gripperBackdropRightExtension,
            height: sectionHeight + gripperBackdropTopExtension + gripperBackdropBottomExtension
        )
    }
    static var gripperBackdropOffset: CGSize {
        CGSize(
            width: -gripperBackdropLeftExtension,
            height: -gripperBackdropTopExtension
        )
    }
    static let mainSectionPadding: CGFloat = 10
    static let thicknessLeadingPadding: CGFloat = 10
    static let thicknessTrailingPadding: CGFloat = 8
    static let colorSectionPadding: CGFloat = 2
    static let colorTrailingPadding: CGFloat = 10
    static let dividerWidth: CGFloat = 1
    static let dividerHeight: CGFloat = 68
    static let cornerRadius: CGFloat = 28
    static let edgeMargin: CGFloat = 12
    // Kept as a source-compatible constant; active dragging is intentionally
    // unrestricted and only the release path applies settled bounds.
    static let dragOvershoot: CGFloat = 48
    static let borderInset: CGFloat = 0.75

    static var historySectionWidth: CGFloat {
        (2 * historyButtonSize) + historySpacing
    }

    static var gripperSectionWidth: CGFloat {
        gripperSectionWidth(for: false)
    }

    static func gripperSectionWidth(for verticalDock: Bool) -> CGFloat {
        // In a side dock the local VStack becomes a screen-horizontal pair.
        // Its local width is therefore just one button, not the horizontal
        // pair's 82-point width; this removes the large empty end margins.
        let historyWidth = verticalDock ? historyButtonSize : historySectionWidth
        let trailingGap = gripperPadding + (verticalDock ? sideDockHistoryDividerGap : 0)
        return gripperWidth + gripperGap + historyWidth + gripperPadding + trailingGap
    }

    static var mainSectionWidth: CGFloat {
        (4 * buttonSize) + (3 * gridSpacing) + (2 * mainSectionPadding)
    }

    static var subtoolSectionWidth: CGFloat {
        mainSectionWidth
    }

    static var thicknessSectionWidth: CGFloat {
        (2 * buttonSize) + gridSpacing + thicknessLeadingPadding + thicknessTrailingPadding
    }

    static var colorsSectionWidth: CGFloat {
        (5 * colorButtonSize) + (4 * gridSpacing)
            + colorSectionPadding + colorTrailingPadding
    }

    static var detailPageWidth: CGFloat {
        thicknessSectionWidth + colorsSectionWidth
    }

    static var toolPageWidth: CGFloat {
        dividerWidth + subtoolSectionWidth + dividerWidth + detailPageWidth
    }

    // Empty pages deliberately stay narrow. The selected page can then grow
    // or shrink without changing the main-tool and gripper sections.
    static let emptyDetailWidth: CGFloat = 32
    static let emptyMainToolTrailingWidth: CGFloat = 8
    static var emptyDetailToolPageWidth: CGFloat {
        dividerWidth + subtoolSectionWidth + dividerWidth + emptyDetailWidth
    }
    static var emptyMainToolPageWidth: CGFloat {
        dividerWidth + emptyMainToolTrailingWidth
    }
    static var eraserSubtoolSectionWidth: CGFloat {
        (3 * buttonSize) + (2 * gridSpacing) + (2 * mainSectionPadding)
    }
    static var eraserToolPageWidth: CGFloat {
        dividerWidth + eraserSubtoolSectionWidth + dividerWidth + eraserSizeSectionWidth
    }

    static let eraserSizeSpacing: CGFloat = 12

    static var eraserSizeSectionWidth: CGFloat {
        EraserSize.allCases.reduce(0) { $0 + $1.diameter }
            + (CGFloat(max(0, EraserSize.allCases.count - 1)) * eraserSizeSpacing)
            + (2 * mainSectionPadding)
    }

    static func naturalWidth(
        forToolPageWidth pageWidth: CGFloat,
        verticalDock: Bool = false
    ) -> CGFloat {
        (2 * outerPadding) + gripperSectionWidth(for: verticalDock) + dividerWidth
            + mainSectionWidth + pageWidth
    }

    static var naturalWidth: CGFloat {
        naturalWidth(forToolPageWidth: toolPageWidth)
    }

    /// Widest page the bar can show. Kept for geometry reference; the
    /// scroll content itself is per-page sized since 0.0.0.43 (see
    /// toolbarScrollContent), so each page's own width defines its
    /// scroll maximum and no dead range exists.
    static var maximumPageWidth: CGFloat {
        max(
            toolPageWidth,
            eraserToolPageWidth,
            emptyDetailToolPageWidth,
            emptyMainToolPageWidth
        )
    }

    static func fixedScrollContentWidth(verticalDock: Bool) -> CGFloat {
        naturalWidth(forToolPageWidth: maximumPageWidth, verticalDock: verticalDock)
    }

    static func visibleSize(
        for container: CGSize,
        contentWidth: CGFloat = ToolbarLayout.naturalWidth
    ) -> CGSize {
        // Use the whole available edge when the bar does not fit. The full
        // natural-size bar lives inside the ScrollView and can overhang the
        // trailing screen edge instead of being shrunk on both sides.
        let width = min(contentWidth, max(0, container.width))
        let height = min(naturalHeight, max(0, container.height))
        return CGSize(width: width, height: height)
    }

    static func canScroll(
        for container: CGSize,
        contentWidth: CGFloat = ToolbarLayout.naturalWidth
    ) -> Bool {
        let visible = visibleSize(for: container, contentWidth: contentWidth)
        return visible.width < contentWidth - 0.5 || visible.height < naturalHeight - 0.5
    }

    static func initialCenter(for container: CGSize) -> CGPoint {
        let size = visibleSize(for: container)
        let verticalMargin = min(edgeMargin, max(0, (container.height - size.height) / 2))
        return CGPoint(x: container.width / 2, y: verticalMargin + size.height / 2)
    }

    static func constrainedCenter(
        _ center: CGPoint,
        for container: CGSize,
        visibleSize: CGSize,
        edgeMargin requestedMargin: CGFloat? = nil
    ) -> CGPoint {
        let margin = requestedMargin ?? edgeMargin
        let horizontalMargin = min(margin, max(0, (container.width - visibleSize.width) / 2))
        let verticalMargin = min(margin, max(0, (container.height - visibleSize.height) / 2))
        let minX = horizontalMargin + visibleSize.width / 2
        let maxX = max(minX, container.width - horizontalMargin - visibleSize.width / 2)
        let minY = verticalMargin + visibleSize.height / 2
        let maxY = max(minY, container.height - verticalMargin - visibleSize.height / 2)
        return CGPoint(
            x: clamp(center.x, lower: minX, upper: maxX),
            y: clamp(center.y, lower: minY, upper: maxY)
        )
    }

    private static func horizontalRange(
        for container: CGSize,
        visibleSize: CGSize,
        edgeMargin requestedMargin: CGFloat? = nil
    ) -> ClosedRange<CGFloat> {
        let margin = min(requestedMargin ?? edgeMargin, max(0, (container.width - visibleSize.width) / 2))
        let lower = margin + visibleSize.width / 2
        let upper = max(lower, container.width - margin - visibleSize.width / 2)
        return lower...upper
    }

    private static func verticalRange(
        for container: CGSize,
        visibleSize: CGSize,
        edgeMargin requestedMargin: CGFloat? = nil
    ) -> ClosedRange<CGFloat> {
        let margin = min(requestedMargin ?? edgeMargin, max(0, (container.height - visibleSize.height) / 2))
        let lower = margin + visibleSize.height / 2
        let upper = max(lower, container.height - margin - visibleSize.height / 2)
        return lower...upper
    }

    // A ratio in the actual free travel range, not a ratio of the whole app.
    // A centered bar has 0.5 and remains centered after a resize. Edge positions
    // have 0 or 1; when the range is zero, the centered ratio is used and no
    // edge anchor is inferred from a drag request.
    static func travelRatio(
        for center: CGPoint,
        in container: CGSize,
        visibleSize: CGSize? = nil,
        edgeMargin requestedMargin: CGFloat? = nil
    ) -> CGPoint {
        let size = visibleSize ?? ToolbarLayout.visibleSize(for: container)
        let xRange = horizontalRange(for: container, visibleSize: size, edgeMargin: requestedMargin)
        let yRange = verticalRange(for: container, visibleSize: size, edgeMargin: requestedMargin)
        return CGPoint(x: ratio(for: center.x, in: xRange), y: ratio(for: center.y, in: yRange))
    }

    private static func ratio(for value: CGFloat, in range: ClosedRange<CGFloat>) -> CGFloat {
        let distance = range.upperBound - range.lowerBound
        guard distance > 0.5 else { return 0.5 }
        return clamp((value - range.lowerBound) / distance, lower: 0, upper: 1)
    }

    static func center(
        forTravelRatio ratio: CGPoint,
        in container: CGSize,
        horizontalAnchor: ToolbarEdgeAnchor? = nil,
        verticalAnchor: ToolbarEdgeAnchor? = nil,
        edgeMargin requestedMargin: CGFloat? = nil
    ) -> CGPoint {
        let size = visibleSize(for: container)
        let xRange = horizontalRange(for: container, visibleSize: size, edgeMargin: requestedMargin)
        let yRange = verticalRange(for: container, visibleSize: size, edgeMargin: requestedMargin)
        let proposedX: CGFloat
        if let horizontalAnchor {
            proposedX = horizontalAnchor == .leading ? xRange.lowerBound : xRange.upperBound
        } else {
            proposedX = xRange.lowerBound + ratio.x * (xRange.upperBound - xRange.lowerBound)
        }
        let proposedY: CGFloat
        if let verticalAnchor {
            proposedY = verticalAnchor == .leading ? yRange.lowerBound : yRange.upperBound
        } else {
            proposedY = yRange.lowerBound + ratio.y * (yRange.upperBound - yRange.lowerBound)
        }
        return constrainedCenter(
            CGPoint(x: proposedX, y: proposedY),
            for: container,
            visibleSize: size,
            edgeMargin: requestedMargin
        )
    }

    static func horizontalAnchor(
        forRequestedCenter requestedCenter: CGPoint,
        settledCenter: CGPoint,
        in container: CGSize,
        visibleSize: CGSize,
        edgeMargin requestedMargin: CGFloat? = nil
    ) -> ToolbarEdgeAnchor? {
        // Keep the parameter for source compatibility with the position-memory
        // API, but never infer an edge from a request when there is no travel.
        // In a narrow app the only valid position is the centered one; treating
        // a drag request as a dock would throw that position away on resize.
        _ = requestedCenter
        let range = horizontalRange(for: container, visibleSize: visibleSize, edgeMargin: requestedMargin)
        guard range.upperBound - range.lowerBound > 0.5 else { return nil }
        if abs(settledCenter.x - range.lowerBound) <= 0.5 { return .leading }
        if abs(settledCenter.x - range.upperBound) <= 0.5 { return .trailing }
        return nil
    }

    static func verticalAnchor(
        forRequestedCenter requestedCenter: CGPoint,
        settledCenter: CGPoint,
        in container: CGSize,
        visibleSize: CGSize,
        edgeMargin requestedMargin: CGFloat? = nil
    ) -> ToolbarEdgeAnchor? {
        _ = requestedCenter
        let range = verticalRange(for: container, visibleSize: visibleSize, edgeMargin: requestedMargin)
        guard range.upperBound - range.lowerBound > 0.5 else { return nil }
        if abs(settledCenter.y - range.lowerBound) <= 0.5 { return .leading }
        if abs(settledCenter.y - range.upperBound) <= 0.5 { return .trailing }
        return nil
    }

    static func dragCenter(
        _ requested: CGPoint,
        for container: CGSize,
        visibleSize: CGSize? = nil
    ) -> CGPoint {
        _ = visibleSize
        // Active dragging is unrestricted in every direction. The release
        // path, not this function, applies the normal settled bounds.
        guard requested.x.isFinite, requested.y.isFinite else { return initialCenter(for: container) }
        return requested
    }

    private static func clamp(_ value: CGFloat, lower: CGFloat, upper: CGFloat) -> CGFloat {
        min(max(value, lower), upper)
    }
}

struct ToolbarPositionMemory {
    let containerSize: CGSize
    let travelRatio: CGPoint
    let horizontalAnchor: ToolbarEdgeAnchor?
    let verticalAnchor: ToolbarEdgeAnchor?

    init(containerSize: CGSize, center: CGPoint, requestedCenter: CGPoint? = nil) {
        let visibleSize = ToolbarLayout.visibleSize(for: containerSize)
        // Memory always describes the settled position, never the temporary
        // overshoot. Travel is normalized against the actual free range of
        // this container, not against the whole app or a fixed percentage.
        let settledCenter = ToolbarLayout.constrainedCenter(
            center,
            for: containerSize,
            visibleSize: visibleSize
        )
        self.containerSize = containerSize
        self.travelRatio = ToolbarLayout.travelRatio(
            for: settledCenter,
            in: containerSize,
            visibleSize: visibleSize
        )
        self.horizontalAnchor = ToolbarLayout.horizontalAnchor(
            forRequestedCenter: requestedCenter ?? center,
            settledCenter: settledCenter,
            in: containerSize,
            visibleSize: visibleSize
        )
        self.verticalAnchor = ToolbarLayout.verticalAnchor(
            forRequestedCenter: requestedCenter ?? center,
            settledCenter: settledCenter,
            in: containerSize,
            visibleSize: visibleSize
        )
    }

    func center(for newContainer: CGSize) -> CGPoint {
        ToolbarLayout.center(
            forTravelRatio: travelRatio,
            in: newContainer,
            horizontalAnchor: horizontalAnchor,
            verticalAnchor: verticalAnchor
        )
    }
}

enum ToolbarColors {
    static func background(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color(red: 0.12, green: 0.13, blue: 0.15)
            : Color(red: 0.995, green: 0.995, blue: 0.99)
    }

    static func border(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color.white.opacity(0.26)
            : Color.gray.opacity(0.42)
    }

    static func gripperBase(for colorScheme: ColorScheme?) -> Color {
        // Gray in Light Mode and a translucent white-gray surface in Dark
        // Mode keep the gripper feedback visible without brightening the bar.
        colorScheme == .dark ? Color.white : Color.gray
    }

    static func divider(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color.white.opacity(0.18)
            : Color.gray.opacity(0.22)
    }

    static func icon(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color.white.opacity(0.92)
            : Color(red: 0.25, green: 0.27, blue: 0.29)
    }

    static func hovered(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color.white.opacity(0.10)
            : Color.gray.opacity(0.10)
    }

    static func pressed(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color.white.opacity(0.18)
            : Color.gray.opacity(0.22)
    }

    static func selectedNeutral(for colorScheme: ColorScheme?) -> Color {
        // The persistent thickness selection is only a little lighter than the
        // previous version; it is separate from the transient click/hover layer.
        colorScheme == .dark
            ? Color.white.opacity(0.22)
            : Color.gray.opacity(0.38)
    }

    static func neutralPressed(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color.white.opacity(0.30)
            : Color.gray.opacity(0.38)
    }

    static func thicknessPressed(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color.white.opacity(0.36)
            : Color.gray.opacity(0.26)
    }

    static func accent(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color(red: 0.20, green: 0.42, blue: 0.50)
            : Color(red: 0.78, green: 0.94, blue: 0.96)
    }

    static func accentPressed(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color(red: 0.28, green: 0.54, blue: 0.62)
            : Color(red: 0.68, green: 0.88, blue: 0.91)
    }

    static func accentForeground(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color(red: 0.80, green: 0.96, blue: 1.0)
            : Color(red: 0.04, green: 0.48, blue: 0.58)
    }

    static func colorRing(for colorScheme: ColorScheme?) -> Color {
        // This is the requested white selection ring inside the dot. The
        // darker inner border is provided independently by innerBorderColor.
        colorScheme == .dark ? Color.white : Color.white.opacity(0.92)
    }
}

enum ToolbarSelectionGroup {
    case main
    case subtool
    case width
}

/// Keeps reading order intact when the parent toolbar is quarter-turned.
/// The returned optionals preserve empty cells in the transposed local grid.
enum ToolbarReadingOrder {
    static func items<T>(
        _ items: [T],
        columns: Int,
        vertical: Bool
    ) -> [T?] {
        guard vertical, columns > 0, !items.isEmpty else {
            return items.map { Optional($0) }
        }
        let rows = Int(ceil(Double(items.count) / Double(columns)))
        var ordered = Array<T?>(repeating: nil, count: columns * rows)
        for (index, item) in items.enumerated() {
            let screenRow = index / rows
            let screenColumn = index % rows
            guard screenRow < columns, screenColumn < rows else { continue }
            let localColumn = screenRow
            let localRow = rows - 1 - screenColumn
            ordered[localRow * columns + localColumn] = item
        }
        return ordered
    }
}

extension View {
    /// Scroll-idle callback (onScrollPhaseChange is iOS 18+), no-oped
    /// below iOS 18 (deployment floor 16: there the bar simply keeps
    /// its padded scroll range, as before).
    @ViewBuilder
    func meanduneOnScrollIdle(
        _ action: @escaping () -> Void
    ) -> some View {
        if #available(iOS 18.0, *) {
            self.onScrollPhaseChange { _, newPhase in
                if newPhase == .idle { action() }
            }
        } else {
            self
        }
    }
}

/// Non-published storage for the live scroll offset/proxy: writes during
/// scrolling must not re-render the whole toolbar body every frame.
private final class ScrollTrackingBox {
    var proxy: ScrollViewProxy?
    /// Global-space origins of scroll content and viewport, refreshed
    /// by two background GeometryReaders on every render. Live scroll
    /// offset = viewportOrigin - contentOrigin (mapped through the
    /// dock rotation at clamp time). Reference box: writes publish
    /// nothing, so per-frame tracking never re-renders the body.
    var contentOrigin: CGPoint?
    var viewportOrigin: CGPoint?
}

struct ToolbarView: View {
    @Environment(\.colorScheme) private var colorScheme

    let systemInsets: UIEdgeInsets

    init(systemInsets: UIEdgeInsets = .zero) {
        self.systemInsets = systemInsets
    }

    @State private var selectedMainTool: MainTool = .pencil
    @State private var selectedSubtool: Subtool = .fountainPen
    @State private var selectedEraserSubtool: EraserSubtool = .standard
    @State private var selectedEraserSize: EraserSize = .medium
    @State private var selectedLineWidth: LineWidth = .veryThin
    @State private var selectedColor: ToolbarColorOption = .black
    /// Palette order + slot colors (0.0.0.45 store): observed by the
    /// bar dots and by the mini-window picker alike. Deliberately NOT
    /// persisted yet — in-memory only for now (owner).
    @StateObject private var paletteStore = ToolbarColorPaletteStore()
    /// Raw value of the color currently being dragged (live reorder).
    @State private var draggingColorRaw: String?
    /// Kept for the drop finish reset (0.0.0.48 system drag).
    @State private var colorDragTranslation: CGSize = .zero

    @State private var mainHovered: MainTool?
    @State private var mainPressed: MainTool?
    @State private var subHovered: Subtool?
    @State private var subPressed: Subtool?
    @State private var eraserHovered: EraserSubtool?
    @State private var eraserPressed: EraserSubtool?
    @State private var widthHovered: LineWidth?
    @State private var widthPressed: LineWidth?
    @State private var colorHovered: ToolbarColorOption?
    @State private var colorPressed: ToolbarColorOption?
    @State private var historyHovered: Int?
    @State private var historyPressed: Int?

    @State private var toolbarCenter = CGPoint.zero
    @State private var toolbarDockSide: ToolbarDockSide = .top
    @State private var containerOrigin = CGPoint.zero
    @State private var previousContainerSize = CGSize.zero
    @State private var currentContainerSize = CGSize.zero
    @State private var positionMemory: ToolbarDockPositionMemory?
    @State private var hasPosition = false
    @State private var dragStartCenter: CGPoint?
    @State private var dragStartGripperCenter: CGPoint?
    @State private var dragStartPointerLocation: CGPoint?
    @State private var dragStartLocalPointerOffset = CGSize.zero
    @State private var dragStartScrollOffset = CGSize.zero
    @State private var dragStartTranslation = CGSize.zero
    @State private var hasDraggedToolbar = false
    @State private var dragSafetyCircleExpired = false
    @State private var lastDragTranslation = CGSize.zero
    @State private var isDragging = false
    /// Live ScrollView content offset, tracked via a named coordinate
    /// space (works on the iOS 16 floor), plus the ScrollViewProxy used
    /// to glide the offset back to the current page's end when it
    /// over-scrolls into the pen-width padding.
    @State private var scrollTracking = ScrollTrackingBox()
    /// Generation guard for the gripper-drag watchdog (see
    /// finishGripperDrag): a new drag or a completed finish invalidates
    /// any pending watchdog callback.
    @State private var dragFinishToken = 0
    @State private var isGripperPressed = false
    @State private var isGripperHovered = false
    @StateObject private var gripperInteractionTarget = ToolbarInteractionTarget(
        hapticStyle: .impact,
        impactIntensity: 0.18,
        releaseImpactIntensity: 0.08,
        cancelsOnMove: false,
        // Only a new drag gets feedback (weak impact, or the Pencil canvas
        // alignment acknowledgement). Releasing the gripper stays completely
        // silent (releaseFeedbackEnabled below); other controls keep theirs.
        // Canvas feedback must stay enabled so an orientation change during
        // the drag can acknowledge itself with alignmentOccurred.
        canvasFeedbackEnabled: true,
        releaseFeedbackEnabled: false,
        feedbackOnlyOnFirstTouch: true,
        playsFeedbackOnBegin: false
    )
    // Each control family owns its selection circle. A subtool or width change
    // must never move or clear the main-tool selection (and vice versa).
    @Namespace private var mainSelectionNamespace
    @Namespace private var subtoolSelectionNamespace
    @Namespace private var eraserSelectionNamespace
    @Namespace private var widthSelectionNamespace

    // Selection and transient interaction are intentionally separate. A hover
    // never moves the persistent selection; a real selection change animates it.
    private var mainInteractionHighlight: MainTool? {
        if let pressed = mainPressed { return pressed }
        guard let hovered = mainHovered, hovered != selectedMainTool else { return nil }
        return hovered
    }

    private var subInteractionHighlight: Subtool? {
        if let pressed = subPressed { return pressed }
        guard let hovered = subHovered, hovered != selectedSubtool else { return nil }
        return hovered
    }

    private var widthInteractionHighlight: LineWidth? {
        if let pressed = widthPressed { return pressed }
        guard let hovered = widthHovered, hovered != selectedLineWidth else { return nil }
        return hovered
    }

    private var eraserInteractionHighlight: EraserSubtool? {
        if let pressed = eraserPressed { return pressed }
        guard let hovered = eraserHovered, hovered != selectedEraserSubtool else { return nil }
        return hovered
    }

    private var usesPenDetails: Bool {
        [.fountainPen, .ballpoint, .brush].contains(selectedSubtool)
    }

    private var currentDetailPageWidth: CGFloat {
        usesPenDetails ? ToolbarLayout.detailPageWidth : ToolbarLayout.emptyDetailWidth
    }

    private func toolPageWidth(for tool: MainTool) -> CGFloat {
        switch tool {
        case .pencil:
            return usesPenDetails
                ? ToolbarLayout.toolPageWidth
                : ToolbarLayout.emptyDetailToolPageWidth
        case .eraser:
            return ToolbarLayout.eraserToolPageWidth
        default:
            return ToolbarLayout.emptyMainToolPageWidth
        }
    }

    private var currentToolPageWidth: CGFloat {
        toolPageWidth(for: selectedMainTool)
    }

    private var isSideDocked: Bool {
        toolbarDockSide == .leading || toolbarDockSide == .trailing
    }

    private func naturalWidth(for dock: ToolbarDockSide) -> CGFloat {
        ToolbarLayout.naturalWidth(
            forToolPageWidth: currentToolPageWidth,
            verticalDock: dock == .leading || dock == .trailing
        )
    }

    private var naturalWidth: CGFloat {
        naturalWidth(for: toolbarDockSide)
    }

    private var pageAnimation: Animation? {
        // Same 0.28s curve as the width animation, so page slide and
        // bar growth stay locked together (no blended double motion).
        isDragging ? nil : .easeInOut(duration: 0.28)
    }

    private var colorInteractionHighlight: ToolbarColorOption? {
        colorPressed ?? colorHovered
    }

    private var historyInteractionHighlight: Int? {
        historyPressed ?? historyHovered
    }

    private var gripperBackgroundOpacity: CGFloat {
        if isGripperPressed || isDragging {
            return colorScheme == .dark ? 0.36 : 0.32
        }
        if isGripperHovered {
            return colorScheme == .dark ? 0.20 : 0.16
        }
        return 0
    }

    var body: some View {
        GeometryReader { geometry in
            let containerSize = geometry.size
            let dock = toolbarDockSide
            let visibleSize = ToolbarDockGeometry.visibleSize(for: containerSize, dock: dock, safeAreaInsets: systemInsets, naturalWidth: naturalWidth)
            // Width-only changes are corrected in this very render pass:
            // the remembered gripper anchor positions the bar before any
            // onChange handler runs, so the leading edge (and everything
            // from the left) never moves — only the far edge grows or
            // shrinks. (OnChange alone painted one frame with the new
            // width around the old center, which read as a shift.)
            // The anchor applies on EVERY settled width-only change,
            // computed from the saved center/visible size. No container
            // or dock equality requirements: any of those silently
            // disabling the anchor makes the bar grow/shrink around its
            // old center and every control visibly slides. (Dock changes
            // settle through resizeContainer in the same pass.)
            let widthAdjustedCenter: CGPoint? =
                if !isDragging, let memory = positionMemory,
                   abs(memory.naturalWidth - naturalWidth) > 0.5 {
                    memory.centerPreservingLeadingEdge(for: naturalWidth)
                } else {
                    nil
                }
            let center = widthAdjustedCenter
                ?? (hasPosition
                    ? toolbarCenter
                    : ToolbarDockGeometry.initialCenter(for: containerSize, dock: dock, safeAreaInsets: systemInsets, naturalWidth: naturalWidth))

            ZStack(alignment: .topLeading) {
                toolbarScrollContent(
                    containerSize: containerSize,
                    visibleSize: visibleSize,
                    dock: dock
                )
                .position(x: center.x, y: center.y)
                // Width changes animate the bar's far edge sliding: this
                // wrapper carries its OWN fixed easeInOut curve keyed to
                // naturalWidth (identical to the bar content's width
                // animation below), so center and width interpolate in
                // sync and the leading edge stays anchored while the
                // trailing edge glides. A fixed curve here also stops the
                // main-section selection spring from leaking onto the
                // position (the old overshoot-slide bug), and keying to
                // naturalWidth leaves drag/settle motion untouched.
                .animation(.easeInOut(duration: 0.28), value: naturalWidth)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                previousContainerSize = containerSize
                currentContainerSize = containerSize
                containerOrigin = geometry.frame(in: .global).origin
                if !hasPosition {
                    let initialCenter = ToolbarDockGeometry.initialCenter(
                        for: containerSize,
                        dock: dock, safeAreaInsets: systemInsets,
                        naturalWidth: naturalWidth
                    )
                    toolbarCenter = initialCenter
                    positionMemory = ToolbarDockPositionMemory(
                        containerSize: containerSize,
                        center: initialCenter,
                        visibleSize: visibleSize,
                        dock: dock, safeAreaInsets: systemInsets,
                        naturalWidth: naturalWidth
                    )
                    hasPosition = true
                } else if positionMemory == nil {
                    positionMemory = ToolbarDockPositionMemory(
                        containerSize: containerSize,
                        center: toolbarCenter,
                        visibleSize: visibleSize,
                        dock: dock, safeAreaInsets: systemInsets,
                        naturalWidth: naturalWidth
                    )
                }
            }
            .onChange(of: geometry.size) { newSize in
                resizeContainer(to: newSize)
                clampScrollOffset(
                    visibleSize: visibleSize,
                    containerSize: containerSize,
                    dock: dock
                )
            }
            .onChange(of: selectedMainTool) { _ in
                // Narrower page selected while scrolled deep: glide
                // back to the new page's end instead of resting in
                // the pen-width padding.
                clampScrollOffset(
                    visibleSize: visibleSize,
                    containerSize: containerSize,
                    dock: dock
                )
            }
            .onChange(of: systemInsets) { _ in
                resizeContainer(to: currentContainerSize == .zero ? containerSize : currentContainerSize)
                // A resize that makes the content FIT must also return
                // the scroll offset to 0 — otherwise a leftover offset
                // from the small-window phase shifts the grown bar
                // left/up off-center (0.0.0.47, owner: enlarge from
                // tiny → bar too far up; shrink→tool→grow → too far
                // left). clampScrollOffset's maxima collapse to 0
                // when everything fits, which recenters exactly.
                clampScrollOffset(
                    visibleSize: visibleSize,
                    containerSize: containerSize,
                    dock: dock
                )
            }
            .onChange(of: naturalWidth) { _ in
                // Page and orientation-dependent widths must update the saved
                // travel ratio as well as the visible viewport. Do not interfere
                // with the in-flight drag's own immediate repositioning.
                guard !isDragging else { return }
                resizeContainer(to: currentContainerSize == .zero ? containerSize : currentContainerSize)
                // 0.0.0.42: EVERY width change clamps the scroll offset to
                // the new page end — including pen-detail shrink via
                // subtool change (fountain pen -> marker), which only
                // fires naturalWidth, never selectedMainTool. That was
                // "bar gets smaller but does not slide under maximum".
                clampScrollOffset(
                    visibleSize: visibleSize,
                    containerSize: containerSize,
                    dock: dock
                )
            }
            .onChange(of: geometry.frame(in: .global)) { newFrame in
                containerOrigin = newFrame.origin
            }
        }
    }

    private func resizeContainer(to newSize: CGSize) {
        let oldSize = previousContainerSize
        let oldInsets = positionMemory?.safeAreaInsets ?? .zero
        let layoutDock = positionMemory?.dock ?? toolbarDockSide
        let layoutNaturalWidth = naturalWidth(for: layoutDock)
        let oldNaturalWidth = positionMemory?.naturalWidth ?? layoutNaturalWidth
        previousContainerSize = newSize
        currentContainerSize = newSize
        guard oldSize != newSize || oldInsets != systemInsets || oldNaturalWidth != layoutNaturalWidth else { return }
        guard hasPosition else {
            let initialCenter = ToolbarDockGeometry.initialCenter(
                for: newSize,
                dock: toolbarDockSide, safeAreaInsets: systemInsets,
                naturalWidth: naturalWidth
            )
            withAnimation(nil) {
                toolbarCenter = initialCenter
            }
            positionMemory = ToolbarDockPositionMemory(
                containerSize: newSize,
                center: initialCenter,
                visibleSize: ToolbarDockGeometry.visibleSize(for: newSize, dock: toolbarDockSide, safeAreaInsets: systemInsets, naturalWidth: naturalWidth),
                dock: toolbarDockSide,
                safeAreaInsets: systemInsets,
                naturalWidth: naturalWidth
            )
            hasPosition = true
            return
        }
        guard newSize.width > 0, newSize.height > 0 else { return }
        if isDragging {
            // Re-anchor an in-flight gesture after a resize without animating
            // it. Recompute the input/gripper and scroll offsets as well; just
            // resetting the translation would reintroduce a position jump.
            let previousTranslation = dragStartTranslation
            if let start = dragStartPointerLocation {
                let pointer = CGPoint(
                    x: start.x + lastDragTranslation.width - previousTranslation.width,
                    y: start.y + lastDragTranslation.height - previousTranslation.height
                )
                let currentCenter = currentGripperCenter(for: newSize)
                dragStartPointerLocation = pointer
                dragStartGripperCenter = currentCenter
                dragStartLocalPointerOffset = ToolbarDockGeometry.inverseRotatedOffset(
                    CGSize(
                        width: pointer.x - currentCenter.x,
                        height: pointer.y - currentCenter.y
                    ),
                    dock: toolbarDockSide,
                    in: newSize
                )
                captureDragStartScrollOffset(for: newSize, currentCenter: currentCenter)
            }
            dragStartCenter = toolbarCenter
            dragStartTranslation = lastDragTranslation
            return
        }
        let onlyWidthChanged = oldSize == newSize && oldInsets == systemInsets
            && (positionMemory?.dock ?? toolbarDockSide) == toolbarDockSide
        // Width-only changes anchor to the bar's leading edge (pure
        // geometry from the stored center/visible size): every existing
        // control keeps its exact screen position, only the far edge
        // moves, and overflow is clipped instead of reflowing content.
        // Interpolating a center and a changing width would move the gripper
        // even with a correct final anchor; the synchronized easeInOut pair
        // (position wrapper + bar content, both keyed to naturalWidth)
        // keeps the leading edge fixed while the far edge slides.
        withAnimation(nil) {
            let dock = positionMemory?.dock ?? toolbarDockSide
            let dockNaturalWidth = naturalWidth(for: dock)
            let newVisibleSize = ToolbarDockGeometry.visibleSize(
                for: newSize,
                dock: dock,
                safeAreaInsets: systemInsets,
                naturalWidth: dockNaturalWidth
            )
            let newCenter: CGPoint
            if onlyWidthChanged, let memory = positionMemory {
                newCenter = memory.centerPreservingLeadingEdge(for: dockNaturalWidth)
            } else {
                newCenter = positionMemory?.withNaturalWidth(dockNaturalWidth).center(
                    for: newSize,
                    safeAreaInsets: systemInsets
                ) ?? ToolbarDockGeometry.initialCenter(
                    for: newSize,
                    dock: dock,
                    safeAreaInsets: systemInsets,
                    naturalWidth: dockNaturalWidth
                )
            }
            toolbarDockSide = dock
            toolbarCenter = newCenter
            positionMemory = ToolbarDockPositionMemory(
                containerSize: newSize,
                center: newCenter,
                visibleSize: newVisibleSize,
                dock: dock,
                safeAreaInsets: systemInsets,
                naturalWidth: dockNaturalWidth,
                preserveCenter: onlyWidthChanged
            )
        }
    }

    /// Glides the scroll offset back to the CURRENT page's end when it
    /// exceeds that page's maximum (symmetric edge margins). The
    /// per-page content width makes this a shrink/resize correction
    /// rather than a standing range limit: UIScrollView's physical
    /// maximum already equals the page maximum. Runs at scroll-idle
    /// (iOS 18+) and on every width/tool/resize change — "bar got
    /// smaller: check the maximum and scroll back if needed".
    private func clampScrollOffset(
        visibleSize: CGSize,
        containerSize: CGSize,
        dock: ToolbarDockSide,
        proxy providedProxy: ScrollViewProxy? = nil
    ) {
        guard #available(iOS 17.0, *) else { return }
        // Deferred to the next runloop turn (0.0.0.48): the scroll
        // tracking origins this clamp reads are only current AFTER
        // the layout that follows a resize/tool change. Calling it
        // synchronously inside onChange read stale origins and
        // silently returned — the leftover offset then shifted the
        // bar on the next enlarge/tool change (owner crown bug).
        DispatchQueue.main.async { [self] in
            performClampScrollOffset(
                visibleSize: visibleSize,
                containerSize: containerSize,
                dock: dock,
                proxy: providedProxy
            )
        }
    }

    private func performClampScrollOffset(
        visibleSize: CGSize,
        containerSize: CGSize,
        dock: ToolbarDockSide,
        proxy providedProxy: ScrollViewProxy? = nil
    ) {
        guard #available(iOS 17.0, *) else { return }
        let canScrollLong = visibleSize.width < naturalWidth - 0.5
        let canScrollShort = visibleSize.height < ToolbarLayout.naturalHeight - 0.5
        // Symmetric maxima (0.0.0.42): the scroll content carries the
        // edge margin as padding on BOTH ends, so at offset 0 the bar
        // starts one margin from the viewport edge and at maximum it
        // must END one margin from the opposite edge. The old formula
        // counted only the leading margin and left the trailing end
        // flush (0pt) — "side distances always different".
        let maxX = max(
            0,
            (canScrollLong ? 2 * ToolbarLayout.edgeMargin : 0)
                + naturalWidth - visibleSize.width
        )
        let maxY = max(
            0,
            (canScrollShort ? 2 * ToolbarLayout.edgeMargin : 0)
                + ToolbarLayout.naturalHeight - visibleSize.height
        )
        guard let contentOrigin = scrollTracking.contentOrigin,
              let viewportOrigin = scrollTracking.viewportOrigin else { return }
        let globalDelta = CGSize(
            width: viewportOrigin.x - contentOrigin.x,
            height: viewportOrigin.y - contentOrigin.y
        )
        let local = ToolbarDockGeometry.inverseRotatedOffset(
            globalDelta, dock: dock, in: containerSize
        )
        let currentOffset = CGPoint(
            x: max(local.width, 0),
            y: max(local.height, 0)
        )
        let clamped = CGPoint(
            x: min(max(currentOffset.x, 0), maxX),
            y: min(max(currentOffset.y, 0), maxY)
        )
        guard clamped != currentOffset,
              let proxy = providedProxy ?? scrollTracking.proxy else { return }
        withAnimation(.easeOut(duration: 0.25)) {
            proxy.scrollTo(clamped, anchor: .topLeading)
        }
    }

    @ViewBuilder
    private func toolbarScrollContent(
        containerSize: CGSize,
        visibleSize: CGSize,
        dock: ToolbarDockSide
    ) -> some View {
        // The viewport and the complete bar are different sizes. Keeping the
        // natural-size background and controls inside the ScrollView lets the
        // entire bar travel behind the screen edge while scrolling.
        let canScrollLongAxis = visibleSize.width < naturalWidth - 0.5
        let canScrollShortAxis = visibleSize.height < ToolbarLayout.naturalHeight - 0.5
        let scrollAxes: Axis.Set = switch (canScrollLongAxis, canScrollShortAxis) {
        case (true, true): [.horizontal, .vertical]
        case (true, false): [.horizontal]
        case (false, true): [.vertical]
        case (false, false): []
        }
        let rotation = ToolbarDockGeometry.rotation(for: dock, in: containerSize)
        let contentSize = CGSize(
            width: naturalWidth,
            height: ToolbarLayout.naturalHeight
        )
        // Keep the rounded ends and the settled scroll ends visually separated
        // from the window edge. The padding belongs to the scrollable content,
        // not to the viewport, so the bar can still be dragged fully off-screen.
        let horizontalScrollPadding = canScrollLongAxis ? ToolbarLayout.edgeMargin : 0
        let verticalScrollPadding = canScrollShortAxis ? ToolbarLayout.edgeMargin : 0
        ZStack {
            // Single always-present ScrollView (Agent4, 0.0.0.39). The
            // old plain-stack <-> ScrollView switch swapped the whole
            // hierarchy whenever the bar gained/lost its scrollable
            // overflow (app resize), and the scroll view re-anchored
            // its content — the bar visibly jumped when first touched
            // after a resize. The scroll view therefore always stays
            // mounted and enabled; its content width is the CURRENT
            // page's natural width (0.0.0.43), so every page — eraser
            // included — carries its own physical scroll maximum and
            // the offset clamp below only glides back after shrinks.
            ScrollViewReader { proxy in
            // Refresh the stored proxy EVERY render (0.0.0.40): a proxy
            // captured once via onAppear can go stale when the scroll
            // view hierarchy is rebuilt, after which scrollTo silently
            // no-ops — the old clamp then never fired ("sometimes can
            // scroll too far"). The box is reference-type, so this
            // write publishes nothing.
            let _ = { scrollTracking.proxy = proxy }()
            ScrollView(
                scrollAxes.isEmpty ? [.horizontal, .vertical] : scrollAxes,
                showsIndicators: false
            ) {
                ZStack(alignment: .topLeading) {
                    toolbarBackground
                        .frame(width: contentSize.width, height: contentSize.height)
                    toolbarContent(containerSize: containerSize)
                        .frame(width: contentSize.width, height: contentSize.height)
                    toolbarBorder(for: contentSize)
                }
                .frame(width: contentSize.width, height: contentSize.height)
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: ToolbarLayout.cornerRadius,
                        style: .continuous
                    )
                )
                .padding(.horizontal, horizontalScrollPadding)
                // Per-page scroll content (0.0.0.43, owner's smart
                // maximum): the content is exactly THIS page's natural
                // width plus the edge pads, so UIScrollView's own
                // maximum offset IS the current page's maximum — for
                // every page, eraser included. The old fixed padding
                // to the widest (pen) page left a dead scroll range
                // that only a clamp could tame, and clamps that fire
                // mid-touch or not at all read as scroll bugs.
                // Shrinking pages are handled by the offset clamp on
                // every natural-width change (.onChange below).
                .padding(.vertical, verticalScrollPadding)
                // Live offset tracking for the clamp: this background
                // reader rides the scroll content; its global origin
                // minus the viewport's (reader below) is the offset.
                .background(
                    GeometryReader { geo in
                        let _ = { scrollTracking.contentOrigin = geo.frame(in: .global).origin }()
                        Color.clear
                    }
                )
            }
            .frame(width: visibleSize.width, height: visibleSize.height)
            // Never hard-disable scrolling (0.0.0.43): each page's
            // content width defines its own maximum, so the scroll
            // view is always live and simply has no range when the
            // page fits. The old !canScroll disable read as "cannot
            // scroll at all" on exactly those pages.
            .scrollDisabled(isDragging || isGripperPressed)
            .meanduneOnScrollIdle {
                // Fresh builder proxy (not the stored copy): the one
                // guaranteed-live handle at scroll-idle time.
                clampScrollOffset(
                    visibleSize: visibleSize,
                    containerSize: containerSize,
                    dock: dock,
                    proxy: proxy
                )
            }
            .onAppear { scrollTracking.proxy = proxy }
            }
        }
        .background(
            GeometryReader { geo in
                let _ = { scrollTracking.viewportOrigin = geo.frame(in: .global).origin }()
                Color.clear
            }
        )
        .frame(width: visibleSize.width, height: visibleSize.height)
        .shadow(
            color: colorScheme == .dark
                ? Color.black.opacity(0.28)
                : Color.black.opacity(0.06),
            radius: 7,
            x: 0,
            y: 3
        )
        .rotationEffect(rotation)
        .environment(\.toolbarContentRotation, Angle.radians(-rotation.radians))
        .environment(\.toolbarDockSide, dock)
        .environment(\.toolbarIsDragging, isDragging)
        // Orientation changes during a drag are deliberate jumps. In
        // particular, do not let matched geometry or crossfades interpolate
        // the controls through the quarter-turn.
        .transaction { transaction in
            if isDragging {
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        }
        .animation(nil, value: dock)
    }

    private func toolbarContent(containerSize: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            HStack(spacing: 0) {
                gripperSection(containerSize: containerSize)
                toolbarDivider()
                mainToolsSection()
                toolPages()
            }
            .padding(ToolbarLayout.outerPadding)
            .frame(
                width: naturalWidth,
                height: ToolbarLayout.naturalHeight
            )
        }
        .frame(
            width: naturalWidth,
            height: ToolbarLayout.naturalHeight
        )
        .transaction { transaction in
            if isDragging {
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        }
        // Same fixed curve as the position wrapper: width and center
        // interpolate together, leading edge anchored, far edge sliding.
        .animation(.easeInOut(duration: 0.28), value: naturalWidth)
    }

    private func toolPages() -> some View {
        // Only the selected page is in the tree. The previous design kept
        // every page mounted at opacity 0 — and pages that start invisible
        // never realized their content on device (the eraser page stayed
        // empty through three different section constructions while the
        // initially-selected pencil page worked, because it had been
        // visible since launch). Conditional insertion realizes eagerly.
        // Pages CROSSFADE with the right edge anchored (owner,
        // 0.0.0.46: "beim wechseln von tools sollte alles rechts
        // stehen bleiben und überblenden — war schon so, jetzt nicht
        // mehr"). The 0.0.0.39 slide-from-trailing replaced the old
        // fade and moved the content's resting edge; trailing
        // alignment keeps the right edge fixed while the container
        // width animates, and opacity crossfades the pages.
        ZStack(alignment: .topTrailing) {
            toolPage(for: selectedMainTool)
                .id(selectedMainTool)
                .frame(
                    width: toolPageWidth(for: selectedMainTool),
                    height: ToolbarLayout.sectionHeight
                )
                .transition(.opacity)
        }
        .frame(
            width: currentToolPageWidth,
            height: ToolbarLayout.sectionHeight
        )
        .clipped()
        .animation(.easeInOut(duration: 0.28), value: currentToolPageWidth)
        .animation(pageAnimation, value: selectedMainTool)
    }

    @ViewBuilder
    private func toolPage(for tool: MainTool) -> some View {
        HStack(spacing: 0) {
            // Every page owns this divider, including the initially empty
            // pages. The whole page crossfades, divider included.
            toolbarDivider()
            switch tool {
            case .pencil:
                subtoolsSection(isActive: selectedMainTool == .pencil)
                toolbarDivider()
                subtoolDetailPages(isActive: selectedMainTool == .pencil)
            case .eraser:
                eraserSubtoolsSection(isActive: selectedMainTool == .eraser)
                toolbarDivider()
                eraserSizeSection(isActive: selectedMainTool == .eraser)
            default:
                // All other main tools deliberately have a thin empty page.
                Spacer(minLength: 0)
            }
        }
        .frame(
            width: toolPageWidth(for: tool),
            height: ToolbarLayout.sectionHeight
        )
        .clipped()
        .animation(.easeInOut(duration: 0.28), value: toolPageWidth(for: tool))
    }

    private func subtoolDetailPages(isActive: Bool) -> some View {
        ZStack(alignment: .topLeading) {
            if usesPenDetails {
                // This is one shared page, not three visually identical
                // pages. Switching between these three pen subtools therefore
                // does not crossfade or rebuild the thickness/color controls.
                HStack(spacing: 0) {
                    thicknessSection(isActive: isActive)
                    colorsSection(isActive: isActive)
                }
                .frame(
                    width: ToolbarLayout.detailPageWidth,
                    height: ToolbarLayout.sectionHeight
                )
                .opacity(isActive ? 1 : 0)
                .allowsHitTesting(isActive)
            } else {
                // All non-pen subtool pages are deliberately empty. They can
                // still crossfade without adding any controls to the page.
                ForEach(Subtool.allCases.filter { !$0.isPenDetailed }, id: \.self) { subtool in
                    Color.clear
                        .frame(
                            width: ToolbarLayout.emptyDetailWidth,
                            height: ToolbarLayout.sectionHeight
                        )
                        .opacity(isActive && selectedSubtool == subtool ? 1 : 0)
                        .allowsHitTesting(false)
                }
            }
        }
        .frame(
            width: currentDetailPageWidth,
            height: ToolbarLayout.sectionHeight
        )
        .animation(.easeInOut(duration: 0.28), value: currentDetailPageWidth)
        .animation(nil, value: usesPenDetails)
    }

    private var gripperBackdrop: some View {
        // This view is laid out inside the gripper's own ZStack. Its frame and
        // the gripper hit area therefore use exactly the same origin and size.
        GripperBackdropShape(cornerRadius: ToolbarLayout.cornerRadius)
            .fill(ToolbarColors.gripperBase(for: colorScheme))
            .frame(
                width: ToolbarLayout.gripperBackdropSize.width,
                height: ToolbarLayout.gripperBackdropSize.height
            )
            .offset(ToolbarLayout.gripperBackdropOffset)
            .opacity(gripperBackgroundOpacity)
            .animation(.easeInOut(duration: 0.18), value: gripperBackgroundOpacity)
            .allowsHitTesting(false)
    }

    private var toolbarBackground: some View {
        RoundedRectangle(
            cornerRadius: ToolbarLayout.cornerRadius,
            style: .continuous
        )
        .fill(ToolbarColors.background(for: colorScheme))
    }

    private func toolbarBorder(for size: CGSize) -> some View {
        let inset = ToolbarLayout.borderInset
        // Center the smaller stroke inside the full-size bar. A topLeading
        // ZStack would otherwise shift the rim up/left and make those edges
        // look thinner than the bottom and right edges.
        return ZStack {
            RoundedRectangle(
                cornerRadius: max(0, ToolbarLayout.cornerRadius - inset),
                style: .continuous
            )
            .stroke(ToolbarColors.border(for: colorScheme), lineWidth: 1.25)
            .frame(
                width: max(0, size.width - (2 * inset)),
                height: max(0, size.height - (2 * inset))
            )
        }
        .frame(width: size.width, height: size.height)
    }

    private func toolbarDivider() -> some View {
        Rectangle()
            .fill(ToolbarColors.divider(for: colorScheme))
            .frame(width: ToolbarLayout.dividerWidth, height: ToolbarLayout.dividerHeight)
    }

    private func feedbackLocation(in view: UIView, globalLocation: CGPoint) -> CGPoint {
        // DragGesture supplies global coordinates. Convert that point for the
        // current feedback view instead of consulting a single global touch;
        // concurrent touches may belong to different controls.
        guard let window = view.window else { return globalLocation }
        return view.convert(globalLocation, from: window)
    }

    private func currentGripperCenter(
        for size: CGSize,
        contentWidth: CGFloat? = nil
    ) -> CGPoint {
        // The UIKit probe includes scrolling and the current rotation. Fall
        // back to pure geometry during the first layout pass or in previews.
        if let window = gripperInteractionTarget.window {
            let frame = gripperInteractionTarget.frame(in: window)
            if !frame.isEmpty {
                return CGPoint(
                    x: frame.midX - containerOrigin.x,
                    y: frame.midY - containerOrigin.y
                )
            }
        }
        let visible = ToolbarDockGeometry.visibleSize(
            for: size,
            dock: toolbarDockSide,
            safeAreaInsets: systemInsets,
            naturalWidth: contentWidth ?? naturalWidth
        )
        return ToolbarDockGeometry.gripperCenter(
            forToolbarCenter: toolbarCenter,
            visibleSize: visible,
            dock: toolbarDockSide,
            in: size
        )
    }

    private func requestedInputLocation(translation: CGSize, size: CGSize) -> CGPoint {
        guard let start = dragStartPointerLocation else {
            return currentGripperCenter(for: size)
        }
        // This is the actual input position, not necessarily the gripper
        // center. The original input/gripper offset is retained while the
        // toolbar keeps its current orientation.
        return CGPoint(
            x: start.x + translation.width - dragStartTranslation.width,
            y: start.y + translation.height - dragStartTranslation.height
        )
    }

    private func requestedToolbarCenter(
        gripper: CGPoint,
        size: CGSize,
        dock: ToolbarDockSide
    ) -> CGPoint {
        // The requested dock owns the width during an orientation change.
        // Using the old toolbarDockSide here would mix a compact side-dock
        // gripper with a horizontal viewport (or vice versa).
        let visible = ToolbarDockGeometry.visibleSize(
            for: size,
            dock: dock,
            safeAreaInsets: systemInsets,
            naturalWidth: naturalWidth(for: dock)
        )
        let offset = ToolbarDockGeometry.gripperOffset(
            for: visible,
            dock: dock,
            in: size
        )
        // A previously scrolled bar can have its gripper away from the pure
        // geometry position. Carry that local scroll displacement through the
        // orientation change so the input remains exactly on the dots.
        let scrollOffset = ToolbarDockGeometry.rotatedOffset(
            dragStartScrollOffset,
            dock: dock,
            in: size
        )
        return CGPoint(
            x: gripper.x - offset.width - scrollOffset.width,
            y: gripper.y - offset.height - scrollOffset.height
        )
    }

    private func pointerLocation(inContainer globalLocation: CGPoint) -> CGPoint {
        CGPoint(
            x: globalLocation.x - containerOrigin.x,
            y: globalLocation.y - containerOrigin.y
        )
    }

    private func captureDragStartScrollOffset(for size: CGSize, currentCenter: CGPoint) {
        let visible = ToolbarDockGeometry.visibleSize(
            for: size,
            dock: toolbarDockSide,
            safeAreaInsets: systemInsets,
            naturalWidth: naturalWidth
        )
        // When the bar fits its viewport there is no scroll displacement to
        // model. Forcing zero here prevents a stale probe frame from
        // inventing an offset that would put the six dots beside the input
        // after an orientation change.
        let fitsViewport = visible.width >= naturalWidth - 0.5
            && visible.height >= ToolbarLayout.naturalHeight - 0.5
        if fitsViewport {
            dragStartScrollOffset = .zero
            return
        }
        let pureCenter = ToolbarDockGeometry.gripperCenter(
            forToolbarCenter: toolbarCenter,
            visibleSize: visible,
            dock: toolbarDockSide,
            in: size
        )
        let screenOffset = CGSize(
            width: currentCenter.x - pureCenter.x,
            height: currentCenter.y - pureCenter.y
        )
        dragStartScrollOffset = ToolbarDockGeometry.inverseRotatedOffset(
            screenOffset,
            dock: toolbarDockSide,
            in: size
        )
    }

    private func updateDragSafetyCircle(pointer: CGPoint) {
        guard let start = dragStartPointerLocation, !dragSafetyCircleExpired else { return }
        let dx = pointer.x - start.x
        let dy = pointer.y - start.y
        let radius = ToolbarLayout.naturalHeight / 2
        if sqrt(dx * dx + dy * dy) > radius {
            // Once the invisible circle has been crossed it stays irrelevant
            // for the rest of this drag, even if the input returns inside it.
            dragSafetyCircleExpired = true
        }
    }

    /// Resolve the requested dock from the six gripper dots, not just the
    /// input point. Keep the original local contact point under the input;
    /// each candidate orientation gets its own offset. Trying all four docks
    /// avoids mixing a compact side-dock gripper with a horizontal viewport.
    private func dragRequest(
        translation: CGSize,
        size: CGSize
    ) -> (dock: ToolbarDockSide, gripper: CGPoint, center: CGPoint)? {
        guard let startPointer = dragStartPointerLocation,
              dragStartGripperCenter != nil else { return nil }
        let pointer = CGPoint(
            x: startPointer.x + translation.width - dragStartTranslation.width,
            y: startPointer.y + translation.height - dragStartTranslation.height
        )
        // The gripper for a candidate dock always keeps the grabbed local
        // point under the input, so the six dots stay exactly on the input
        // in every orientation.
        func gripper(for candidate: ToolbarDockSide) -> CGPoint {
            let pointerOffset = ToolbarDockGeometry.rotatedOffset(
                dragStartLocalPointerOffset,
                dock: candidate,
                in: size
            )
            return CGPoint(
                x: pointer.x - pointerOffset.width,
                y: pointer.y - pointerOffset.height
            )
        }
        func result(for candidate: ToolbarDockSide) -> (dock: ToolbarDockSide, gripper: CGPoint, center: CGPoint) {
            let candidateGripper = gripper(for: candidate)
            return (
                dock: candidate,
                gripper: candidateGripper,
                center: requestedToolbarCenter(gripper: candidateGripper, size: size, dock: candidate)
            )
        }

        let current = toolbarDockSide
        guard hasDraggedToolbar && dragSafetyCircleExpired else {
            return result(for: current)
        }
        let currentPoints = ToolbarDockGeometry.gripperPoints(
            center: gripper(for: current),
            dock: current,
            in: size
        )
        let proposed = ToolbarDockGeometry.dockSide(
            forGripperPoints: currentPoints,
            in: size,
            preferredSide: current,
            safeAreaInsets: systemInsets
        )
        guard proposed != current else { return result(for: current) }
        // Stable fixed point only: switch solely if the proposed dock's own
        // (rotated) dots also choose that dock. The previous iterate-to-
        // convergence loop could oscillate A->B->A near a triangle border
        // and forced the last candidate, which made the bar's contents
        // flip/shift strangely and left the dots beside the input.
        let proposedPoints = ToolbarDockGeometry.gripperPoints(
            center: gripper(for: proposed),
            dock: proposed,
            in: size
        )
        let confirmed = ToolbarDockGeometry.dockSide(
            forGripperPoints: proposedPoints,
            in: size,
            preferredSide: current,
            safeAreaInsets: systemInsets
        )
        guard confirmed == proposed else { return result(for: current) }
        return result(for: proposed)
    }

    /// Shared drag finish (Agent4, 0.0.0.39): runs from the
    /// DragGesture's onEnded AND from the probe-session watchdog when
    /// the gesture was cancelled without onEnded. Idempotent via the
    /// token bump + state guard.
    private func finishGripperDrag(translation: CGSize, containerSize: CGSize) {
        dragFinishToken += 1
        guard isDragging || dragStartCenter != nil else { return }
                let size = currentContainerSize == .zero ? containerSize : currentContainerSize
                let finalPointer = requestedInputLocation(
                    translation: translation,
                    size: size
                )
                updateDragSafetyCircle(pointer: finalPointer)
                let request = dragRequest(
                    translation: translation,
                    size: size
                )
                let dock = request?.dock ?? toolbarDockSide
                let requestedCenter: CGPoint
                if let request {
                    requestedCenter = request.center
                } else {
                    let currentCenter = currentGripperCenter(for: size)
                    requestedCenter = requestedToolbarCenter(
                        gripper: currentCenter,
                        size: size,
                        dock: dock
                    )
                }
                let finalNaturalWidth = naturalWidth(for: dock)
                let visible = ToolbarDockGeometry.visibleSize(
                    for: size,
                    dock: dock,
                    safeAreaInsets: systemInsets,
                    naturalWidth: finalNaturalWidth
                )
                let finalCenter = ToolbarDockGeometry.settledCenter(
                    requestedCenter,
                    for: size,
                    visibleSize: visible,
                    dock: dock,
                    safeAreaInsets: systemInsets
                )
                positionMemory = ToolbarDockPositionMemory(
                    containerSize: size,
                    center: finalCenter,
                    visibleSize: visible,
                    dock: dock,
                    safeAreaInsets: systemInsets,
                    naturalWidth: finalNaturalWidth
                )
                dragStartCenter = nil
                dragStartGripperCenter = nil
                dragStartPointerLocation = nil
                dragStartLocalPointerOffset = .zero
                dragStartScrollOffset = .zero
                dragStartTranslation = .zero
                hasDraggedToolbar = false
                dragSafetyCircleExpired = false
                lastDragTranslation = .zero
                // End the drag first so the root transaction no longer
                // suppresses animation, then glide to the docked position.
                // (While dragging, switches jump; releasing glides.)
                isDragging = false
                isGripperPressed = false
                withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                    toolbarDockSide = dock
                    toolbarCenter = finalCenter
                }
    }

    private func gripperSection(containerSize: CGSize) -> some View {
        gripperInteractionTarget.onBegan = {
            isGripperPressed = true
        }
        gripperInteractionTarget.onEnded = {
            isGripperPressed = false
            // Drag watchdog (Agent4, 0.0.0.39): if the SwiftUI
            // DragGesture is cancelled mid-drag (the scroll view wins
            // the gesture), its onEnded NEVER fires and isDragging
            // stayed true forever — bar frozen, animations suppressed.
            // This probe-session end (UIKit level, always delivered)
            // schedules a finish 0.15s later; a normal onEnded finish
            // or a new drag bumps the token and invalidates it.
            let token = dragFinishToken
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                guard dragFinishToken == token, isDragging else { return }
                finishGripperDrag(
                    translation: lastDragTranslation,
                    containerSize: containerSize
                )
            }
        }

        let drag = DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                let size = currentContainerSize == .zero ? containerSize : currentContainerSize
                if dragStartCenter == nil || dragStartGripperCenter == nil
                    || dragStartPointerLocation == nil {
                    let currentCenter = currentGripperCenter(for: size)
                    let pointer = pointerLocation(inContainer: value.location)
                    dragStartCenter = toolbarCenter
                    dragStartGripperCenter = currentCenter
                    dragStartPointerLocation = pointer
                    let screenOffset = CGSize(
                        width: pointer.x - currentCenter.x,
                        height: pointer.y - currentCenter.y
                    )
                    dragStartLocalPointerOffset = ToolbarDockGeometry.inverseRotatedOffset(
                        screenOffset,
                        dock: toolbarDockSide,
                        in: size
                    )
                    captureDragStartScrollOffset(for: size, currentCenter: currentCenter)
                    // The first callback may already have a translation. Use
                    // it as the baseline so the bar does not jump on entry.
                    dragStartTranslation = value.translation
                    dragFinishToken += 1
                    hasDraggedToolbar = false
                    dragSafetyCircleExpired = false
                    // Haptic acknowledgement exactly once, at the moment
                    // the drag begins (first onChanged of this drag).
                    if let feedbackView = gripperInteractionTarget.feedbackView {
                        gripperInteractionTarget.dragStartFeedback(
                            view: feedbackView,
                            location: feedbackLocation(in: feedbackView, globalLocation: value.location)
                        )
                    }
                    // No dismissal backup here (Agent4): moving the bar
                    // starts with a touch-begin, which the single
                    // hitTest net already handled before this drag began.
                }
                lastDragTranslation = value.translation
                if value.translation != dragStartTranslation {
                    hasDraggedToolbar = true
                }
                let pointer = requestedInputLocation(
                    translation: value.translation,
                    size: size
                )
                updateDragSafetyCircle(pointer: pointer)
                isDragging = true
                isGripperPressed = true
                if let request = dragRequest(
                    translation: value.translation,
                    size: size
                ) {
                    // Haptics at the gripper fire only when the drag begins
                    // (the gripper target's first-touch feedback). Dock or
                    // orientation changes during the drag stay silent.
                    // No clamp and no animation here. Ordinary dragging keeps
                    // its original offset; a dock/orientation switch jumps
                    // immediately (no interpolation through the turn).
                    var effectiveRequest = request
                    let orientationChanged = (request.dock == .leading || request.dock == .trailing)
                        != (toolbarDockSide == .leading || toolbarDockSide == .trailing)
                    if orientationChanged {
                        // The new orientation's scroll viewport starts from
                        // pure geometry. Dropping the modeled scroll offset
                        // keeps the six dots exactly under the input.
                        dragStartScrollOffset = .zero
                        effectiveRequest = dragRequest(
                            translation: value.translation,
                            size: size
                        ) ?? request
                    }
                    var jumpTransaction = Transaction()
                    jumpTransaction.animation = nil
                    jumpTransaction.disablesAnimations = true
                    withTransaction(jumpTransaction) {
                        toolbarCenter = ToolbarDockGeometry.dragCenter(
                            effectiveRequest.center,
                            for: size
                        )
                        if hasDraggedToolbar { toolbarDockSide = effectiveRequest.dock }
                    }
                }
            }
            .onEnded { value in
                finishGripperDrag(
                    translation: value.translation,
                    containerSize: containerSize
                )
            }

        let gripperControls = ZStack(alignment: .topLeading) {
            gripperBackdrop
            GripperView(
                isPressed: isGripperPressed || isDragging,
                isHovered: isGripperHovered,
                centerDots: toolbarDockSide == .leading || toolbarDockSide == .trailing,
                onHoverChanged: { isGripperHovered = $0 }
            )
            .frame(
                width: ToolbarLayout.gripperWidth,
                height: ToolbarLayout.sectionHeight
            )
            ToolbarInteractionProbe(
                target: gripperInteractionTarget,
                size: CGSize(
                    width: ToolbarLayout.gripperWidth,
                    height: ToolbarLayout.sectionHeight
                )
            )
            .frame(
                width: ToolbarLayout.gripperWidth,
                height: ToolbarLayout.sectionHeight
            )
            .allowsHitTesting(false)
        }
        .frame(
            width: ToolbarLayout.gripperWidth,
            height: ToolbarLayout.sectionHeight
        )
        .contentShape(Rectangle())
        .highPriorityGesture(drag)

        return HStack(spacing: 0) {
            gripperControls
            Color.clear.frame(width: ToolbarLayout.gripperGap)
            historyControls()
            if isSideDocked {
                // This fixed spacer makes the post-rotation gap below Undo/Redo
                // explicit instead of relying on HStack's default alignment.
                Color.clear.frame(width: ToolbarLayout.sideDockHistoryDividerGap)
            }
        }
        .padding(.horizontal, ToolbarLayout.gripperPadding)
        .frame(
            width: ToolbarLayout.gripperSectionWidth(for: isSideDocked),
            height: ToolbarLayout.sectionHeight
        )
    }

    @ViewBuilder
    private func historyControls() -> some View {
        let historyWidth = ToolbarLayout.historySectionWidth
        if toolbarDockSide == .leading || toolbarDockSide == .trailing {
            // A local vertical row becomes a screen-horizontal row after the
            // parent's quarter-turn. Reverse the local order so Undo is left
            // and Redo is right on screen; button artwork stays upright.
            VStack(spacing: ToolbarLayout.historySpacing) {
                historyButton(
                    index: 1,
                    assetName: "wiederholen",
                    accessibilityLabel: "Vorgängig",
                    isEnabled: false
                )
                historyButton(
                    index: 0,
                    assetName: "rueckgaengig",
                    accessibilityLabel: "Rückgängig",
                    isEnabled: true
                )
            }
            .frame(
                width: ToolbarLayout.historyButtonSize,
                height: historyWidth
            )
        } else {
            HStack(spacing: ToolbarLayout.historySpacing) {
                historyButton(
                    index: 0,
                    assetName: "rueckgaengig",
                    accessibilityLabel: "Rückgängig",
                    isEnabled: true
                )
                historyButton(
                    index: 1,
                    assetName: "wiederholen",
                    accessibilityLabel: "Vorgängig",
                    isEnabled: false
                )
            }
            .frame(width: historyWidth, height: ToolbarLayout.sectionHeight)
        }
    }

    private func historyButton(
        index: Int,
        assetName: String,
        accessibilityLabel: String,
        isEnabled: Bool
    ) -> some View {
        ToolbarButton(
            content: ToolbarAssetImage(name: assetName),
            accessibilityLabel: accessibilityLabel,
            isSelected: false,
            isSelectionHighlighted: false,
            isInteractionHighlighted: historyInteractionHighlight == index,
            isHovered: historyHovered == index,
            isEnabled: isEnabled,
            feedbackWhenDisabled: true,
            size: ToolbarLayout.historyButtonSize,
            contentScale: 1,
            selectionStyle: .history,
            onHoverChanged: { hovering in
                withAnimation(.easeOut(duration: 0.12)) {
                    if hovering {
                        historyHovered = index
                    } else if historyHovered == index {
                        historyHovered = nil
                    }
                }
            },
            onPressedChanged: { pressed in
                withAnimation(.easeOut(duration: 0.12)) {
                    if pressed {
                        historyPressed = index
                    } else if historyPressed == index {
                        historyPressed = nil
                    }
                }
            },
            action: {}
        )
    }

    private func mainToolsSection() -> some View {
        let verticalDock = toolbarDockSide == .leading || toolbarDockSide == .trailing
        let orderedTools = ToolbarReadingOrder.items(
            MainTool.allCases,
            columns: 4,
            vertical: verticalDock
        )
        return LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.buttonSize), spacing: ToolbarLayout.gridSpacing),
                count: 4
            ),
            spacing: ToolbarLayout.gridSpacing
        ) {
            ForEach(orderedTools.indices, id: \.self) { index in
                if let tool = orderedTools[index] {
                    mainToolButton(tool)
                } else {
                    Color.clear
                        .frame(width: ToolbarLayout.buttonSize, height: ToolbarLayout.buttonSize)
                        .allowsHitTesting(false)
                }
            }
        }
        .padding(.horizontal, ToolbarLayout.mainSectionPadding)
        .padding(.vertical, 6)
        .frame(width: ToolbarLayout.mainSectionWidth, height: ToolbarLayout.sectionHeight)
        // The selection-circle spring is scoped to this section only, so
        // width/position corrections elsewhere stay instantaneous and no
        // existing control ever slides when the bar grows or shrinks.
        .animation(.spring(response: 0.55, dampingFraction: 0.85), value: selectedMainTool)
    }

    private func mainToolButton(_ tool: MainTool) -> some View {
        ToolbarButton(
            content: ToolbarAssetImage(
                name: tool == .eraser ? selectedEraserSubtool.assetName : tool.assetName
            ),
            accessibilityLabel: tool.rawValue,
            isSelected: selectedMainTool == tool,
            isSelectionHighlighted: selectedMainTool == tool,
            isInteractionHighlighted: mainInteractionHighlight == tool,
            isHovered: mainHovered == tool,
            selectionStyle: .accent,
            selectionNamespace: mainSelectionNamespace,
            selectionID: "main-tool-selection",
            // Improvised settings window (0.0.0.43): Extras opens the
            // Pencil shadow settings (PencilShadowSettingsView) in a
            // taller mini-window; its content is attached in
            // ToolbarButton below. All other tools keep the empty
            // standard window.
            floatingWindowTitle: tool == .extras ? "Pencil-Schatten" : tool.rawValue,
            floatingWindowSize: tool == .extras
                ? CGSize(width: 340, height: 430)
                : FloatingWindowConfiguration.defaultSize,
            onHoverChanged: { hovering in
                withAnimation(.easeOut(duration: 0.12)) {
                    if hovering {
                        mainHovered = tool
                    } else if mainHovered == tool {
                        mainHovered = nil
                    }
                }
            },
            onPressedChanged: { pressed in
                withAnimation(.easeOut(duration: 0.12)) {
                    if pressed {
                        mainPressed = tool
                    } else if mainPressed == tool {
                        mainPressed = nil
                    }
                }
            },
            action: {
                // Selection is committed only by Button's release action. The
                // transient press layer is then removed instead of flashing
                // blue; matchedGeometryEffect moves the persistent circle.
                // Deliberately NO withAnimation here: it would also animate
                // the bar's width/position corrections and make every
                // existing control slide. The selection spring is scoped
                // to mainToolsSection (.animation(value: selectedMainTool)).
                mainPressed = nil
                selectedMainTool = tool
            }
        )
    }

    private func subtoolsSection(isActive: Bool) -> some View {
        let verticalDock = toolbarDockSide == .leading || toolbarDockSide == .trailing
        let orderedTools = ToolbarReadingOrder.items(
            Subtool.allCases,
            columns: 4,
            vertical: verticalDock
        )
        return LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.buttonSize), spacing: ToolbarLayout.gridSpacing),
                count: 4
            ),
            spacing: ToolbarLayout.gridSpacing
        ) {
            ForEach(orderedTools.indices, id: \.self) { index in
                if let tool = orderedTools[index] {
                    subtoolButton(tool, isActive: isActive)
                } else {
                    Color.clear
                        .frame(width: ToolbarLayout.buttonSize, height: ToolbarLayout.buttonSize)
                        .allowsHitTesting(false)
                }
            }
        }
        .padding(.horizontal, ToolbarLayout.mainSectionPadding)
        .padding(.vertical, 6)
        .frame(width: ToolbarLayout.subtoolSectionWidth, height: ToolbarLayout.sectionHeight)
        .animation(.spring(response: 0.55, dampingFraction: 0.85), value: selectedSubtool)
    }

    private func subtoolButton(_ tool: Subtool, isActive: Bool) -> some View {
        ToolbarButton(
            content: ToolbarAssetImage(name: tool.assetName),
            accessibilityLabel: tool.rawValue,
            isSelected: selectedSubtool == tool,
            isSelectionHighlighted: selectedSubtool == tool,
            isInteractionHighlighted: subInteractionHighlight == tool,
            isHovered: subHovered == tool,
            interactionEnabled: isActive,
            selectionStyle: .accent,
            selectionNamespace: subtoolSelectionNamespace,
            selectionID: "subtool-selection",
            floatingWindowTitle: tool.rawValue,
            onHoverChanged: { hovering in
                withAnimation(.easeOut(duration: 0.12)) {
                    if hovering {
                        subHovered = tool
                    } else if subHovered == tool {
                        subHovered = nil
                    }
                }
            },
            onPressedChanged: { pressed in
                withAnimation(.easeOut(duration: 0.12)) {
                    if pressed {
                        subPressed = tool
                    } else if subPressed == tool {
                        subPressed = nil
                    }
                }
            },
            action: {
                // No withAnimation: switching subtools can change the bar
                // width (pen details appear/disappear), which must stay
                // instantaneous. The selection spring is scoped to
                // subtoolsSection.
                subPressed = nil
                selectedSubtool = tool
            }
        )
    }

    @ViewBuilder
    private func eraserSubtoolsSection(isActive: Bool) -> some View {
        let verticalDock = toolbarDockSide == .leading || toolbarDockSide == .trailing
        if verticalDock {
            // Side dock (bar quarter-turned): the first two types sit side
            // by side on screen, the third below them at the left. In
            // local (pre-rotation) cells that is:
            //   row0: Standard | (empty)
            //   row1: Präzision | Strich
            // (local +x reads as screen-down, local +y as screen-left).
            // The selected type's title stands screen-above the grid
            // (local leading side), counter-rotated to read upright.
            let grid = VStack(spacing: ToolbarLayout.gridSpacing) {
                HStack(spacing: ToolbarLayout.gridSpacing) {
                    eraserSubtoolButton(.standard, isActive: isActive)
                    Color.clear
                        .frame(width: ToolbarLayout.buttonSize, height: ToolbarLayout.buttonSize)
                        .allowsHitTesting(false)
                }
                HStack(spacing: ToolbarLayout.gridSpacing) {
                    eraserSubtoolButton(.precision, isActive: isActive)
                    eraserSubtoolButton(.stroke, isActive: isActive)
                }
            }
            HStack(spacing: 4) {
                Text(selectedEraserSubtool.title)
                    .font(AppTypography.font(size: 13))
                    .lineLimit(1)
                    .fixedSize()
                    .foregroundStyle(ToolbarColors.icon(for: colorScheme))
                    // Frame to the text's full width FIRST (the old 24pt
                    // frame truncated "Standard" to "S…"), then rotate;
                    // the outer frame restores the narrow layout box.
                    .frame(width: 84, height: 20)
                    .rotationEffect(.degrees(-90))
                    .frame(width: 24, height: 84)
                grid
            }
            .padding(.horizontal, 6)
            .frame(
                width: ToolbarLayout.eraserSubtoolSectionWidth,
                height: ToolbarLayout.sectionHeight
            )
        } else {
            // Top/bottom dock: large title with generous space above the
            // button row (much larger than before).
            VStack(spacing: 10) {
                Text(selectedEraserSubtool.title)
                    .font(AppTypography.font(size: 15))
                    .lineLimit(1)
                    .fixedSize()
                    .frame(maxWidth: .infinity, alignment: .center)
                    .foregroundStyle(ToolbarColors.icon(for: colorScheme))
                HStack(spacing: ToolbarLayout.gridSpacing) {
                    ForEach(EraserSubtool.allCases, id: \.self) { tool in
                        eraserSubtoolButton(tool, isActive: isActive)
                    }
                }
            }
            .padding(.horizontal, ToolbarLayout.mainSectionPadding)
            .padding(.vertical, 4)
            .frame(
                width: ToolbarLayout.eraserSubtoolSectionWidth,
                height: ToolbarLayout.sectionHeight
            )
        }
    }

    private func eraserSizeSection(isActive: Bool) -> some View {
        HStack(spacing: ToolbarLayout.eraserSizeSpacing) {
            ForEach(EraserSize.allCases, id: \.self) { size in
                eraserSizeButton(size, isActive: isActive)
            }
        }
        .padding(.horizontal, ToolbarLayout.mainSectionPadding)
        .frame(
            width: ToolbarLayout.eraserSizeSectionWidth,
            height: ToolbarLayout.sectionHeight
        )
    }

    @ViewBuilder
    private func eraserSizeButton(_ size: EraserSize, isActive: Bool) -> some View {
        EraserSizeCircleButton(
            size: size,
            isSelected: selectedEraserSize == size,
            isActive: isActive,
            onSelect: {
                // No dismissal backup here (Agent4) — the touch-begin on
                // this circle already closed any open mini-window via the
                // single hitTest net, before this action ran.
                guard isActive else { return }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                    selectedEraserSize = size
                }
            }
        )
    }

    @ViewBuilder
    private func eraserSubtoolButton(_ tool: EraserSubtool, isActive: Bool) -> some View {
        ToolbarButton(
            content: ToolbarAssetImage(name: tool.assetName),
            accessibilityLabel: tool.rawValue,
            isSelected: selectedEraserSubtool == tool,
            isSelectionHighlighted: selectedEraserSubtool == tool,
            isInteractionHighlighted: eraserInteractionHighlight == tool,
            isHovered: eraserHovered == tool,
            interactionEnabled: isActive,
            selectionStyle: .accent,
            selectionNamespace: eraserSelectionNamespace,
            selectionID: "eraser-subtool-selection",
            onHoverChanged: { hovering in
                withAnimation(.easeOut(duration: 0.12)) {
                    if hovering {
                        eraserHovered = tool
                    } else if eraserHovered == tool {
                        eraserHovered = nil
                    }
                }
            },
            onPressedChanged: { pressed in
                withAnimation(.easeOut(duration: 0.12)) {
                    if pressed {
                        eraserPressed = tool
                    } else if eraserPressed == tool {
                        eraserPressed = nil
                    }
                }
            },
            action: {
                eraserPressed = nil
                selectedEraserSubtool = tool
            }
        )
    }

    private func thicknessSection(isActive: Bool) -> some View {
        let verticalDock = toolbarDockSide == .leading || toolbarDockSide == .trailing
        let orderedWidths = ToolbarReadingOrder.items(
            LineWidth.allCases,
            columns: 2,
            vertical: verticalDock
        )
        return LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.buttonSize), spacing: ToolbarLayout.gridSpacing),
                count: 2
            ),
            spacing: ToolbarLayout.gridSpacing
        ) {
            ForEach(orderedWidths.indices, id: \.self) { index in
                if let width = orderedWidths[index] {
                    thicknessButton(width, isActive: isActive)
                } else {
                    Color.clear
                        .frame(width: ToolbarLayout.buttonSize, height: ToolbarLayout.buttonSize)
                        .allowsHitTesting(false)
                }
            }
        }
        .padding(.leading, ToolbarLayout.thicknessLeadingPadding)
        .padding(.trailing, ToolbarLayout.thicknessTrailingPadding)
        .padding(.vertical, 6)
        .frame(width: ToolbarLayout.thicknessSectionWidth, height: ToolbarLayout.sectionHeight)
    }

    private func thicknessButton(_ width: LineWidth, isActive: Bool) -> some View {
        ToolbarButton(
            content: LineWidthGlyph(
                lineWidth: width.previewLineWidth,
                // Keep both the width glyph and its persistent selection
                // circle neutral gray, never blue.
                color: ToolbarColors.icon(for: colorScheme)
            ),
            accessibilityLabel: width.rawValue,
            isSelected: selectedLineWidth == width,
            isSelectionHighlighted: selectedLineWidth == width,
            isInteractionHighlighted: widthInteractionHighlight == width,
            isHovered: widthHovered == width,
            interactionEnabled: isActive,
            selectionStyle: .neutral,
            selectionNamespace: widthSelectionNamespace,
            selectionID: "line-width-selection",
            floatingWindowTitle: width.rawValue,
            onHoverChanged: { hovering in
                withAnimation(.easeOut(duration: 0.12)) {
                    if hovering {
                        widthHovered = width
                    } else if widthHovered == width {
                        widthHovered = nil
                    }
                }
            },
            onPressedChanged: { pressed in
                withAnimation(.easeOut(duration: 0.12)) {
                    if pressed {
                        widthPressed = width
                    } else if widthPressed == width {
                        widthPressed = nil
                    }
                }
            },
            action: {
                widthPressed = nil
                withAnimation(.spring(response: 0.55, dampingFraction: 0.85)) {
                    selectedLineWidth = width
                }
            }
        )
    }

    private func colorsSection(isActive: Bool) -> some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.colorButtonSize), spacing: ToolbarLayout.gridSpacing),
                count: 5
            ),
            spacing: ToolbarLayout.gridSpacing
        ) {
            ForEach(Array(paletteStore.order.enumerated()), id: \.element) { _, option in
                colorButton(option, isActive: isActive)
                    // Press-and-hold to pick up, drag to rearrange —
                    // Apple's SYSTEM drag (0.0.0.48, researched):
                    // .onDrag opens a real drag session (incl. the
                    // Pencil lift/drop haptics custom gestures cannot
                    // produce), and the DropDelegate answers every
                    // hover with DropProposal(operation: .move), which
                    // is what removes the "+" copy badge — SwiftUI's
                    // .draggable/dropDestination always propose .copy
                    // and therefore always show the plus. Live swap on
                    // dropEntered like Photos rearranging.
                    .onDrag {
                        // System drag session lift feedback (0.0.0.49):
                        // light impact at pickup (the public-generator
                        // equivalent of the system lift feel).
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        draggingColorRaw = option.rawValue
                        return NSItemProvider(object: option.rawValue as NSString)
                    } preview: {
                        ColorDot(
                            displayColor: paletteStore.color(for: option),
                            isSelected: false,
                            colorScheme: colorScheme
                        )
                        .frame(width: 52, height: 52)
                    }
                    .onDrop(
                        of: [UTType.text],
                        delegate: ColorSlotDropDelegate(
                            target: option,
                            draggedRaw: { draggingColorRaw },
                            move: { raw, target in _ = moveColorSlot(raw, onto: target) },
                            finish: {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.5)
                                draggingColorRaw = nil
                                colorDragTranslation = .zero
                            }
                        )
                    )
            }
        }
        .padding(.leading, ToolbarLayout.colorSectionPadding)
        .padding(.trailing, ToolbarLayout.colorTrailingPadding)
        .padding(.vertical, 10)
        .frame(width: ToolbarLayout.colorsSectionWidth, height: ToolbarLayout.sectionHeight)
    }

    private func slotColor(_ option: ToolbarColorOption) -> UIColor {
        paletteStore.color(for: option)
    }

    private func moveColorSlot(_ raw: String?, onto target: ToolbarColorOption) -> Bool {
        guard let raw,
              let dragged = ToolbarColorOption(rawValue: raw),
              dragged != target,
              paletteStore.order.contains(dragged),
              paletteStore.order.contains(target) else { return false }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            paletteStore.move(dragged, onto: target)
        }
        UISelectionFeedbackGenerator().selectionChanged()
        return true
    }

    private func colorButton(_ option: ToolbarColorOption, isActive: Bool) -> some View {
        ColorButton(
            option: option,
            displayColor: slotColor(option),
            windowContent: AnyView(
                ColorPalettePickerView(store: paletteStore, option: option)
            ),
            windowLeadingButton: FloatingWindowLeadingButton(
                iconName: "pipette",
                onColorPicked: { picked in
                    paletteStore.setColor(picked, for: option)
                }
            ),
            interactionEnabled: isActive,
            magneticHoverEnabled: true,
            isSelected: selectedColor == option,
            isInteractionHighlighted: colorInteractionHighlight == option,
            isHovered: colorHovered == option,
            onHoverChanged: { hovering in
                withAnimation(.spring(response: 0.24, dampingFraction: 0.75)) {
                    if hovering {
                        colorHovered = option
                    } else if colorHovered == option {
                        colorHovered = nil
                    }
                }
            },
            onPressedChanged: { pressed in
                withAnimation(.spring(response: 0.24, dampingFraction: 0.65)) {
                    if pressed {
                        colorPressed = option
                    } else if colorPressed == option {
                        colorPressed = nil
                    }
                }
            },
            action: {
                colorPressed = nil
                withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
                    selectedColor = option
                }
            }
        )
    }
}

struct ToolbarAssetImage: View {
    @Environment(\.colorScheme) private var colorScheme
    let name: String

    var body: some View {
        if UIImage(named: name) != nil {
            Image(name)
                .renderingMode(.template)
                .resizable()
                .frame(width: ToolbarLayout.iconSize, height: ToolbarLayout.iconSize)
        } else {
            // Visible fallback instead of the near-invisible light
            // platzhalter square, so a missing asset can never silently
            // render as an empty button again.
            Text("?")
                .font(AppTypography.font(size: ToolbarLayout.iconSize * 0.7, emphasized: true))
                .foregroundStyle(ToolbarColors.icon(for: colorScheme))
                .frame(width: ToolbarLayout.iconSize, height: ToolbarLayout.iconSize)
        }
    }
}

struct LineWidthGlyph: View {
    let lineWidth: CGFloat
    let color: Color

    var body: some View {
        // Round caps add their diameter to the visible length. Slightly longer
        // paths for the thinner previews compensate for that optical shrinkage;
        // LineWidth.lineWidth (the drawing widths) is deliberately untouched.
        let lineLength = 22 - (lineWidth * 0.35)
        let centerX = ToolbarLayout.buttonSize / 2
        let centerY = ToolbarLayout.buttonSize / 2
        return Path { path in
            path.move(to: CGPoint(x: centerX - lineLength / 2, y: centerY))
            path.addLine(to: CGPoint(x: centerX + lineLength / 2, y: centerY))
        }
        .stroke(
            color,
            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
        )
        .frame(width: ToolbarLayout.buttonSize, height: ToolbarLayout.buttonSize)
    }
}

enum ToolbarSelectionStyle {
    case accent
    case neutral
    case history

    var hapticStyle: ToolbarHapticStyle {
        switch self {
        case .history, .accent, .neutral: return .impact
        }
    }
}

enum ToolbarHapticStyle {
    case impact
    case selection
}

// Each toolbar control owns a target and a real, button-sized UIKit probe.
// The probe is interaction-transparent, but lets the window calculate the
// exact current frame after scrolling, dragging, or a window resize.
final class ToolbarInteractionTarget: ObservableObject {
    @Published private(set) var isTouching = false

    let id = UUID()
    var hapticStyle: ToolbarHapticStyle
    var isInteractionEnabled: Bool
    var isEnabled: Bool
    let impactIntensity: CGFloat
    let releaseImpactIntensity: CGFloat
    let allowsInsideFloatingWindow: Bool
    let cancelsOnMove: Bool
    let canvasFeedbackEnabled: Bool
    /// Release feedback is suppressed only when a view disappears without a
    /// usable touch location. Pencil button acknowledgements deliberately use
    /// the canvas generator; finger/trackpad input keeps impact/selection.
    let releaseFeedbackEnabled: Bool
    /// The gripper acknowledges only its first contact. Other controls keep
    /// independent feedback for every simultaneous touch.
    let feedbackOnlyOnFirstTouch: Bool
    /// When false, begin() stays silent and the owner plays the single
    /// acknowledgement itself (gripper: at drag start, not on touch-down).
    let playsFeedbackOnBegin: Bool
    let minimumPressHold: TimeInterval
    /// Press visual with a guaranteed minimum visible duration. Driven by
    /// the target itself (not SwiftUI onChange, which coalesces a
    /// true->false flip inside one render cycle away) so even the fastest
    /// finger tap still shows the grow/shrink click animation.
    @Published private(set) var pressVisualActive = false
    private var pressVisualGeneration = 0
    private var pressBeganAt: CFTimeInterval = 0
    /// Window-space point of the latest begin(), used to make mini-window
    /// anchor frames robust even if a probe frame is stale under rotation.
    private(set) var beginPointInWindow: CGPoint?
    /// Whether the latest ended touch released inside this control's
    /// frame (expanded by 12pt) — the fast-tap recovery signal the
    /// button layer reads after the session ends (0.0.0.49).
    private(set) var lastReleaseInsideExpandedFrame = false
    /// Identity of the touch that began the latest session. Persists
    /// after end() (the window ends the session before the Button
    /// action runs) so present() can refuse reopening by the exact
    /// touch that dismissed the window (0.0.0.43).
    private(set) var beginTouchIdentifier: ObjectIdentifier?
    var onBegan: (() -> Void)?
    var onEnded: (() -> Void)?

    private weak var probeView: ToolbarInteractionProbeView?
    private weak var preparedView: UIView?
    private weak var preparedFeedbackView: UIView?
    private weak var preparedCanvasView: UIView?
    private var lastInputType: UITouch.TouchType?
    private var activeTouchCount = 0
    private var activeTouchKeys: Set<ObjectIdentifier> = []
    private var impactGenerator: UIImpactFeedbackGenerator?
    private var selectionGenerator: UISelectionFeedbackGenerator?
    // Any? keeps the stored property available on iOS 16. The concrete type is
    // only referenced inside iOS 17.5 availability branches below.
    private var canvasGenerator: Any?
    private(set) var frame = CGRect.zero

    init(
        hapticStyle: ToolbarHapticStyle = .selection,
        isInteractionEnabled: Bool = true,
        isEnabled: Bool = true,
        impactIntensity: CGFloat = 0.45,
        releaseImpactIntensity: CGFloat = 0.18,
        allowsInsideFloatingWindow: Bool = false,
        cancelsOnMove: Bool = true,
        canvasFeedbackEnabled: Bool = true,
        releaseFeedbackEnabled: Bool = true,
        feedbackOnlyOnFirstTouch: Bool = false,
        playsFeedbackOnBegin: Bool = true,
        minimumPressHold: TimeInterval = 0,
        onBegan: (() -> Void)? = nil,
        onEnded: (() -> Void)? = nil
    ) {
        self.hapticStyle = hapticStyle
        self.isInteractionEnabled = isInteractionEnabled
        self.isEnabled = isEnabled
        self.impactIntensity = impactIntensity
        self.releaseImpactIntensity = releaseImpactIntensity
        self.allowsInsideFloatingWindow = allowsInsideFloatingWindow
        self.cancelsOnMove = cancelsOnMove
        self.canvasFeedbackEnabled = canvasFeedbackEnabled
        self.releaseFeedbackEnabled = releaseFeedbackEnabled
        self.feedbackOnlyOnFirstTouch = feedbackOnlyOnFirstTouch
        self.playsFeedbackOnBegin = playsFeedbackOnBegin
        self.minimumPressHold = minimumPressHold
        self.onBegan = onBegan
        self.onEnded = onEnded
    }

    var feedbackView: UIView? {
        probeView
    }

    var window: UIWindow? {
        probeView?.window
    }

    func frame(in window: UIWindow? = nil) -> CGRect {
        refreshFrame(in: window)
        return frame
    }

    func attach(_ view: ToolbarInteractionProbeView) {
        probeView = view
        refreshFrame()
        prepareGenerators(for: view)
    }

    func detach(_ view: ToolbarInteractionProbeView) {
        guard probeView === view else { return }
        probeView = nil
        preparedView = nil
        preparedFeedbackView = nil
        preparedCanvasView = nil
        impactGenerator = nil
        selectionGenerator = nil
        if #available(iOS 17.5, *) {
            canvasGenerator = nil
        }
        frame = .zero
        end()
        lastInputType = nil
    }

    func refreshFrame(in window: UIWindow? = nil) {
        guard let probeView,
              let window = window ?? probeView.window else {
            frame = .zero
            return
        }
        let bounds = probeView.bounds
        let size = bounds.size == .zero ? probeView.interactionSize : bounds.size
        let rect = CGRect(origin: bounds.origin, size: size)
        frame = probeView.convert(rect, to: window)
    }

    func isAttached(to window: UIWindow) -> Bool {
        probeView?.window === window
    }

    @discardableResult
    func begin(
        view: UIView,
        location: CGPoint,
        inputType: UITouch.TouchType = .direct,
        touch: UITouch? = nil
    ) -> Bool {
        guard isInteractionEnabled, isEnabled else { return false }
        if let touch {
            let key = ObjectIdentifier(touch)
            beginTouchIdentifier = key
            // UIKit can deliver a duplicate began callback during a transition.
            // It must not add a second count or play duplicate feedback.
            if activeTouchKeys.contains(key) { return true }
            activeTouchKeys.insert(key)
        }
        let wasTouching = activeTouchCount > 0
        activeTouchCount += 1
        isTouching = true
        pressVisualGeneration += 1
        pressVisualActive = true
        pressBeganAt = CACurrentMediaTime()
        if let window = view.window {
            beginPointInWindow = view.convert(location, to: window)
        }
        lastReleaseInsideExpandedFrame = false
        lastInputType = inputType
        if !wasTouching { onBegan?() }
        if playsFeedbackOnBegin && (!feedbackOnlyOnFirstTouch || !wasTouching) {
            playFeedback(
                view: view,
                location: location,
                release: false,
                inputType: inputType
            )
        }
        return true
    }

    func end(
        view: UIView? = nil,
        location: CGPoint? = nil,
        touch: UITouch? = nil
    ) {
        guard isTouching || activeTouchCount > 0 || !activeTouchKeys.isEmpty else {
            return
        }
        guard let touch else {
            // Lifecycle cancellation ends every contact owned by this target.
            let inputType = lastInputType
            activeTouchKeys.removeAll()
            activeTouchCount = 0
            isTouching = false
            releasePressVisual()
            if releaseFeedbackEnabled, let view, let location {
                playFeedback(
                    view: view,
                    location: location,
                    release: true,
                    inputType: inputType
                )
            }
            lastInputType = nil
            onEnded?()
            return
        }

        let key = ObjectIdentifier(touch)
        guard activeTouchKeys.contains(key) else {
            // Another contact may still be active. Never end it because an
            // unknown or already-finished touch happened to arrive here.
            return
        }
        activeTouchKeys.remove(key)
        activeTouchCount = max(0, activeTouchCount - 1)
        if releaseFeedbackEnabled, let view, let location {
            playFeedback(
                view: view,
                location: location,
                release: true,
                inputType: touch.type
            )
        }
        // Fast-tap recovery signal (0.0.0.49): record whether THIS
        // touch released inside the expanded frame, so the button
        // layer can commit even when the SwiftUI Button missed a
        // very fast finger tap (press visual played, no switch).
        if let view, let window = view.window, let location {
            let releasePoint = view.convert(location, to: window)
            let controlFrame = frame(in: window)
            lastReleaseInsideExpandedFrame = !controlFrame.isEmpty
                && controlFrame.insetBy(dx: -12, dy: -12).contains(releasePoint)
        } else {
            lastReleaseInsideExpandedFrame = false
        }
        if activeTouchCount == 0 {
            isTouching = false
            releasePressVisual()
            lastInputType = nil
            onEnded?()
        } else {
            isTouching = true
        }
    }

    // The probe is only a geometry aid. UIKit's Pencil Pro generators need the
    // actual visible control hierarchy, not a transparent helper and not the
    // window root. Each probe's immediate superview is the button-sized ZStack
    // containing the visible control, so coordinates remain view-local too.
    private func resolvedFeedbackView(for view: UIView) -> UIView {
        if let probe = view as? ToolbarInteractionProbeView,
           let visibleControl = probe.superview {
            return visibleControl
        }
        return view
    }

    /// Canvas feedback must be associated with the actual app canvas, not a
    /// transparent probe or a tiny button superview. UIKit routes Pencil Pro
    /// haptics through the view that received the touch; the window's root
    /// view is that canvas and also gives every control one stable coordinate
    /// system while the toolbar moves or scrolls.
    private func canvasFeedbackView(for view: UIView) -> UIView {
        guard let window = view.window else { return view }
        return window.rootViewController?.view ?? window
    }

    private func feedbackLocation(
        _ location: CGPoint,
        in view: UIView,
        to feedbackView: UIView
    ) -> CGPoint {
        guard feedbackView !== view else { return location }
        return view.convert(location, to: feedbackView)
    }

    // Keep impact/selection generators on the visible control for other input
    // devices, but bind canvas feedback to the app's actual root canvas.
    private func prepareGenerators(for view: UIView) {
        let feedbackView = resolvedFeedbackView(for: view)
        let canvasView = canvasFeedbackView(for: view)
        if preparedView !== view
            || preparedFeedbackView !== feedbackView
            || preparedCanvasView !== canvasView {
            preparedView = view
            preparedFeedbackView = feedbackView
            preparedCanvasView = canvasView
            if #available(iOS 17.5, *) {
                impactGenerator = UIImpactFeedbackGenerator(style: .light, view: feedbackView)
                selectionGenerator = UISelectionFeedbackGenerator(view: feedbackView)
                canvasGenerator = UICanvasFeedbackGenerator(view: canvasView)
            } else {
                impactGenerator = UIImpactFeedbackGenerator(style: .light)
                selectionGenerator = UISelectionFeedbackGenerator()
            }
        }
        impactGenerator?.prepare()
        selectionGenerator?.prepare()
        if #available(iOS 17.5, *) {
            (canvasGenerator as? UICanvasFeedbackGenerator)?.prepare()
        }
    }

    private func playFeedback(
        view: UIView,
        location: CGPoint,
        release: Bool,
        inputType: UITouch.TouchType? = nil
    ) {
        // Keep this guard at the feedback boundary as well as in end(), so a
        // future lifecycle caller cannot accidentally synthesize a release.
        if release && !releaseFeedbackEnabled { return }
        let feedbackView = resolvedFeedbackView(for: view)
        prepareGenerators(for: view)
        let point = feedbackLocation(location, in: view, to: feedbackView)
        let intensity = release ? releaseImpactIntensity : impactIntensity
        // Pencil Pro routes tactile feedback through the canvas. Use the same
        // down/up acknowledgement as a button, but with the canvas generator
        // and coordinates in that canvas. Finger and trackpad input keep the
        // regular impact/selection generators.
        let feedbackInputType = inputType ?? lastInputType
        if #available(iOS 17.5, *), feedbackInputType == .pencil, canvasFeedbackEnabled {
            let canvasView = canvasFeedbackView(for: view)
            let canvasPoint = feedbackLocation(location, in: view, to: canvasView)
            let generator = canvasGenerator as? UICanvasFeedbackGenerator
            generator?.prepare()
            if release {
                generator?.pathCompleted(at: canvasPoint)
            } else {
                generator?.alignmentOccurred(at: canvasPoint)
            }
            return
        }
        // Location-based feedback silently does nothing when the point
        // lands outside the feedback view (e.g. convert() through the
        // rotated side-dock hierarchy). Fall back to the plain variants
        // so finger/trackpad haptics always fire.
        let pointInsideFeedbackView = feedbackView.bounds
            .insetBy(dx: -24, dy: -24).contains(point)
        if #available(iOS 17.5, *), pointInsideFeedbackView {
            switch hapticStyle {
            case .impact:
                impactGenerator?.impactOccurred(intensity: intensity, at: point)
            case .selection:
                selectionGenerator?.selectionChanged(at: point)
            }
        } else {
            switch hapticStyle {
            case .impact:
                impactGenerator?.impactOccurred(intensity: intensity)
            case .selection:
                selectionGenerator?.selectionChanged()
            }
        }
    }

    /// One-shot feedback when a gripper drag actually begins. The gripper
    /// target keeps begin() silent so this is the single acknowledgement.
    func dragStartFeedback(view: UIView, location: CGPoint) {
        guard isInteractionEnabled, isEnabled else { return }
        playFeedback(view: view, location: location, release: false)
    }

    private func releasePressVisual() {
        guard pressVisualActive else { return }
        let generation = pressVisualGeneration
        let elapsed = CACurrentMediaTime() - pressBeganAt
        let delay = max(0, minimumPressHold - elapsed)
        guard delay > 0 else {
            pressVisualActive = false
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, self.pressVisualGeneration == generation else { return }
            self.pressVisualActive = false
        }
    }

    func alignmentOccurred(view: UIView, location: CGPoint) {
        guard isInteractionEnabled, isEnabled, canvasFeedbackEnabled else { return }
        let canvasView = canvasFeedbackView(for: view)
        prepareGenerators(for: view)
        if #available(iOS 17.5, *) {
            let point = feedbackLocation(location, in: view, to: canvasView)
            let generator = canvasGenerator as? UICanvasFeedbackGenerator
            generator?.prepare()
            generator?.alignmentOccurred(at: point)
        }
    }

    func pathCompleted(view: UIView, location: CGPoint) {
        guard isInteractionEnabled, isEnabled, canvasFeedbackEnabled else { return }
        let canvasView = canvasFeedbackView(for: view)
        prepareGenerators(for: view)
        if #available(iOS 17.5, *) {
            let point = feedbackLocation(location, in: view, to: canvasView)
            let generator = canvasGenerator as? UICanvasFeedbackGenerator
            generator?.prepare()
            generator?.pathCompleted(at: point)
        }
    }
}

final class ToolbarInteractionRegistry {
    static let shared = ToolbarInteractionRegistry()

    private var targets: [UUID: ToolbarInteractionTarget] = [:]

    private init() {}

    func register(_ target: ToolbarInteractionTarget) {
        targets[target.id] = target
    }

    func unregister(_ target: ToolbarInteractionTarget) {
        targets.removeValue(forKey: target.id)
    }

    func target(
        at point: CGPoint,
        in window: UIWindow,
        floatingWindow: Bool? = nil
    ) -> ToolbarInteractionTarget? {
        let candidates = targets.values.compactMap { target -> ToolbarInteractionTarget? in
            target.refreshFrame(in: window)
            guard target.isInteractionEnabled,
                  target.isEnabled,
                  target.isAttached(to: window),
                  !target.frame.isEmpty,
                  target.frame.contains(point),
                  floatingWindow.map { target.allowsInsideFloatingWindow == $0 } ?? true else { return nil }
            return target
        }
        return candidates.sorted {
            ($0.frame.width * $0.frame.height)
                < ($1.frame.width * $1.frame.height)
        }.first
    }

    /// Raw frame containment over ALL registered targets (no
    /// enabled/attached filtering beyond a live probe frame). Used by
    /// CanvasInteractionView to pass touches through to SwiftUI
    /// controls that are dispatched through the hosting view itself:
    /// a point on any control frame there must reach the hosting
    /// view, a point on none of them is empty canvas.
    func containsAnyFrame(at point: CGPoint, in window: UIWindow) -> Bool {
        for target in targets.values {
            target.refreshFrame(in: window)
            if !target.frame.isEmpty && target.frame.contains(point) {
                return true
            }
        }
        return false
    }
}

final class ToolbarInteractionProbeView: UIView {
    weak var target: ToolbarInteractionTarget?
    var interactionSize = CGSize.zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        isAccessibilityElement = false
        accessibilityElementsHidden = true
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        isAccessibilityElement = false
        accessibilityElementsHidden = true
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if let target {
            target.attach(self)
            target.refreshFrame()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        target?.refreshFrame()
    }
}

struct ToolbarInteractionProbe: UIViewRepresentable {
    let target: ToolbarInteractionTarget
    let size: CGSize

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> ToolbarInteractionProbeView {
        let view = ToolbarInteractionProbeView()
        view.target = target
        view.interactionSize = size
        target.attach(view)
        ToolbarInteractionRegistry.shared.register(target)
        return view
    }

    func updateUIView(_ view: ToolbarInteractionProbeView, context: Context) {
        view.target = target
        view.interactionSize = size
        target.attach(view)
        ToolbarInteractionRegistry.shared.register(target)
        view.setNeedsLayout()
    }

    static func dismantleUIView(
        _ view: ToolbarInteractionProbeView,
        coordinator: Coordinator
    ) {
        guard let target = view.target else { return }
        ToolbarInteractionRegistry.shared.unregister(target)
        target.detach(view)
    }

    final class Coordinator {}
}

/// Subtle checkerboard "transparency" raster used as the eraser-size
/// circles' fill: alternating squares at low opacity over the bar, so the
/// field reads as designed transparency instead of empty glass.
/// Eraser size circle: identical fixed-size transparency raster for
/// every diameter, faint blue raster fill when selected. The circle's
/// SIZE never changes — not on hover, not on press, not on selection.
/// The strong hover/press animation plays entirely with rotation
/// wobble, raster shimmer, border/glow/color pulses.
private struct EraserSizeCircleButton: View {
    let size: EraserSize
    let isSelected: Bool
    let isActive: Bool
    let onSelect: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovered = false
    /// Frame-only probe registration: the topmost interaction view
    /// passes touches through to registered control frames, so the
    /// eraser circles need a probe frame in the registry like every
    /// other control. The target is disabled — it never starts a
    /// session, never plays haptics and never activates; it only
    /// publishes this circle's window frame.
    @StateObject private var interactionTarget = ToolbarInteractionTarget(
        hapticStyle: .selection,
        isInteractionEnabled: false,
        isEnabled: false
    )
    /// Animatable shimmer phase (0 <-> one full raster cell). Animating
    /// this CGFloat (instead of a Bool jump) redraws the checkerboard
    /// through the transition — a visible raster shimmer with zero
    /// size change anywhere.
    @State private var shimmerPhase: CGFloat = 0

    var body: some View {
        let accent = ToolbarColors.accentForeground(for: colorScheme)
        let borderColor: Color = isSelected
            ? accent
            : ToolbarColors.icon(for: colorScheme).opacity(isHovered ? 0.95 : 0.55)
        Button(action: onSelect) {
            ZStack {
                EraserSizeCheckerboard(
                    diameter: size.diameter,
                    isSelected: isSelected,
                    isHovered: isHovered,
                    phase: shimmerPhase
                )
                Circle()
                    .strokeBorder(
                        borderColor,
                        lineWidth: isSelected ? 2.75 : (isHovered ? 2.5 : 1.75)
                    )
                ToolbarInteractionProbe(
                    target: interactionTarget,
                    size: CGSize(width: size.diameter, height: size.diameter)
                )
                .frame(width: size.diameter, height: size.diameter)
                .allowsHitTesting(false)
            }
            .frame(width: size.diameter, height: size.diameter)
            .contentShape(Circle())
            // No rotation animation on the size circles (0.0.0.49,
            // owner) — hover keeps shimmer/shadow/border only.
            .shadow(color: accent.opacity(isHovered ? 0.7 : 0), radius: isHovered ? 16 : 0)
        }
        .buttonStyle(EraserSizeButtonStyle())
        .disabled(!isActive)
        .accessibilityLabel("Radierergröße \(size.rawValue)")
        .onHover { hovering in
            guard isActive else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                isHovered = hovering
                shimmerPhase = hovering ? 6 : 0
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: isSelected)
    }
}

private struct EraserSizeCheckerboard: View {
    let diameter: CGFloat
    var isSelected: Bool = false
    var isHovered: Bool = false
    /// Raster slide offset for the hover shimmer (0 or half a cell).
    var phase: CGFloat = 0
    @Environment(\.colorScheme) private var colorScheme

    /// Fixed cell size for ALL diameters — the transparency pattern
    /// keeps the identical square size at every eraser size.
    private let cell: CGFloat = 6

    var body: some View {
        Canvas { context, size in
            let accent = ToolbarColors.accentForeground(for: colorScheme)
            // Selected: the raster itself is faintly blue (weak wash +
            // soft blue squares — deliberately subtle). Unselected:
            // neutral gray squares that deepen on hover (gray play,
            // no size animation anywhere).
            let squareColor: Color
            if isSelected {
                squareColor = accent.opacity(
                    colorScheme == .dark
                        ? (isHovered ? 0.34 : 0.24)
                        : (isHovered ? 0.36 : 0.26)
                )
            } else if colorScheme == .dark {
                squareColor = Color.white.opacity(isHovered ? 0.24 : 0.14)
            } else {
                squareColor = Color.gray.opacity(isHovered ? 0.32 : 0.18)
            }
            if isSelected {
                context.fill(
                    Path(ellipseIn: CGRect(x: 0, y: 0, width: size.width, height: size.height)),
                    with: .color(accent.opacity(0.07))
                )
            }
            var row = 0
            var y: CGFloat = -cell + phase
            while y < size.height {
                var column = 0
                var x: CGFloat = -cell + phase
                while x < size.width {
                    if (row + column) % 2 == 0 {
                        context.fill(
                            Path(CGRect(x: x, y: y, width: cell, height: cell)),
                            with: .color(squareColor)
                        )
                    }
                    x += cell
                    column += 1
                }
                y += cell
                row += 1
            }
        }
        .frame(width: diameter, height: diameter)
        .clipShape(Circle())
        .allowsHitTesting(false)
    }
}

/// Press feedback for the eraser size circles: NO size change and no
/// growth anywhere — a strong springy press flash (opacity drop plus a
/// clear brightness dip, i.e. the circle darkens decisively while
/// pressed) with a fast spring back on release.
private struct EraserSizeButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.6 : 1)
            .brightness(configuration.isPressed ? -0.22 : 0)
            .animation(.spring(response: 0.22, dampingFraction: 0.45), value: configuration.isPressed)
    }
}

struct ToolbarButton<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.toolbarContentRotation) private var contentRotation: Angle
    @Environment(\.toolbarDockSide) private var toolbarDockSide: ToolbarDockSide?
    @Environment(\.toolbarIsDragging) private var isToolbarDragging: Bool

    let content: Content
    let accessibilityLabel: String
    let isSelected: Bool
    let isSelectionHighlighted: Bool
    let isInteractionHighlighted: Bool
    let isHovered: Bool
    let isEnabled: Bool
    let interactionEnabled: Bool
    let magneticHoverEnabled: Bool
    let feedbackWhenDisabled: Bool
    let size: CGFloat
    let contentScale: CGFloat
    let selectionStyle: ToolbarSelectionStyle
    let selectionNamespace: Namespace.ID?
    let selectionID: String?
    let floatingWindowTitle: String?
    let floatingWindowSize: CGSize
    let floatingWindowDirection: FloatingWindowDirection
    let floatingWindowContent: AnyView?
    let floatingWindowLeadingButton: FloatingWindowLeadingButton?
    let onHoverChanged: (Bool) -> Void
    let onPressedChanged: (Bool) -> Void
    let action: () -> Void

    @StateObject private var interactionTarget: ToolbarInteractionTarget
    @State private var selectionPulseGeneration = 0
    @State private var selectionPulseScale: CGFloat = 1
    /// Fast-tap recovery (0.0.0.49): set by the Button action;
    /// reset when a new touch session begins.
    @State private var actionFiredForTouch = false
    @State private var releaseFeedbackGeneration = 0
    @State private var releaseFeedback = false
    @State private var suppressInteractionBackground = false
    @State private var hoverTracker = MagneticHoverTracker()
    @State private var hoverLocation: CGPoint?

    init(
        content: Content,
        accessibilityLabel: String,
        isSelected: Bool,
        isSelectionHighlighted: Bool,
        isInteractionHighlighted: Bool,
        isHovered: Bool,
        isEnabled: Bool = true,
        interactionEnabled: Bool = true,
        magneticHoverEnabled: Bool = false,
        feedbackWhenDisabled: Bool = false,
        size: CGFloat = ToolbarLayout.buttonSize,
        contentScale: CGFloat = 1,
        selectionStyle: ToolbarSelectionStyle = .accent,
        selectionNamespace: Namespace.ID? = nil,
        selectionID: String? = nil,
        floatingWindowTitle: String? = nil,
        floatingWindowSize: CGSize = FloatingWindowConfiguration.defaultSize,
        floatingWindowDirection: FloatingWindowDirection = .generous,
        floatingWindowContent: AnyView? = nil,
        floatingWindowLeadingButton: FloatingWindowLeadingButton? = nil,
        onHoverChanged: @escaping (Bool) -> Void,
        onPressedChanged: @escaping (Bool) -> Void,
        action: @escaping () -> Void
    ) {
        let target = ToolbarInteractionTarget(
            hapticStyle: selectionStyle.hapticStyle,
            isInteractionEnabled: interactionEnabled,
            isEnabled: isEnabled || feedbackWhenDisabled,
            // A held control keeps its generic press feedback while the touch
            // is dragged away. Selection actions still commit only on release.
            cancelsOnMove: false,
            // Colors keep their immediate bounce; every other button
            // guarantees a visible press animation even on fast taps.
            minimumPressHold: (selectionStyle == .neutral && selectionNamespace == nil && size == ToolbarLayout.colorButtonSize) ? 0 : 0.18,
            onBegan: { onPressedChanged(true) },
            onEnded: { onPressedChanged(false) }
        )
        self._interactionTarget = StateObject(wrappedValue: target)
        self.content = content
        self.accessibilityLabel = accessibilityLabel
        self.isSelected = isSelected
        self.isSelectionHighlighted = isSelectionHighlighted
        self.isInteractionHighlighted = isInteractionHighlighted
        self.isHovered = isHovered
        self.isEnabled = isEnabled
        self.interactionEnabled = interactionEnabled
        self.magneticHoverEnabled = magneticHoverEnabled
        self.feedbackWhenDisabled = feedbackWhenDisabled
        self.size = size
        self.contentScale = contentScale
        self.selectionStyle = selectionStyle
        self.selectionNamespace = selectionNamespace
        self.selectionID = selectionID
        self.floatingWindowTitle = floatingWindowTitle
        self.floatingWindowSize = floatingWindowSize
        self.floatingWindowDirection = floatingWindowDirection
        self.floatingWindowContent = floatingWindowContent
        self.floatingWindowLeadingButton = floatingWindowLeadingButton
        self.onHoverChanged = onHoverChanged
        self.onPressedChanged = onPressedChanged
        self.action = action
    }

    private func triggerInteractionAnimation(scale: CGFloat = 1.08) {
        // Every new press/release invalidates the previous reset. This keeps a
        // fast second click from being erased by the first click's timer.
        selectionPulseGeneration += 1
        let generation = selectionPulseGeneration
        withAnimation(.spring(response: 0.10, dampingFraction: 0.62)) {
            selectionPulseScale = scale
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.055) {
            guard generation == selectionPulseGeneration else { return }
            withAnimation(.spring(response: 0.12, dampingFraction: 0.70)) {
                selectionPulseScale = 1
            }
        }
    }

    private func showReleaseFeedback() {
        releaseFeedbackGeneration += 1
        let generation = releaseFeedbackGeneration
        releaseFeedback = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
            guard generation == releaseFeedbackGeneration else { return }
            withAnimation(.easeOut(duration: 0.30)) {
                releaseFeedback = false
            }
        }
    }

    private func hideReleaseFeedback() {
        releaseFeedbackGeneration += 1
        releaseFeedback = false
    }

    private var labelMagneticOffset: CGSize {
        guard magneticHoverEnabled, let hoverLocation else { return .zero }
        return MagneticHover.offset(
            for: hoverLocation,
            velocity: hoverTracker.velocity,
            in: CGSize(width: size, height: size),
            maximumOffset: MagneticHover.maximumOffset
        )
    }

    /// The button commit (0.0.0.49: extracted from the Button
    /// closure so the fast-tap recovery in the touch-session end
    /// can run the exact same path when SwiftUI's Button misses a
    /// very fast finger tap).
    private func commitAction() {
        let wasSelected = isSelected
        // No release pulse: growth happens on press-down (in the
        // style). On release the button returns to normal size and
        // the gray press circle fades out; only then does a tool
        // selection slide in (via the caller's action below). Colors
        // are the exception and keep ColorButton's own bounce.
        suppressInteractionBackground = false
        // Colors keep their immediate reset; every other button
        // lets the gray circle linger and fade via the touch-end
        // path instead of vanishing the instant it is released.
        if selectionStyle == .neutral && selectionNamespace == nil
            && size == ToolbarLayout.colorButtonSize {
            hideReleaseFeedback()
        }
        selectionPulseScale = 1
        // No button-action dismissal backup (Agent4): this action
        // runs on touch-UP, after the window may already have
        // been (re)opened by an earlier action of the same tap —
        // firing dismiss() here is part of what made windows
        // close only via the bar and open+close together.
        // Dismissal happens solely at touch-begin in hitTest.
        // The disabled history item remains visually pressable, but its
        // action is suppressed. No undo/redo behavior is introduced.
        guard isEnabled else { return }
        let window = interactionTarget.window
        var anchorFrame = interactionTarget.frame(in: window)
        // The probe frame can be stale under the side-dock
        // quarter-turn; union it with a button-sized rect centered
        // on the actual touch-down point so the anchor exemption
        // (and the tail direction) always cover the real button.
        if let beginPoint = interactionTarget.beginPointInWindow {
            let anchorSize = anchorFrame.size == .zero
                ? CGSize(width: size, height: size)
                : anchorFrame.size
            let tapped = CGRect(
                x: beginPoint.x - anchorSize.width / 2,
                y: beginPoint.y - anchorSize.height / 2,
                width: anchorSize.width,
                height: anchorSize.height
            )
            anchorFrame = anchorFrame.union(tapped)
        }
        // A first tap commits a new selection. Only re-clicking the
        // already selected item opens its initially empty mini-window.
        let shouldOpenFloatingWindow = wasSelected && floatingWindowTitle != nil
        // The window has already ended this exact touch before the
        // Button action. Do not end another contact on the same target.
        action()
        if shouldOpenFloatingWindow, let title = floatingWindowTitle, let window {
            // Improvised content (0.0.0.43): the Extras button's
            // mini-window carries the Pencil shadow settings
            // from the PencilSpiegel22 package.
            let windowContent: AnyView? = floatingWindowContent
                ?? (accessibilityLabel == MainTool.extras.rawValue
                    ? AnyView(PencilShadowSettingsView())
                    : nil)
            FloatingWindowManager.shared.present(
                FloatingWindowConfiguration(
                    identifier: accessibilityLabel,
                    title: title,
                    size: floatingWindowSize,
                    direction: floatingWindowDirection,
                    dockSide: toolbarDockSide,
                    content: windowContent,
                    leadingButton: floatingWindowLeadingButton,
                    // Fluid height (0.0.0.49 module): windows with
                    // content (color picker, shadow settings) follow
                    // their content height.
                    fluidHeight: windowContent != nil
                ),
                anchorFrame: anchorFrame,
                in: window,
                initiatingTouchPoint: interactionTarget.beginPointInWindow,
                initiatingTouchID: interactionTarget.beginTouchIdentifier
            )
        }
    }

    private var backgroundMagneticOffset: CGSize {
        guard magneticHoverEnabled, let hoverLocation else { return .zero }
        return MagneticHover.offset(
            for: hoverLocation,
            velocity: hoverTracker.velocity,
            in: CGSize(width: size, height: size),
            maximumOffset: MagneticHover.backgroundMaximumOffset
        )
    }

    var body: some View {
        ZStack {
            Button {
                actionFiredForTouch = true
                commitAction()
            } label: {

                content
            }
            .buttonStyle(
                ToolbarButtonStyle(
                    hovered: isHovered,
                    selectionHighlighted: isSelectionHighlighted,
                    interactionHighlighted: isInteractionHighlighted,
                    selected: isSelected,
                    touching: interactionTarget.pressVisualActive,
                    releaseFeedback: releaseFeedback,
                    suppressInteractionBackground: suppressInteractionBackground,
                    enabled: isEnabled,
                    colorScheme: colorScheme,
                    size: size,
                    contentScale: contentScale,
                    selectionStyle: selectionStyle,
                    selectionNamespace: selectionNamespace,
                    selectionID: selectionID,
                    selectionPulseScale: selectionPulseScale,
                    animationsDisabled: isToolbarDragging,
                    interactionEnabled: interactionEnabled && (isEnabled || feedbackWhenDisabled),
                    magneticHoverEnabled: magneticHoverEnabled,
                    contentRotation: contentRotation,
                    labelMagneticOffset: labelMagneticOffset,
                    backgroundMagneticOffset: backgroundMagneticOffset
                )
            )
            .frame(width: size, height: size)
            .contentShape(Rectangle())
            .accessibilityLabel(accessibilityLabel)
            .accessibilityHint(isEnabled ? "Aktiviert" : "Derzeit nicht verfügbar")
            .accessibilityAddTraits(isSelected ? .isSelected : [])

            // This transparent UIKit probe supplies exact geometry and the
            // view-associated haptic target without intercepting the Button.
            ToolbarInteractionProbe(
                target: interactionTarget,
                size: CGSize(width: size, height: size)
            )
            .frame(width: size, height: size)
            .allowsHitTesting(false)
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        // One recognizer for the complete button. The style receives separate
        // icon/background offsets so no nested hover recognizers compete.
        .toolbarContinuousHover { phase in
            if isToolbarDragging {
                // While the bar travels under the input, buttons must not
                // light up or animate across an orientation jump.
                if hoverLocation != nil { onHoverChanged(false) }
                hoverTracker.end()
                hoverLocation = nil
                return
            }
            guard interactionEnabled && (isEnabled || feedbackWhenDisabled) else {
                if hoverLocation != nil { onHoverChanged(false) }
                hoverTracker.end()
                hoverLocation = nil
                return
            }
            switch phase {
            case .active(let newLocation):
                let wasActive = hoverLocation != nil
                hoverTracker.update(to: newLocation)
                hoverLocation = newLocation
                if !wasActive { onHoverChanged(true) }
            case .ended:
                if hoverLocation != nil { onHoverChanged(false) }
                hoverTracker.end()
                hoverLocation = nil
            }
        }
        .onChange(of: isToolbarDragging) { dragging in
            if dragging, hoverLocation != nil {
                onHoverChanged(false)
                hoverTracker.end()
                hoverLocation = nil
            }
        }
        .onChange(of: interactionTarget.isTouching) { touching in
            suppressInteractionBackground = false
            if touching {
                actionFiredForTouch = false
                hideReleaseFeedback()
            } else {
                // Fast-tap recovery (0.0.0.49): the Button action is
                // the primary commit. If it never fired (very fast
                // finger tap whose touch-up landed just outside the
                // SwiftUI hit rect — press visual played but the tool
                // did not switch), commit from the probe session's
                // release-inside-expanded-frame signal instead.
                let target = interactionTarget
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                    guard !actionFiredForTouch,
                          target.lastReleaseInsideExpandedFrame else { return }
                    actionFiredForTouch = true
                    commitAction()
                }
                // Growth is driven by the style's pressed spring (held for
                // a minimum duration inside the target, so even sub-frame
                // finger taps show it); on release the button returns
                // smoothly and the gray press circle fades out.
                showReleaseFeedback()
                withAnimation(.spring(response: 0.25, dampingFraction: 0.72)) {
                    selectionPulseScale = 1
                }
            }
        }
        .onChange(of: interactionEnabled) { enabled in
            interactionTarget.isInteractionEnabled = enabled
            if !enabled {
                if hoverLocation != nil { onHoverChanged(false) }
                hoverTracker.end()
                hoverLocation = nil
                interactionTarget.end()
            }
        }
        .onChange(of: isEnabled) { enabled in
            interactionTarget.isEnabled = enabled || feedbackWhenDisabled
            if !interactionTarget.isEnabled { interactionTarget.end() }
        }
        .onDisappear {
            if hoverLocation != nil { onHoverChanged(false) }
            hoverTracker.end()
            hoverLocation = nil
            interactionTarget.end()
        }
    }
}

struct ToolbarButtonStyle: ButtonStyle {
    let hovered: Bool
    let selectionHighlighted: Bool
    let interactionHighlighted: Bool
    let selected: Bool
    let touching: Bool
    let releaseFeedback: Bool
    let suppressInteractionBackground: Bool
    let enabled: Bool
    let colorScheme: ColorScheme?
    let size: CGFloat
    let contentScale: CGFloat
    let selectionStyle: ToolbarSelectionStyle
    let selectionNamespace: Namespace.ID?
    let selectionID: String?
    let selectionPulseScale: CGFloat
    let animationsDisabled: Bool
    let interactionEnabled: Bool
    let magneticHoverEnabled: Bool
    let contentRotation: Angle
    let labelMagneticOffset: CGSize
    let backgroundMagneticOffset: CGSize

    func makeBody(configuration: Configuration) -> some View {
        // UIKit's target is authoritative for Pencil input. Configuration's
        // pressed state remains a fallback for finger and trackpad delivery.
        let pressed = (touching || configuration.isPressed) && !suppressInteractionBackground
        let isColorControl = selectionStyle == .neutral
            && selectionNamespace == nil
            && size == ToolbarLayout.colorButtonSize
        // The transient press circle exists only while pressed. On release
        // it fades out (see interactionVisible/animation below) and the
        // persistent selection, if any, becomes the only circle again.
        // Color dots keep their previous press/bounce path.
        let interactionActive = isColorControl ? pressed : (pressed || releaseFeedback)
        let isThicknessControl = selectionStyle == .neutral
            && selectionNamespace != nil
        let selectionColor: Color
        let foreground: Color
        let selectionScale: CGFloat

        switch selectionStyle {
        case .accent:
            foreground = selectionHighlighted
                ? ToolbarColors.accentForeground(for: colorScheme)
                : ToolbarColors.icon(for: colorScheme)
            selectionScale = selected ? 1.03 : 1
            selectionColor = ToolbarColors.accent(for: colorScheme)
        case .neutral:
            foreground = ToolbarColors.icon(for: colorScheme)
            selectionScale = 1
            selectionColor = ToolbarColors.selectedNeutral(for: colorScheme)
        case .history:
            foreground = ToolbarColors.icon(for: colorScheme)
            selectionScale = 1
            selectionColor = .clear
        }

        let interactionColor: Color
        if interactionActive {
            // The click effect is gray on every control (colors excepted,
            // they never reach the accent/thickness branches). Even over a
            // selected blue tool the press circle is gray while held; the
            // blue selection circle underneath grows along and reappears
            // when the gray circle fades on release.
            if isThicknessControl {
                interactionColor = ToolbarColors.thicknessPressed(for: colorScheme)
            } else {
                interactionColor = ToolbarColors.neutralPressed(for: colorScheme)
            }
        } else {
            interactionColor = ToolbarColors.hovered(for: colorScheme)
        }

        // The persistent selection stays visible while a tool is clicked:
        // the transient gray circle sits on top of it only while pressed.
        let interactionVisible: Bool = suppressInteractionBackground
            ? false
            : selected && !interactionActive && !isColorControl
                ? false
                : interactionActive || hovered || interactionHighlighted
        // Press-down growth: the whole button (icon and every circle) grows
        // while held and returns to normal size on release. This applies at
        // the exact press moment, including re-clicking an already selected
        // item. The color dot deliberately keeps its historical bounce path.
        let pressScale: CGFloat = isColorControl ? 1 : (pressed ? 1.15 : 1)
        let circlePressScale: CGFloat = pressScale * selectionScale
        let labelInteractionScale: CGFloat
        if isColorControl {
            labelInteractionScale = pressed ? 0.94 : selectionScale
        } else {
            labelInteractionScale = selectionScale * pressScale
        }
        let backgroundSize = max(
            0,
            size - (2 * ToolbarLayout.buttonBackgroundInset)
        )
        let interactionAnimation: Animation? = (suppressInteractionBackground || animationsDisabled)
            ? nil
            : .easeOut(duration: pressed ? 0.10 : 0.30)
        return ZStack {
            ZStack {
                selectionBackground(
                    for: selectionColor,
                    pulseScale: circlePressScale,
                    backgroundSize: backgroundSize
                )
                interactionBackground(
                    for: interactionColor,
                    visible: interactionVisible,
                    scale: circlePressScale,
                    backgroundSize: backgroundSize
                )
            }
            .offset(backgroundMagneticOffset)
            configuration.label
                .frame(width: size, height: size)
                .foregroundStyle(foreground)
                .opacity(enabled ? 1 : 0.38)
                .scaleEffect(
                    labelInteractionScale
                        * contentScale
                )
                .rotationEffect(contentRotation)
                .offset(labelMagneticOffset)
        }
        .frame(width: size, height: size)
        .animation(animationsDisabled ? nil : .spring(response: 0.25, dampingFraction: 0.72), value: pressed)
        .animation(animationsDisabled ? nil : .spring(response: 0.30, dampingFraction: 0.65), value: contentScale)
        .animation(animationsDisabled ? nil : .easeOut(duration: 0.12), value: hovered)
        .animation(interactionAnimation, value: interactionVisible)
        .animation(nil, value: suppressInteractionBackground)
        // Selection movement keeps its established spring on release; during
        // a toolbar drag everything jumps instead of interpolating.
        .animation(animationsDisabled ? nil : .spring(response: 0.55, dampingFraction: 0.85), value: selectionHighlighted)
        .animation(animationsDisabled ? nil : .spring(response: 0.25, dampingFraction: 0.72), value: selectionPulseScale)
    }

    @ViewBuilder
    private func selectionBackground(
        for color: Color,
        pulseScale: CGFloat,
        backgroundSize: CGFloat
    ) -> some View {
        if selectionHighlighted {
            if let namespace = selectionNamespace, let id = selectionID {
                ZStack {
                    Circle()
                        .fill(color)
                        .frame(width: backgroundSize, height: backgroundSize)
                        .matchedGeometryEffect(id: id, in: namespace)
                }
                .scaleEffect(pulseScale)
            } else {
                Circle()
                    .fill(color)
                    .frame(width: backgroundSize, height: backgroundSize)
                    .scaleEffect(pulseScale)
            }
        }
    }

    private func interactionBackground(
        for color: Color,
        visible: Bool,
        scale: CGFloat,
        backgroundSize: CGFloat
    ) -> some View {
        Circle()
            .fill(color)
            .frame(width: backgroundSize, height: backgroundSize)
            .scaleEffect(scale)
            .opacity(visible ? 1 : 0)
    }
}

struct ColorButton: View {
    let option: ToolbarColorOption
    let displayColor: UIColor
    let windowContent: AnyView?
    /// Optional top-leading window button (pipette in color windows).
    var windowLeadingButton: FloatingWindowLeadingButton? = nil
    let interactionEnabled: Bool
    let magneticHoverEnabled: Bool
    let isSelected: Bool
    let isInteractionHighlighted: Bool
    let isHovered: Bool
    let onHoverChanged: (Bool) -> Void
    let onPressedChanged: (Bool) -> Void
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var bounceScale: CGFloat = 1
    @State private var bounceGeneration = 0

    var body: some View {
        ToolbarButton(
            content: ColorDot(
                displayColor: displayColor,
                isSelected: isSelected,
                colorScheme: colorScheme
            ),
            accessibilityLabel: option.rawValue,
            isSelected: isSelected,
            isSelectionHighlighted: false,
            isInteractionHighlighted: isInteractionHighlighted,
            isHovered: isHovered,
            interactionEnabled: interactionEnabled,
            magneticHoverEnabled: magneticHoverEnabled,
            size: ToolbarLayout.colorButtonSize,
            contentScale: bounceScale,
            selectionStyle: .neutral,
            floatingWindowTitle: "Farbe",
            floatingWindowSize: CGSize(width: 360, height: 460), // fallback before first fluid report (0.0.0.49: content height drives)
            floatingWindowContent: windowContent,
            floatingWindowLeadingButton: windowLeadingButton,
            onHoverChanged: onHoverChanged,
            onPressedChanged: onPressedChanged,
            action: {
                // Colors keep their own earlier grow/shrink bounce. The
                // generic toolbar pulse is intentionally not applied to them.
                triggerBounce()
                action()
            }
        )
    }

    private func triggerBounce() {
        bounceGeneration += 1
        let generation = bounceGeneration
        withAnimation(.spring(response: 0.16, dampingFraction: 0.45)) {
            bounceScale = 1.24
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
            guard generation == bounceGeneration else { return }
            withAnimation(.spring(response: 0.24, dampingFraction: 0.42)) {
                bounceScale = 0.90
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            guard generation == bounceGeneration else { return }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.62)) {
                bounceScale = 1
            }
        }
    }
}

/// Drop delegate for color-dot rearranging (0.0.0.48): proposes
/// .move (no "+" badge — see colorsSection) and swaps live on entry.
private struct ColorSlotDropDelegate: DropDelegate {
    let target: ToolbarColorOption
    let draggedRaw: () -> String?
    let move: (String?, ToolbarColorOption) -> Void
    let finish: () -> Void

    func dropEntered(info: DropInfo) {
        move(draggedRaw(), target)
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func dropExited(info: DropInfo) {}

    func performDrop(info: DropInfo) -> Bool {
        finish()
        return true
    }
}

struct ColorDot: View {
    let displayColor: UIColor
    let isSelected: Bool
    let colorScheme: ColorScheme?

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(displayColor))
                .frame(width: ToolbarLayout.colorDotSize, height: ToolbarLayout.colorDotSize)
            Circle()
                .stroke(Color(displayColor.darkerColor()), lineWidth: 1.2)
                .frame(
                    width: ToolbarLayout.colorDotSize - 2,
                    height: ToolbarLayout.colorDotSize - 2
                )
            Circle()
                .stroke(ToolbarColors.colorRing(for: colorScheme), lineWidth: 1.25)
                .frame(width: 20, height: 20)
                .opacity(isSelected ? 1 : 0)
                .scaleEffect(isSelected ? 1 : 0.72)
        }
        .animation(.easeInOut(duration: 0.18), value: isSelected)
    }
}

struct GripperBackdropShape: Shape {
    let cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let radius = min(cornerRadius, min(rect.width / 2, rect.height / 2))
        guard radius > 0 else { return Path(rect) }

        // Rounded only on the bar's left edge; the right edge stays square so
        // the backdrop meets the gripper cleanly without corner overhang.
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + radius, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
        path.addArc(
            center: CGPoint(x: rect.minX + radius, y: rect.maxY - radius),
            radius: radius,
            startAngle: .degrees(90),
            endAngle: .degrees(180),
            clockwise: false
        )
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
        path.addArc(
            center: CGPoint(x: rect.minX + radius, y: rect.minY + radius),
            radius: radius,
            startAngle: .degrees(180),
            endAngle: .degrees(270),
            clockwise: false
        )
        path.closeSubpath()
        return path
    }
}

struct GripperView: View {
    let isPressed: Bool
    let isHovered: Bool
    /// Side-docked, the dots sit CENTERED (0.0.0.49, owner); the
    /// horizontal-dock optical offset applies only otherwise.
    let centerDots: Bool
    let onHoverChanged: (Bool) -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let dotColor = ToolbarColors.icon(for: colorScheme)
        let dotOpacity = isPressed ? 0.85 : (isHovered ? 0.70 : 0.55)
        let grid = VStack(spacing: ToolbarLayout.gridSpacing) {
            ForEach(0..<ToolbarLayout.gripperRowCount, id: \.self) { _ in
                HStack(spacing: ToolbarLayout.gridSpacing) {
                    ForEach(0..<ToolbarLayout.gripperColumnCount, id: \.self) { _ in
                        Circle()
                            .fill(dotColor.opacity(dotOpacity))
                            .frame(
                                width: ToolbarLayout.gripperDotSize,
                                height: ToolbarLayout.gripperDotSize
                            )
                    }
                }
            }
        }
        .frame(
            width: ToolbarLayout.gripperGridWidth,
            height: ToolbarLayout.gripperGridHeight,
            alignment: .center
        )

        return ZStack {
            grid
                // Move only the glyph, never the backdrop or hit frame. The
                // parent rotation is intentionally retained for vertical docks.
                .offset(x: centerDots ? 0 : ToolbarLayout.gripperDotHorizontalOffset)
        }
        .frame(
            width: ToolbarLayout.gripperWidth,
            height: ToolbarLayout.sectionHeight,
            alignment: .center
        )
        .contentShape(Rectangle())
        .onHover { onHoverChanged($0) }
        .accessibilityLabel("Werkzeugleiste verschieben")
        .accessibilityHint("Gedrückt halten und ziehen")
    }
}
