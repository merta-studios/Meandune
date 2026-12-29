import SwiftUI
import UIKit
import Combine

enum MainTool: String, CaseIterable {
    case pencil = "Stift"
    case eraser = "Radierer"
    case lasso = "Lasso"
    case highlighter = "Textmarker"
    case shapes = "Formen"
    case text = "Text"
    case extras = "Extras"
    case plus = "Plus"

    var assetName: String {
        switch self {
        case .pencil: return "stift"
        case .eraser: return "radierer-teil"
        case .lasso: return "lasso-frei"
        case .highlighter: return "textmarker"
        case .shapes: return "formen"
        case .text: return "text"
        case .extras: return "zubehoer"
        case .plus: return "plus"
        }
    }
}

enum Subtool: String, CaseIterable {
    case fountainPen = "Füller"
    case ballpoint = "Fineliner"
    case brush = "Pinsel"
    case marker = "Marker"
    case pencil = "Bleistift"
    case tape = "Tape"
    case laserPointer = "Laser Pointer"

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
        if colorScheme == .dark {
            switch self {
            case .black: return Color(red: 0.18, green: 0.18, blue: 0.20)
            case .darkBlue: return Color(red: 0.20, green: 0.34, blue: 0.68)
            case .red: return Color(red: 0.95, green: 0.32, blue: 0.34)
            case .green: return Color(red: 0.30, green: 0.72, blue: 0.43)
            case .turquoise: return Color(red: 0.20, green: 0.82, blue: 0.80)
            case .purple: return Color(red: 0.68, green: 0.46, blue: 0.84)
            case .orange: return Color(red: 1.0, green: 0.60, blue: 0.22)
            case .yellow: return Color(red: 1.0, green: 0.86, blue: 0.30)
            case .pink: return Color(red: 1.0, green: 0.48, blue: 0.68)
            case .skyBlue: return Color(red: 0.38, green: 0.72, blue: 1.0)
            }
        }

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

    func innerBorderColor(for colorScheme: ColorScheme?) -> Color {
        if colorScheme == .dark {
            // The inner rim must remain darker than the dark palette color.
            // A white rim visually reverses the intended depth in Dark Mode.
            return Color.black.opacity(0.42)
        }

        switch self {
        case .black: return Color(red: 0.02, green: 0.02, blue: 0.02)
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
        gripperWidth + gripperGap + historySectionWidth + (2 * gripperPadding)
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

    static var naturalWidth: CGFloat {
        (2 * outerPadding) + gripperSectionWidth + dividerWidth
            + mainSectionWidth + toolPageWidth
    }

    static func visibleSize(for container: CGSize) -> CGSize {
        // Use the whole available edge when the bar does not fit. The full
        // natural-size bar lives inside the ScrollView and can overhang the
        // trailing screen edge instead of being shrunk on both sides.
        let width = min(naturalWidth, max(0, container.width))
        let height = min(naturalHeight, max(0, container.height))
        return CGSize(width: width, height: height)
    }

    static func canScroll(for container: CGSize) -> Bool {
        let visible = visibleSize(for: container)
        return visible.width < naturalWidth - 0.5 || visible.height < naturalHeight - 0.5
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
        // Dark-mode interaction surfaces start from black, just as light-mode
        // surfaces start from white; they must not become bright white overlays.
        colorScheme == .dark ? Color.black : Color.gray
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
            ? Color.black.opacity(0.20)
            : Color.gray.opacity(0.10)
    }

    static func pressed(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color.black.opacity(0.30)
            : Color.gray.opacity(0.22)
    }

    static func selectedNeutral(for colorScheme: ColorScheme?) -> Color {
        // The persistent thickness selection is only a little lighter than the
        // previous version; it is separate from the transient click/hover layer.
        colorScheme == .dark
            ? Color.black.opacity(0.50)
            : Color.gray.opacity(0.38)
    }

    static func neutralPressed(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color.black.opacity(0.46)
            : Color.gray.opacity(0.38)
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

struct ToolbarView: View {
    @Environment(\.colorScheme) private var colorScheme

    let systemInsets: UIEdgeInsets

    init(systemInsets: UIEdgeInsets = .zero) {
        self.systemInsets = systemInsets
    }

    @State private var selectedMainTool: MainTool = .pencil
    @State private var selectedSubtool: Subtool = .fountainPen
    @State private var selectedLineWidth: LineWidth = .veryThin
    @State private var selectedColor: ToolbarColorOption = .black

    @State private var mainHovered: MainTool?
    @State private var mainPressed: MainTool?
    @State private var subHovered: Subtool?
    @State private var subPressed: Subtool?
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
    @State private var dragStartPointerOffset = CGSize.zero
    @State private var dragStartScrollOffset = CGSize.zero
    @State private var dragStartTranslation = CGSize.zero
    @State private var dragSafetyCircleExpired = false
    @State private var dragZeroOffset = false
    @State private var lastDragTranslation = CGSize.zero
    @State private var isDragging = false
    @State private var isGripperPressed = false
    @State private var isGripperHovered = false
    @StateObject private var gripperInteractionTarget = ToolbarInteractionTarget(
        hapticStyle: .impact,
        impactIntensity: 0.18,
        releaseImpactIntensity: 0.08,
        cancelsOnMove: false,
        // The six-dot gripper acknowledges the began event only. In
        // particular, releasing the input must not emit a second path-completed
        // haptic; the other toolbar controls retain their normal feedback.
        canvasFeedbackEnabled: true,
        releaseFeedbackEnabled: false
    )
    // Each control family owns its selection circle. A subtool or width change
    // must never move or clear the main-tool selection (and vice versa).
    @Namespace private var mainSelectionNamespace
    @Namespace private var subtoolSelectionNamespace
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
            let visibleSize = ToolbarDockGeometry.visibleSize(for: containerSize, dock: dock, safeAreaInsets: systemInsets)
            let center = hasPosition
                ? toolbarCenter
                : ToolbarDockGeometry.initialCenter(for: containerSize, dock: dock, safeAreaInsets: systemInsets)

            ZStack(alignment: .topLeading) {
                toolbarScrollContent(
                    containerSize: containerSize,
                    visibleSize: visibleSize,
                    dock: dock
                )
                .position(x: center.x, y: center.y)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                previousContainerSize = containerSize
                currentContainerSize = containerSize
                containerOrigin = geometry.frame(in: .global).origin
                if !hasPosition {
                    let initialCenter = ToolbarDockGeometry.initialCenter(
                        for: containerSize,
                        dock: dock, safeAreaInsets: systemInsets
                    )
                    toolbarCenter = initialCenter
                    positionMemory = ToolbarDockPositionMemory(
                        containerSize: containerSize,
                        center: initialCenter,
                        visibleSize: visibleSize,
                        dock: dock, safeAreaInsets: systemInsets
                    )
                    hasPosition = true
                } else if positionMemory == nil {
                    positionMemory = ToolbarDockPositionMemory(
                        containerSize: containerSize,
                        center: toolbarCenter,
                        visibleSize: visibleSize,
                        dock: dock, safeAreaInsets: systemInsets
                    )
                }
            }
            .onChange(of: geometry.size) { newSize in
                resizeContainer(to: newSize)
            }
            .onChange(of: systemInsets) { _ in
                resizeContainer(to: currentContainerSize == .zero ? containerSize : currentContainerSize)
            }
            .onChange(of: geometry.frame(in: .global)) { newFrame in
                containerOrigin = newFrame.origin
            }
        }
    }

    private func resizeContainer(to newSize: CGSize) {
        let oldSize = previousContainerSize
        let oldInsets = positionMemory?.safeAreaInsets ?? .zero
        previousContainerSize = newSize
        currentContainerSize = newSize
        guard oldSize != newSize || oldInsets != systemInsets else { return }
        guard hasPosition else {
            let initialCenter = ToolbarDockGeometry.initialCenter(
                for: newSize,
                dock: toolbarDockSide, safeAreaInsets: systemInsets
            )
            withAnimation(nil) {
                toolbarCenter = initialCenter
            }
            positionMemory = ToolbarDockPositionMemory(
                containerSize: newSize,
                center: initialCenter,
                visibleSize: ToolbarDockGeometry.visibleSize(for: newSize, dock: toolbarDockSide, safeAreaInsets: systemInsets),
                dock: toolbarDockSide,
                safeAreaInsets: systemInsets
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
                dragStartPointerOffset = CGSize(
                    width: pointer.x - currentCenter.x,
                    height: pointer.y - currentCenter.y
                )
                captureDragStartScrollOffset(for: newSize, currentCenter: currentCenter)
            }
            dragStartCenter = toolbarCenter
            dragStartTranslation = lastDragTranslation
            return
        }
        withAnimation(nil) {
            let dock = positionMemory?.dock ?? toolbarDockSide
            let newCenter = positionMemory?.center(
                for: newSize,
                safeAreaInsets: systemInsets
            )
                ?? ToolbarDockGeometry.initialCenter(for: newSize, dock: dock, safeAreaInsets: systemInsets)
            toolbarDockSide = dock
            toolbarCenter = newCenter
            positionMemory = ToolbarDockPositionMemory(
                containerSize: newSize,
                center: newCenter,
                visibleSize: ToolbarDockGeometry.visibleSize(for: newSize, dock: dock, safeAreaInsets: systemInsets),
                dock: dock,
                safeAreaInsets: systemInsets
            )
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
        let canScrollLongAxis = visibleSize.width < ToolbarLayout.naturalWidth - 0.5
        let canScrollShortAxis = visibleSize.height < ToolbarLayout.naturalHeight - 0.5
        let scrollAxes: Axis.Set = switch (canScrollLongAxis, canScrollShortAxis) {
        case (true, true): [.horizontal, .vertical]
        case (true, false): [.horizontal]
        case (false, true): [.vertical]
        case (false, false): []
        }
        let canScroll = !scrollAxes.isEmpty
        let rotation = ToolbarDockGeometry.rotation(for: dock, in: containerSize)
        let contentSize = CGSize(
            width: ToolbarLayout.naturalWidth,
            height: ToolbarLayout.naturalHeight
        )
        // Keep the rounded ends and the settled scroll ends visually separated
        // from the window edge. The padding belongs to the scrollable content,
        // not to the viewport, so the bar can still be dragged fully off-screen.
        let horizontalScrollPadding = canScrollLongAxis ? ToolbarLayout.edgeMargin : 0
        let verticalScrollPadding = canScrollShortAxis ? ToolbarLayout.edgeMargin : 0
        ZStack {
            ScrollView(scrollAxes, showsIndicators: false) {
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
                .padding(.vertical, verticalScrollPadding)
            }
            .frame(width: visibleSize.width, height: visibleSize.height)
            .scrollDisabled(!canScroll || isDragging || isGripperPressed)
        }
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
        // Orientation changes during a drag are deliberate jumps. In
        // particular, do not let matched geometry or crossfades interpolate
        // the controls through the quarter-turn.
        .transaction { transaction in
            if isDragging { transaction.animation = nil }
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
                width: ToolbarLayout.naturalWidth,
                height: ToolbarLayout.naturalHeight
            )
        }
        .frame(
            width: ToolbarLayout.naturalWidth,
            height: ToolbarLayout.naturalHeight
        )
        .transaction { transaction in
            if isDragging { transaction.animation = nil }
        }
    }

    private func toolPages() -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(MainTool.allCases, id: \.self) { tool in
                toolPage(for: tool)
                    .frame(
                        width: ToolbarLayout.toolPageWidth,
                        height: ToolbarLayout.sectionHeight
                    )
                    .opacity(selectedMainTool == tool ? 1 : 0)
                    .allowsHitTesting(selectedMainTool == tool)
                    .animation(.easeInOut(duration: 0.22), value: selectedMainTool)
            }
        }
        .frame(
            width: ToolbarLayout.toolPageWidth,
            height: ToolbarLayout.sectionHeight
        )
    }

    @ViewBuilder
    private func toolPage(for tool: MainTool) -> some View {
        HStack(spacing: 0) {
            // Every page owns this divider, including the initially empty
            // pages. The whole page crossfades, divider included.
            toolbarDivider()
            if tool == .pencil {
                subtoolsSection(isActive: selectedMainTool == .pencil)
                toolbarDivider()
                subtoolDetailPages(isActive: selectedMainTool == .pencil)
            } else {
                // All other main tools intentionally start with an empty page.
                Spacer(minLength: 0)
            }
        }
        .frame(
            width: ToolbarLayout.toolPageWidth,
            height: ToolbarLayout.sectionHeight
        )
    }

    private func subtoolDetailPages(isActive: Bool) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Subtool.allCases, id: \.self) { subtool in
                subtoolDetailPage(for: subtool, isActive: isActive)
                    .frame(
                        width: ToolbarLayout.detailPageWidth,
                        height: ToolbarLayout.sectionHeight
                    )
                    .opacity(isActive && selectedSubtool == subtool ? 1 : 0)
                    .allowsHitTesting(isActive && selectedSubtool == subtool)
                    .animation(.easeInOut(duration: 0.22), value: selectedSubtool)
            }
        }
        .frame(
            width: ToolbarLayout.detailPageWidth,
            height: ToolbarLayout.sectionHeight
        )
    }

    @ViewBuilder
    private func subtoolDetailPage(for subtool: Subtool, isActive: Bool) -> some View {
        HStack(spacing: 0) {
            if subtool == .fountainPen {
                let detailActive = isActive && selectedSubtool == .fountainPen
                thicknessSection(isActive: detailActive)
                colorsSection(isActive: detailActive)
            } else {
                // Every other subtool gets its own empty page at the same size.
                Spacer(minLength: 0)
            }
        }
        .frame(
            width: ToolbarLayout.detailPageWidth,
            height: ToolbarLayout.sectionHeight
        )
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

    private func feedbackLocation(in view: UIView, fallback: CGPoint) -> CGPoint {
        // DragGesture uses global coordinates for stable translation. UIKit's
        // active touch still provides the authoritative view-local point for
        // spatial feedback, including while the toolbar itself is moving.
        SingleInputGate.shared.currentTouch?.location(in: view) ?? fallback
    }

    private func currentGripperCenter(for size: CGSize) -> CGPoint {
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
        let visible = ToolbarDockGeometry.visibleSize(for: size, dock: toolbarDockSide, safeAreaInsets: systemInsets)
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

    private func requestedDock(
        for pointer: CGPoint,
        size: CGSize
    ) -> ToolbarDockSide {
        guard dragSafetyCircleExpired else { return toolbarDockSide }
        return ToolbarDockGeometry.dockSide(
            for: pointer,
            in: size,
            preferredSide: toolbarDockSide,
            safeAreaInsets: systemInsets
        )
    }

    private func changesOrientation(
        from oldDock: ToolbarDockSide,
        to newDock: ToolbarDockSide,
        size: CGSize
    ) -> Bool {
        ToolbarDockGeometry.shouldRotate(for: oldDock, in: size)
            != ToolbarDockGeometry.shouldRotate(for: newDock, in: size)
    }

    private func requestedToolbarCenter(
        gripper: CGPoint,
        size: CGSize,
        dock: ToolbarDockSide
    ) -> CGPoint {
        let visible = ToolbarDockGeometry.visibleSize(for: size, dock: dock, safeAreaInsets: systemInsets)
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
            safeAreaInsets: systemInsets
        )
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

    /// Resolve the requested dock and toolbar center. Before a horizontal /
    /// vertical orientation switch the original input/gripper offset is
    /// preserved. That orientation switch anchors the six-dot center exactly
    /// to the input with zero offset. The invisible safety circle still locks
    /// only orientation, never the ordinary dragging motion.
    private func dragRequest(
        translation: CGSize,
        size: CGSize,
        zeroOffset: Bool
    ) -> (dock: ToolbarDockSide, gripper: CGPoint, center: CGPoint)? {
        guard dragStartPointerLocation != nil, dragStartGripperCenter != nil else { return nil }
        let pointer = requestedInputLocation(translation: translation, size: size)
        let dock = requestedDock(for: pointer, size: size)
        let gripper: CGPoint
        if zeroOffset {
            gripper = pointer
        } else {
            gripper = CGPoint(
                x: pointer.x - dragStartPointerOffset.width,
                y: pointer.y - dragStartPointerOffset.height
            )
        }
        return (
            dock: dock,
            gripper: gripper,
            center: requestedToolbarCenter(gripper: gripper, size: size, dock: dock)
        )
    }

    private func gripperSection(containerSize: CGSize) -> some View {
        gripperInteractionTarget.onBegan = {
            isGripperPressed = true
        }
        gripperInteractionTarget.onEnded = {
            isGripperPressed = false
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
                    dragStartPointerOffset = CGSize(
                        width: pointer.x - currentCenter.x,
                        height: pointer.y - currentCenter.y
                    )
                    dragZeroOffset = false
                    captureDragStartScrollOffset(for: size, currentCenter: currentCenter)
                    // The first callback may already have a translation. Use
                    // it as the baseline so the bar does not jump on entry.
                    dragStartTranslation = value.translation
                    dragSafetyCircleExpired = false
                }
                lastDragTranslation = value.translation
                let pointer = requestedInputLocation(
                    translation: value.translation,
                    size: size
                )
                updateDragSafetyCircle(pointer: pointer)
                let candidateDock = requestedDock(for: pointer, size: size)
                let dockChanged = candidateDock != toolbarDockSide
                if dockChanged,
                   changesOrientation(
                    from: toolbarDockSide,
                    to: candidateDock,
                    size: size
                   ) {
                    // Only a horizontal/vertical orientation switch resets
                    // the input anchor to zero offset. A same-orientation
                    // dock switch still jumps, but must not create a new offset.
                    dragZeroOffset = true
                }
                isDragging = true
                isGripperPressed = true
                if let request = dragRequest(
                    translation: value.translation,
                    size: size,
                    zeroOffset: dragZeroOffset
                ) {
                    if dockChanged, dragSafetyCircleExpired,
                       let feedbackView = gripperInteractionTarget.feedbackView {
                        gripperInteractionTarget.alignmentOccurred(
                            view: feedbackView,
                            location: feedbackLocation(in: feedbackView, fallback: value.location)
                        )
                    }
                    // No clamp and no animation here. Ordinary dragging keeps
                    // its original offset; a dock switch jumps immediately.
                    withAnimation(nil) {
                        toolbarCenter = ToolbarDockGeometry.dragCenter(
                            request.center,
                            for: size
                        )
                        toolbarDockSide = request.dock
                    }
                }
            }
            .onEnded { value in
                let size = currentContainerSize == .zero ? containerSize : currentContainerSize
                let finalPointer = requestedInputLocation(
                    translation: value.translation,
                    size: size
                )
                updateDragSafetyCircle(pointer: finalPointer)
                let finalDock = requestedDock(for: finalPointer, size: size)
                if finalDock != toolbarDockSide,
                   changesOrientation(
                    from: toolbarDockSide,
                    to: finalDock,
                    size: size
                   ) {
                    dragZeroOffset = true
                }
                let request = dragRequest(
                    translation: value.translation,
                    size: size,
                    zeroOffset: dragZeroOffset
                )
                let dock = request?.dock ?? finalDock
                let requestedCenter: CGPoint
                if let request {
                    requestedCenter = request.center
                } else {
                    let gripper = dragZeroOffset
                        ? finalPointer
                        : CGPoint(
                            x: finalPointer.x - dragStartPointerOffset.width,
                            y: finalPointer.y - dragStartPointerOffset.height
                        )
                    requestedCenter = requestedToolbarCenter(
                        gripper: gripper,
                        size: size,
                        dock: dock
                    )
                }
                let visible = ToolbarDockGeometry.visibleSize(
                    for: size,
                    dock: dock,
                    safeAreaInsets: systemInsets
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
                    safeAreaInsets: systemInsets
                )
                // Releasing also snaps: there is deliberately no spring or
                // glide toward the docked position in this version.
                withAnimation(nil) {
                    toolbarDockSide = dock
                    toolbarCenter = finalCenter
                }
                dragStartCenter = nil
                dragStartGripperCenter = nil
                dragStartPointerLocation = nil
                dragStartPointerOffset = .zero
                dragStartScrollOffset = .zero
                dragStartTranslation = .zero
                dragSafetyCircleExpired = false
                dragZeroOffset = false
                lastDragTranslation = .zero
                isDragging = false
                isGripperPressed = false
            }

        let gripperControls = ZStack(alignment: .topLeading) {
            gripperBackdrop
            GripperView(
                isPressed: isGripperPressed || isDragging,
                isHovered: isGripperHovered,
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

        return HStack(spacing: ToolbarLayout.gripperGap) {
            gripperControls
            historyControls()
        }
        .padding(.horizontal, ToolbarLayout.gripperPadding)
        .frame(
            width: ToolbarLayout.gripperSectionWidth,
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
            .frame(width: historyWidth, height: ToolbarLayout.sectionHeight)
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
                withAnimation(.spring(response: 0.24, dampingFraction: 0.75)) {
                    if hovering {
                        historyHovered = index
                    } else if historyHovered == index {
                        historyHovered = nil
                    }
                }
            },
            onPressedChanged: { pressed in
                withAnimation(.spring(response: 0.24, dampingFraction: 0.65)) {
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
    }

    private func mainToolButton(_ tool: MainTool) -> some View {
        ToolbarButton(
            content: ToolbarAssetImage(name: tool.assetName),
            accessibilityLabel: tool.rawValue,
            isSelected: selectedMainTool == tool,
            isSelectionHighlighted: selectedMainTool == tool,
            isInteractionHighlighted: mainInteractionHighlight == tool,
            isHovered: mainHovered == tool,
            selectionStyle: .accent,
            selectionNamespace: mainSelectionNamespace,
            selectionID: "main-tool-selection",
            floatingWindowTitle: tool.rawValue,
            onHoverChanged: { hovering in
                withAnimation(.spring(response: 0.24, dampingFraction: 0.75)) {
                    if hovering {
                        mainHovered = tool
                    } else if mainHovered == tool {
                        mainHovered = nil
                    }
                }
            },
            onPressedChanged: { pressed in
                withAnimation(.spring(response: 0.24, dampingFraction: 0.65)) {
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
                mainPressed = nil
                withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
                    selectedMainTool = tool
                }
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
                withAnimation(.spring(response: 0.24, dampingFraction: 0.75)) {
                    if hovering {
                        subHovered = tool
                    } else if subHovered == tool {
                        subHovered = nil
                    }
                }
            },
            onPressedChanged: { pressed in
                withAnimation(.spring(response: 0.24, dampingFraction: 0.65)) {
                    if pressed {
                        subPressed = tool
                    } else if subPressed == tool {
                        subPressed = nil
                    }
                }
            },
            action: {
                subPressed = nil
                withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
                    selectedSubtool = tool
                }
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
                withAnimation(.spring(response: 0.24, dampingFraction: 0.75)) {
                    if hovering {
                        widthHovered = width
                    } else if widthHovered == width {
                        widthHovered = nil
                    }
                }
            },
            onPressedChanged: { pressed in
                withAnimation(.spring(response: 0.24, dampingFraction: 0.65)) {
                    if pressed {
                        widthPressed = width
                    } else if widthPressed == width {
                        widthPressed = nil
                    }
                }
            },
            action: {
                widthPressed = nil
                withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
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
            ForEach(ToolbarColorOption.allCases, id: \.self) { option in
                colorButton(option, isActive: isActive)
            }
        }
        .padding(.leading, ToolbarLayout.colorSectionPadding)
        .padding(.trailing, ToolbarLayout.colorTrailingPadding)
        .padding(.vertical, 10)
        .frame(width: ToolbarLayout.colorsSectionWidth, height: ToolbarLayout.sectionHeight)
    }

    private func colorButton(_ option: ToolbarColorOption, isActive: Bool) -> some View {
        ColorButton(
            option: option,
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
    let name: String

    var body: some View {
        if UIImage(named: name) != nil {
            Image(name)
                .renderingMode(.template)
                .resizable()
                .frame(width: ToolbarLayout.iconSize, height: ToolbarLayout.iconSize)
        } else {
            Image("platzhalter")
                .renderingMode(.original)
                .resizable()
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
    /// The gripper uses a began-only canvas event. Other controls keep their
    /// existing began/release feedback behavior.
    let releaseFeedbackEnabled: Bool
    var onBegan: (() -> Void)?
    var onEnded: (() -> Void)?

    private weak var probeView: ToolbarInteractionProbeView?
    private weak var preparedView: UIView?
    private weak var preparedFeedbackView: UIView?
    private weak var preparedCanvasView: UIView?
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
    func begin(view: UIView, location: CGPoint) -> Bool {
        guard isInteractionEnabled, isEnabled, !isTouching else { return false }
        isTouching = true
        onBegan?()
        playFeedback(view: view, location: location, release: false)
        return true
    }

    func end(view: UIView? = nil, location: CGPoint? = nil) {
        guard isTouching else { return }
        isTouching = false
        if releaseFeedbackEnabled, let view, let location {
            playFeedback(view: view, location: location, release: true)
        }
        onEnded?()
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
        release: Bool
    ) {
        let feedbackView = resolvedFeedbackView(for: view)
        let canvasView = canvasFeedbackView(for: view)
        prepareGenerators(for: view)
        let point = feedbackLocation(location, in: view, to: feedbackView)
        let canvasPoint = feedbackLocation(location, in: view, to: canvasView)
        let intensity = release ? releaseImpactIntensity : impactIntensity
        // iPadOS routes Apple Pencil Pro feedback through canvas events.
        // Impact and selection generators alone are silently ignored by the
        // Pencil on iPad, so they are only the fallback for other input paths.
        let useCanvasFeedback = canvasFeedbackEnabled
            && UIDevice.current.userInterfaceIdiom == .pad
        if useCanvasFeedback, #available(iOS 17.5, *) {
            let generator = canvasGenerator as? UICanvasFeedbackGenerator
            generator?.prepare()
            if release {
                generator?.pathCompleted(at: canvasPoint)
            } else {
                generator?.alignmentOccurred(at: canvasPoint)
            }
        } else if #available(iOS 17.5, *) {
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

struct ToolbarButton<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.toolbarContentRotation) private var contentRotation: Angle
    @Environment(\.toolbarDockSide) private var toolbarDockSide: ToolbarDockSide?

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
    let onHoverChanged: (Bool) -> Void
    let onPressedChanged: (Bool) -> Void
    let action: () -> Void

    @StateObject private var interactionTarget: ToolbarInteractionTarget
    @State private var selectionPulseGeneration = 0
    @State private var selectionPulseScale: CGFloat = 1
    @State private var releaseFeedbackGeneration = 0
    @State private var releaseFeedback = false
    @State private var suppressInteractionBackground = false
    @State private var continuousHoverActive = false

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
        self.onHoverChanged = onHoverChanged
        self.onPressedChanged = onPressedChanged
        self.action = action
    }

    private func triggerInteractionAnimation() {
        // Re-clicking an already selected tool pulses its persistent circle.
        selectionPulseGeneration += 1
        let generation = selectionPulseGeneration
        withAnimation(.spring(response: 0.18, dampingFraction: 0.55)) {
            selectionPulseScale = 0.90
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
            guard generation == selectionPulseGeneration else { return }
            withAnimation(.spring(response: 0.30, dampingFraction: 0.65)) {
                selectionPulseScale = 1
            }
        }
    }

    private func showReleaseFeedback() {
        releaseFeedbackGeneration += 1
        let generation = releaseFeedbackGeneration
        releaseFeedback = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            guard generation == releaseFeedbackGeneration else { return }
            withAnimation(.easeOut(duration: 0.18)) {
                releaseFeedback = false
            }
        }
    }

    private func hideReleaseFeedback() {
        releaseFeedbackGeneration += 1
        releaseFeedback = false
    }

    private func finishInteraction() {
        guard interactionTarget.isTouching else { return }
        if let feedbackView = interactionTarget.feedbackView {
            let location = SingleInputGate.shared.currentTouch?.location(in: feedbackView)
                ?? CGPoint(x: size / 2, y: size / 2)
            interactionTarget.end(view: feedbackView, location: location)
        } else {
            interactionTarget.end()
        }
    }

    var body: some View {
        ZStack {
            Button {
                // The disabled history item remains visually pressable, but its
                // action is suppressed. No undo/redo behavior is introduced.
                guard isEnabled else { return }
                let wasSelected = isSelected
                let isToolSelection = selectionNamespace != nil
                if wasSelected {
                    // Re-clicking any selected item never brings back the
                    // transient gray layer. The persistent selection (blue,
                    // gray for widths, or the color ring) owns the pulse.
                    suppressInteractionBackground = true
                    hideReleaseFeedback()
                    triggerInteractionAnimation()
                } else if isToolSelection {
                    // A new tool selection hides the transient gray layer at
                    // the instant of release, before the selection animation
                    // can finish moving underneath it.
                    withAnimation(nil) {
                        selectionPulseGeneration += 1
                        selectionPulseScale = 1
                    }
                    hideReleaseFeedback()
                    suppressInteractionBackground = true
                } else {
                    suppressInteractionBackground = false
                    showReleaseFeedback()
                }
                let window = interactionTarget.window
                let anchorFrame = interactionTarget.frame(in: window)
                // A first tap commits a new selection. Only re-clicking the
                // already selected item opens its initially empty mini-window.
                let shouldOpenFloatingWindow = wasSelected && floatingWindowTitle != nil
                // End the transient press before changing selection. The matched
                // geometry animation then owns the visual transition by itself.
                finishInteraction()
                action()
                if shouldOpenFloatingWindow, let title = floatingWindowTitle, let window {
                    FloatingWindowManager.shared.present(
                        FloatingWindowConfiguration(
                            identifier: accessibilityLabel,
                            title: title,
                            size: floatingWindowSize,
                            direction: floatingWindowDirection,
                            dockSide: toolbarDockSide
                        ),
                        anchorFrame: anchorFrame,
                        in: window
                    )
                }
            } label: {
                content
            }
            .buttonStyle(
                ToolbarButtonStyle(
                    hovered: isHovered,
                    selectionHighlighted: isSelectionHighlighted,
                    interactionHighlighted: isInteractionHighlighted,
                    selected: isSelected,
                    touching: interactionTarget.isTouching,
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
                    interactionEnabled: interactionEnabled && (isEnabled || feedbackWhenDisabled),
                    magneticHoverEnabled: magneticHoverEnabled,
                    contentRotation: contentRotation,
                    onHoverChanged: onHoverChanged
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
        // Track hover on the complete button, not only on its label. This
        // keeps the gray hover circle available over the whole hit area and
        // avoids competing hover recognizers on the label and background.
        .toolbarContinuousHover { phase in
            let hoverEnabled = interactionEnabled && (isEnabled || feedbackWhenDisabled)
            guard hoverEnabled else {
                if continuousHoverActive {
                    continuousHoverActive = false
                    onHoverChanged(false)
                }
                return
            }
            switch phase {
            case .active(_):
                if !continuousHoverActive {
                    continuousHoverActive = true
                    onHoverChanged(true)
                }
            case .ended:
                if continuousHoverActive {
                    continuousHoverActive = false
                    onHoverChanged(false)
                }
            }
        }
        .onChange(of: interactionTarget.isTouching) { touching in
            if touching { suppressInteractionBackground = false }
        }
        .onChange(of: interactionEnabled) { enabled in
            interactionTarget.isInteractionEnabled = enabled
            if !enabled { interactionTarget.end() }
        }
        .onChange(of: isEnabled) { enabled in
            interactionTarget.isEnabled = enabled || feedbackWhenDisabled
            if !interactionTarget.isEnabled { interactionTarget.end() }
        }
        .onDisappear {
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
    let interactionEnabled: Bool
    let magneticHoverEnabled: Bool
    let contentRotation: Angle
    let onHoverChanged: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        // Do not use ButtonStyle.Configuration.isPressed here. On Pencil input
        // it can lag behind the actual touch-down by roughly half a second.
        // The persistent circle and the transient press feedback are separate.
        // Keep the generic scale feedback while a selected tool is held, but do
        // not show a second transient background on that selected item.
        let isToolSelection = selectionNamespace != nil
        // The UIKit target is authoritative for Pencil input. Configuration's
        // pressed state is a fallback for finger/trackpad delivery and makes
        // the visual response immediate even if the registry frame is stale.
        let pressed = (touching || configuration.isPressed) && !suppressInteractionBackground
        var interactionVisible: Bool
        let selectionColor: Color
        var interactionColor: Color
        let foreground: Color
        let selectionScale: CGFloat

        switch selectionStyle {
        case .accent:
            // An unselected press and hover are neutral gray. A selected button
            // uses the matched-geometry circle itself, so there are not two
            // overlapping backgrounds to hide or slide independently.
            // Keep an independent hover visible on other buttons while one
            // button is pressed. The global interactionHighlight is only a
            // fallback for neutral controls; it must not hide this hover.
            interactionVisible = !selected && (pressed || hovered)
            foreground = selectionHighlighted
                ? ToolbarColors.accentForeground(for: colorScheme)
                : ToolbarColors.icon(for: colorScheme)
            selectionScale = selected ? 1.03 : 1
            selectionColor = ToolbarColors.accent(for: colorScheme)
            interactionColor = pressed
                ? ToolbarColors.neutralPressed(for: colorScheme)
                : ToolbarColors.hovered(for: colorScheme)
        case .neutral:
            // Widths use only grayscale. Colors and other neutral controls
            // retain their own hover/press treatment and never gain a blue
            // selection layer.
            interactionVisible = isToolSelection
                ? !selected && (pressed || hovered || interactionHighlighted)
                : pressed || hovered || interactionHighlighted
            foreground = ToolbarColors.icon(for: colorScheme)
            selectionScale = 1
            selectionColor = ToolbarColors.selectedNeutral(for: colorScheme)
            interactionColor = pressed
                ? ToolbarColors.neutralPressed(for: colorScheme)
                : ToolbarColors.hovered(for: colorScheme)
        case .history:
            interactionVisible = pressed || hovered || interactionHighlighted
            foreground = ToolbarColors.icon(for: colorScheme)
            selectionScale = 1
            selectionColor = .clear
            interactionColor = pressed
                ? ToolbarColors.neutralPressed(for: colorScheme)
                : ToolbarColors.hovered(for: colorScheme)
        }

        // The transient gray layer belongs to unselected controls only. A
        // selected control keeps its persistent blue/gray/ring treatment; in
        // particular a re-click must not mix a new gray circle with it.
        interactionVisible = suppressInteractionBackground || selected
            ? false
            : pressed || releaseFeedback || hovered || interactionHighlighted
        interactionColor = (pressed || releaseFeedback)
            ? ToolbarColors.neutralPressed(for: colorScheme)
            : ToolbarColors.hovered(for: colorScheme)
        let isColorControl = selectionStyle == .neutral
            && selectionNamespace == nil
            && size == ToolbarLayout.colorButtonSize
        // Only the pressed circle is reduced. The resting circle and the
        // original control footprint stay unchanged.
        let circlePressScale: CGFloat = pressed
            ? (isColorControl ? 1.10 : 1.18)
            : 1
        let labelSelectionPulseScale = selected && selectionNamespace == nil
            ? selectionPulseScale
            : 1
        let backgroundSize = max(
            0,
            size - (2 * ToolbarLayout.buttonBackgroundInset)
        )
        let interactionAnimation: Animation? = suppressInteractionBackground
            ? nil
            : .easeOut(duration: 0.18)
        return ZStack {
            ZStack {
                selectionBackground(
                    for: selectionColor,
                    pulseScale: selectionPulseScale,
                    backgroundSize: backgroundSize
                )
                interactionBackground(
                    for: interactionColor,
                    visible: interactionVisible,
                    scale: circlePressScale,
                    backgroundSize: backgroundSize
                )
            }
            .magneticHover(
                maximumOffset: MagneticHover.backgroundMaximumOffset,
                isEnabled: interactionEnabled && enabled && magneticHoverEnabled,
                motionEnabled: magneticHoverEnabled
            )
            configuration.label
                .frame(width: size, height: size)
                .foregroundStyle(foreground)
                .opacity(enabled ? 1 : 0.38)
                .scaleEffect(
                    (pressed ? 0.88 : selectionScale)
                        * contentScale
                        * labelSelectionPulseScale
                )
                .rotationEffect(contentRotation)
                // Only color controls opt into magnetic displacement. Other
                // controls retain hover tracking with a stationary glyph.
                .magneticHover(
                    isEnabled: interactionEnabled,
                    motionEnabled: magneticHoverEnabled
                )
        }
        .frame(width: size, height: size)
        .animation(.spring(response: 0.18, dampingFraction: 0.45), value: pressed)
        .animation(.spring(response: 0.30, dampingFraction: 0.65), value: contentScale)
        .animation(.easeOut(duration: 0.15), value: hovered)
        .animation(interactionAnimation, value: interactionVisible)
        .animation(nil, value: suppressInteractionBackground)
        // The persistent selection circle uses the slower spring for every
        // tool family. A re-click pulses this circle, not the gray layer.
        .animation(.spring(response: 0.42, dampingFraction: 0.78), value: selectionHighlighted)
        .animation(.spring(response: 0.30, dampingFraction: 0.65), value: selectionPulseScale)
    }

    @ViewBuilder
    private func selectionBackground(
        for color: Color,
        pulseScale: CGFloat,
        backgroundSize: CGFloat
    ) -> some View {
        if selectionHighlighted {
            if let namespace = selectionNamespace, let id = selectionID {
                Circle()
                    .fill(color)
                    .frame(width: backgroundSize, height: backgroundSize)
                    .scaleEffect(pulseScale)
                    .matchedGeometryEffect(id: id, in: namespace)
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
    let interactionEnabled: Bool
    let magneticHoverEnabled: Bool
    let isSelected: Bool
    let isInteractionHighlighted: Bool
    let isHovered: Bool
    let onHoverChanged: (Bool) -> Void
    let onPressedChanged: (Bool) -> Void
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ToolbarButton(
            content: ColorDot(
                option: option,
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
            selectionStyle: .neutral,
            onHoverChanged: onHoverChanged,
            onPressedChanged: onPressedChanged,
            action: action
        )
    }
}

struct ColorDot: View {
    let option: ToolbarColorOption
    let isSelected: Bool
    let colorScheme: ColorScheme?

    var body: some View {
        ZStack {
            Circle()
                .fill(option.uiColor(for: colorScheme))
                .frame(width: ToolbarLayout.colorDotSize, height: ToolbarLayout.colorDotSize)
            Circle()
                .stroke(option.innerBorderColor(for: colorScheme), lineWidth: 1.2)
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
                .offset(x: ToolbarLayout.gripperDotHorizontalOffset)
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
