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
    static let textmarkerIconSize: CGFloat = 27
    static func iconSize(for assetName: String) -> CGFloat {
        assetName == "textmarker" ? textmarkerIconSize : iconSize
    }
    static let colorDotSize: CGFloat = 26
    static let gripperDotSize: CGFloat = 4.5
    static let gripperRowCount = 3
    static let gripperColumnCount = 2
    static var gripperDotCount: Int { gripperRowCount * gripperColumnCount }
    static let gridSpacing: CGFloat = 4
    static let gripperWidth: CGFloat = 40
    static let gripperGap: CGFloat = 8
    static let gripperPadding: CGFloat = 4
    // The backdrop is positioned in the gripper's own coordinate system. It
    // reaches the bar's inset left, top and bottom rim, while the right side
    // stops at the existing gap before the history buttons. The six dots and
    // their hit target remain in the 40×96 gripper frame; only the decorative
    // backdrop extends beyond that frame.
    static let gripperBackdropLeftExtension: CGFloat = outerPadding + gripperPadding - borderInset
    static let gripperBackdropTopExtension: CGFloat = outerPadding - borderInset
    static let gripperBackdropRightExtension: CGFloat = 8
    // The gripper's press/hover surface intentionally reaches the lower rim.
    // It is clipped by the toolbar shape, so the extra length is visible as a
    // full lower backdrop rather than a short floating pill. The six dots have
    // The six dots are centered independently and never move this backdrop.
    static let gripperBackdropBottomExtension: CGFloat = outerPadding + 18 - borderInset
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
    static let borderInset: CGFloat = 0.75

    static var gripperSectionWidth: CGFloat {
        gripperWidth + gripperGap + (2 * buttonSize) + gridSpacing + (2 * gripperPadding)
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

    static var toolPageWidth: CGFloat {
        dividerWidth + subtoolSectionWidth + dividerWidth
            + thicknessSectionWidth + colorsSectionWidth
    }

    static var naturalWidth: CGFloat {
        (2 * outerPadding) + gripperSectionWidth + dividerWidth
            + mainSectionWidth + toolPageWidth
    }

    static func visibleSize(for container: CGSize) -> CGSize {
        let width = min(naturalWidth, max(0, container.width - (2 * edgeMargin)))
        let height = min(naturalHeight, max(0, container.height))
        return CGSize(width: width, height: height)
    }

    static func canScroll(for container: CGSize) -> Bool {
        visibleSize(for: container).width < naturalWidth - 0.5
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
        // There is intentionally no active-drag clamp. The toolbar may be
        // pulled completely behind any screen edge; the release path in
        // ToolbarDockGeometry always chooses an edge and springs back to it.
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
    let dockSide: ToolbarDockSide?
    private let dockTravelRatio: CGFloat

    init(
        containerSize: CGSize,
        center: CGPoint,
        requestedCenter: CGPoint? = nil,
        dockSide: ToolbarDockSide? = nil
    ) {
        let visibleSize = dockSide.map {
            ToolbarDockGeometry.visibleSize(for: containerSize, dock: $0)
        } ?? ToolbarLayout.visibleSize(for: containerSize)
        // Memory always describes the settled position, never the temporary
        // unrestricted drag position. The legacy ratios remain available for
        // an un docked/initial position; a real release also stores its edge.
        let settledCenter = dockSide.map {
            ToolbarDockGeometry.settledCenter(
                center,
                for: containerSize,
                visibleSize: visibleSize,
                dock: $0
            )
        } ?? ToolbarLayout.constrainedCenter(
            center,
            for: containerSize,
            visibleSize: visibleSize
        )
        self.containerSize = containerSize
        self.dockSide = dockSide
        self.travelRatio = ToolbarLayout.travelRatio(
            for: settledCenter,
            in: containerSize,
            visibleSize: visibleSize
        )
        self.dockTravelRatio = dockSide.map {
            ToolbarDockGeometry.travelRatio(
                for: settledCenter,
                in: containerSize,
                visibleSize: visibleSize,
                dock: $0
            )
        } ?? 0.5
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
        if let dockSide {
            let visibleSize = ToolbarDockGeometry.visibleSize(
                for: newContainer,
                dock: dockSide
            )
            return ToolbarDockGeometry.center(
                forTravelRatio: dockTravelRatio,
                dock: dockSide,
                in: newContainer,
                visibleSize: visibleSize
            )
        }
        return ToolbarLayout.center(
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
            ? Color.white.opacity(0.12)
            : Color.gray.opacity(0.10)
    }

    static func pressed(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color.white.opacity(0.24)
            : Color.gray.opacity(0.22)
    }

    static func selectedNeutral(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color.white.opacity(0.18)
            : Color.gray.opacity(0.18)
    }

    static func neutralPressed(for colorScheme: ColorScheme?) -> Color {
        colorScheme == .dark
            ? Color.white.opacity(0.30)
            : Color.gray.opacity(0.28)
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

struct ToolbarView: View {
    @Environment(\.colorScheme) private var colorScheme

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
    @State private var toolbarDockSide: ToolbarDockSide?
    @State private var hasDraggedToolbar = false
    @State private var previousContainerSize = CGSize.zero
    @State private var currentContainerSize = CGSize.zero
    @State private var positionMemory: ToolbarPositionMemory?
    @State private var hasPosition = false
    @State private var dragStartCenter: CGPoint?
    @State private var dragStartGripperCenter: CGPoint?
    @State private var dragStartTranslation = CGSize.zero
    @State private var lastDragTranslation = CGSize.zero
    @State private var isDragging = false
    @State private var isGripperPressed = false
    @State private var isGripperHovered = false
    @StateObject private var gripperInteractionTarget = ToolbarInteractionTarget(
        hapticStyle: .impact,
        hapticIntensity: 0.18,
        cancelsOnMove: false
    )
    @Namespace private var selectionNamespace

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
            return colorScheme == .dark ? 0.24 : 0.22
        }
        if isGripperHovered {
            return colorScheme == .dark ? 0.12 : 0.10
        }
        return 0
    }

    var body: some View {
        GeometryReader { geometry in
            let containerSize = geometry.size
            let center = hasPosition
                ? toolbarCenter
                : ToolbarLayout.initialCenter(for: containerSize)
            // While dragging, the triangle under the current center determines
            // the preview orientation. A settled toolbar keeps its stored dock.
            // Orientation is latched from the gripper during a drag. The bar
            // center is deliberately not used to choose a triangle.
            let previewDock = toolbarDockSide
            let visibleSize = ToolbarDockGeometry.visibleSize(
                for: containerSize,
                dock: previewDock
            )
            let rotation = ToolbarDockGeometry.rotation(for: previewDock, in: containerSize)

            ZStack(alignment: .topLeading) {
                toolbarScrollContent(
                    containerSize: containerSize,
                    visibleSize: visibleSize,
                    rotation: rotation,
                    dock: previewDock
                )
                .position(x: center.x, y: center.y)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                previousContainerSize = containerSize
                currentContainerSize = containerSize
                if !hasPosition {
                    let initialCenter = ToolbarLayout.initialCenter(for: containerSize)
                    toolbarCenter = initialCenter
                    positionMemory = ToolbarPositionMemory(
                        containerSize: containerSize,
                        center: initialCenter
                    )
                    hasPosition = true
                } else if positionMemory == nil {
                    positionMemory = ToolbarPositionMemory(
                        containerSize: containerSize,
                        center: toolbarCenter
                    )
                }
            }
            .onChange(of: geometry.size) { newSize in
                // Resize updates are deliberately not animated. Only the drag
                // release uses a spring, so continuous resizing cannot wobble.
                resizeContainer(to: newSize)
            }
        }
    }

    private func resizeContainer(to newSize: CGSize) {
        let oldSize = previousContainerSize
        previousContainerSize = newSize
        currentContainerSize = newSize
        guard oldSize != newSize else { return }
        guard hasPosition else {
            let initialCenter = ToolbarLayout.initialCenter(for: newSize)
            withAnimation(nil) {
                toolbarCenter = initialCenter
            }
            positionMemory = ToolbarPositionMemory(
                containerSize: newSize,
                center: initialCenter
            )
            hasPosition = true
            return
        }
        guard newSize.width > 0, newSize.height > 0 else { return }
        if isDragging {
            // Keep the current visual position and make the next gesture delta
            // relative to it. The final release will constrain it to the new
            // content area and create a fresh position memory.
            dragStartCenter = toolbarCenter
            dragStartTranslation = lastDragTranslation
            return
        }
        withAnimation(nil) {
            let newCenter = positionMemory?.center(for: newSize)
                ?? ToolbarLayout.initialCenter(for: newSize)
            toolbarCenter = newCenter
            toolbarDockSide = positionMemory?.dockSide
            if positionMemory == nil {
                positionMemory = ToolbarPositionMemory(
                    containerSize: newSize,
                    center: newCenter
                )
            }
            // Keep the existing memory (including its edge anchors) across
            // resize cycles; replacing it here would lose a narrow-window dock.
        }
    }

    @ViewBuilder
    private func toolbarScrollContent(
        containerSize: CGSize,
        visibleSize: CGSize,
        rotation: Angle,
        dock: ToolbarDockSide?
    ) -> some View {
        // visibleSize is expressed before rotation. After a quarter-turn its
        // width is the visual height, so the original horizontal ScrollView
        // becomes the required vertical scrolling axis without rotating any
        // button artwork with it.
        let canScroll = visibleSize.width < ToolbarLayout.naturalWidth - 0.5
        let contentRotation = rotation.degrees == 0 ? Angle.zero : -rotation
        ZStack {
            toolbarBackground
                .frame(width: visibleSize.width, height: visibleSize.height)
            ScrollView(.horizontal, showsIndicators: false) {
                toolbarContent(
                    containerSize: containerSize,
                    height: visibleSize.height,
                    rotated: rotation.degrees != 0
                )
                .frame(
                    width: ToolbarLayout.naturalWidth,
                    height: visibleSize.height
                )
            }
            .frame(width: visibleSize.width, height: visibleSize.height)
            .scrollDisabled(!canScroll || isDragging || isGripperPressed)
        }
        .frame(width: visibleSize.width, height: visibleSize.height)
        .clipShape(
            RoundedRectangle(
                cornerRadius: ToolbarLayout.cornerRadius,
                style: .continuous
            )
        )
        .shadow(
            color: colorScheme == .dark
                ? Color.black.opacity(0.28)
                : Color.black.opacity(0.06),
            radius: 7,
            x: 0,
            y: 3
        )
        .overlay(toolbarBorder(for: visibleSize))
        .rotationEffect(rotation)
        .environment(\.toolbarContentRotation, contentRotation)
        .environment(\.toolbarDockSide, dock)
    }

    private func toolbarContent(
        containerSize: CGSize,
        height: CGFloat,
        rotated: Bool
    ) -> some View {
        ZStack(alignment: .topLeading) {
            HStack(spacing: 0) {
                gripperSection(containerSize: containerSize, rotated: rotated)
                toolbarDivider()
                mainToolsSection()
                toolPages()
            }
            .padding(ToolbarLayout.outerPadding)
            .frame(
                width: ToolbarLayout.naturalWidth,
                height: height
            )
        }
        .frame(
            width: ToolbarLayout.naturalWidth,
            height: height
        )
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
                // Pen keeps the existing right-side contents. The second
                // divider separates subtools from thickness and colors.
                subtoolsSection(isActive: selectedMainTool == .pencil)
                subtoolPages()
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

    private func subtoolPages() -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Subtool.allCases, id: \.self) { tool in
                subtoolPage(for: tool)
                    .frame(
                        width: ToolbarLayout.toolPageWidth - ToolbarLayout.subtoolSectionWidth,
                        height: ToolbarLayout.sectionHeight
                    )
                    .opacity(selectedMainTool == .pencil && selectedSubtool == tool ? 1 : 0)
                    .allowsHitTesting(selectedMainTool == .pencil && selectedSubtool == tool)
                    .animation(.easeInOut(duration: 0.22), value: selectedSubtool)
            }
        }
        .frame(
            width: ToolbarLayout.toolPageWidth - ToolbarLayout.subtoolSectionWidth,
            height: ToolbarLayout.sectionHeight
        )
    }

    @ViewBuilder
    private func subtoolPage(for tool: Subtool) -> some View {
        HStack(spacing: 0) {
            toolbarDivider()
            if tool == .fountainPen {
                // The thickness page belongs to the fountain pen, not to every
                // subtool. Other subtools crossfade to their own detail page.
                thicknessSection(
                    isActive: selectedMainTool == .pencil && selectedSubtool == .fountainPen
                )
            } else {
                subtoolDetailSection(for: tool)
            }
            colorsSection(
                isActive: selectedMainTool == .pencil && selectedSubtool == tool
            )
        }
        .frame(
            width: ToolbarLayout.toolPageWidth - ToolbarLayout.subtoolSectionWidth,
            height: ToolbarLayout.sectionHeight
        )
    }

    private func subtoolDetailSection(for tool: Subtool) -> some View {
        VStack(spacing: 3) {
            ToolbarAssetImage(name: tool.assetName)
                .scaleEffect(1.15)
            Text(tool.rawValue)
                .font(AppTypography.floatingWindowTitleFont(size: 11, emphasized: false))
                .foregroundStyle(ToolbarColors.icon(for: colorScheme))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(
            width: ToolbarLayout.thicknessSectionWidth,
            height: ToolbarLayout.sectionHeight
        )
        .allowsHitTesting(false)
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
        return RoundedRectangle(
            cornerRadius: max(0, ToolbarLayout.cornerRadius - inset),
            style: .continuous
        )
        .stroke(ToolbarColors.border(for: colorScheme), lineWidth: 1.25)
        .frame(
            width: max(0, size.width - (2 * inset)),
            height: max(0, size.height - (2 * inset))
        )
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

    private func gripperSection(containerSize: CGSize, rotated: Bool) -> some View {
        gripperInteractionTarget.onBegan = {
            isGripperPressed = true
        }
        gripperInteractionTarget.onEnded = {
            isGripperPressed = false
        }
        return gripperSectionContent(containerSize: containerSize, rotated: rotated)
    }

    @ViewBuilder
    private func gripperSectionContent(containerSize: CGSize, rotated: Bool) -> some View {
        let drag = DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                let didStartDrag = !isDragging
                let size = currentContainerSize == .zero ? containerSize : currentContainerSize
                if dragStartCenter == nil || dragStartGripperCenter == nil {
                    // Anchor the gripper, not the bar center. The first callback
                    // may already contain a nonzero translation.
                    dragStartCenter = toolbarCenter
                    let visible = ToolbarDockGeometry.visibleSize(
                        for: size,
                        dock: toolbarDockSide
                    )
                    dragStartGripperCenter = ToolbarDockGeometry.gripperCenter(
                        forToolbarCenter: toolbarCenter,
                        visibleSize: visible,
                        dock: toolbarDockSide,
                        in: size
                    )
                    dragStartTranslation = .zero
                    hasDraggedToolbar = false
                }
                if value.translation != .zero {
                    hasDraggedToolbar = true
                }
                lastDragTranslation = value.translation
                isDragging = true
                isGripperPressed = true
                if didStartDrag, let feedbackView = gripperInteractionTarget.feedbackView {
                    let location = feedbackLocation(
                        in: feedbackView,
                        fallback: value.location
                    )
                    gripperInteractionTarget.alignmentOccurred(
                        view: feedbackView,
                        location: location
                    )
                }
                guard let startGripper = dragStartGripperCenter else { return }
                let requestedGripper = CGPoint(
                    x: startGripper.x + value.translation.width - dragStartTranslation.width,
                    y: startGripper.y + value.translation.height - dragStartTranslation.height
                )
                let points = ToolbarDockGeometry.gripperPoints(
                    center: requestedGripper,
                    rotated: ToolbarDockGeometry.shouldRotate(for: toolbarDockSide, in: size)
                )
                let dock = hasDraggedToolbar
                    ? ToolbarDockGeometry.dockSide(forGripperPoints: points, in: size)
                    : toolbarDockSide
                let candidateVisible = ToolbarDockGeometry.visibleSize(for: size, dock: dock)
                let offset = ToolbarDockGeometry.gripperOffset(
                    for: candidateVisible,
                    dock: dock,
                    in: size
                )
                let requestedCenter = CGPoint(
                    x: requestedGripper.x - offset.width,
                    y: requestedGripper.y - offset.height
                )
                // Do not animate each frame. A release spring is cancelled as
                // soon as a new drag starts, avoiding lag and fighting motion.
                withAnimation(nil) {
                    toolbarCenter = requestedCenter
                    if hasDraggedToolbar { toolbarDockSide = dock }
                }
            }
            .onEnded { value in
                let size = currentContainerSize == .zero ? containerSize : currentContainerSize
                let requestedGripper: CGPoint
                if let startGripper = dragStartGripperCenter {
                    requestedGripper = CGPoint(
                        x: startGripper.x + value.translation.width - dragStartTranslation.width,
                        y: startGripper.y + value.translation.height - dragStartTranslation.height
                    )
                } else {
                    let visible = ToolbarDockGeometry.visibleSize(
                        for: size,
                        dock: toolbarDockSide
                    )
                    requestedGripper = ToolbarDockGeometry.gripperCenter(
                        forToolbarCenter: toolbarCenter,
                        visibleSize: visible,
                        dock: toolbarDockSide,
                        in: size
                    )
                }
                if let feedbackView = gripperInteractionTarget.feedbackView {
                    gripperInteractionTarget.pathCompleted(
                        view: feedbackView,
                        location: feedbackLocation(
                            in: feedbackView,
                            fallback: value.location
                        )
                    )
                }

                if hasDraggedToolbar {
                    let points = ToolbarDockGeometry.gripperPoints(
                        center: requestedGripper,
                        rotated: ToolbarDockGeometry.shouldRotate(for: toolbarDockSide, in: size)
                    )
                    let dock = toolbarDockSide
                        ?? ToolbarDockGeometry.dockSide(forGripperPoints: points, in: size)
                    let visibleSize = ToolbarDockGeometry.visibleSize(for: size, dock: dock)
                    let offset = ToolbarDockGeometry.gripperOffset(
                        for: visibleSize,
                        dock: dock,
                        in: size
                    )
                    let requestedCenter = CGPoint(
                        x: requestedGripper.x - offset.width,
                        y: requestedGripper.y - offset.height
                    )
                    let finalCenter = ToolbarDockGeometry.settledCenter(
                        requestedCenter,
                        for: size,
                        visibleSize: visibleSize,
                        dock: dock
                    )
                    positionMemory = ToolbarPositionMemory(
                        containerSize: size,
                        center: finalCenter,
                        requestedCenter: requestedCenter,
                        dockSide: dock
                    )
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.72)) {
                        toolbarDockSide = dock
                        toolbarCenter = finalCenter
                    }
                }
                dragStartCenter = nil
                dragStartGripperCenter = nil
                dragStartTranslation = .zero
                lastDragTranslation = .zero
                hasDraggedToolbar = false
                isDragging = false
                isGripperPressed = false
            }

        let contentRotation = rotated ? Angle.degrees(-90) : Angle.zero
        let gripperControls = ZStack(alignment: .topLeading) {
            gripperBackdrop
                .rotationEffect(rotated ? Angle.degrees(90) : .zero)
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

        let historyControls = HStack(spacing: ToolbarLayout.gridSpacing) {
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
                isEnabled: true
            )
        }

        if rotated {
            // The parent bar is rotated +90°. Counter-rotating the two control
            // groups keeps their frames and the history pair horizontal on
            // screen; GripperView rotates only its dots, not its hit frame.
            VStack(spacing: 4) {
                gripperControls.rotationEffect(contentRotation)
                historyControls
                    .environment(\.toolbarContentRotation, .zero)
                    .rotationEffect(contentRotation)
            }
            .padding(.horizontal, ToolbarLayout.gripperPadding)
            .frame(
                width: ToolbarLayout.gripperSectionWidth,
                height: ToolbarLayout.gripperSectionWidth
            )
        } else {
            HStack(spacing: ToolbarLayout.gripperGap) {
                gripperControls
                historyControls
            }
            .padding(.horizontal, ToolbarLayout.gripperPadding)
            .frame(
                width: ToolbarLayout.gripperSectionWidth,
                height: ToolbarLayout.sectionHeight
            )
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
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.buttonSize), spacing: ToolbarLayout.gridSpacing),
                count: 4
            ),
            spacing: ToolbarLayout.gridSpacing
        ) {
            ForEach(MainTool.allCases, id: \.self) { tool in
                mainToolButton(tool)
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
            selectionNamespace: selectionNamespace,
            selectionID: "main-selection",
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
                mainHovered = nil
                withAnimation(.spring(response: 0.30, dampingFraction: 0.72)) {
                    selectedMainTool = tool
                }
            }
        )
    }

    private func subtoolsSection(isActive: Bool) -> some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.buttonSize), spacing: ToolbarLayout.gridSpacing),
                count: 4
            ),
            spacing: ToolbarLayout.gridSpacing
        ) {
            ForEach(Subtool.allCases, id: \.self) { tool in
                subtoolButton(tool, isActive: isActive)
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
            selectionNamespace: selectionNamespace,
            selectionID: "sub-selection",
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
                subHovered = nil
                withAnimation(.spring(response: 0.30, dampingFraction: 0.72)) {
                    selectedSubtool = tool
                }
            }
        )
    }

    private func thicknessSection(isActive: Bool) -> some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.buttonSize), spacing: ToolbarLayout.gridSpacing),
                count: 2
            ),
            spacing: ToolbarLayout.gridSpacing
        ) {
            ForEach(LineWidth.allCases, id: \.self) { width in
                thicknessButton(width, isActive: isActive)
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
                // Width previews and their selection circle are grayscale only.
                color: ToolbarColors.icon(for: colorScheme)
            ),
            accessibilityLabel: width.rawValue,
            isSelected: selectedLineWidth == width,
            isSelectionHighlighted: selectedLineWidth == width,
            isInteractionHighlighted: widthInteractionHighlight == width,
            isHovered: widthHovered == width,
            interactionEnabled: isActive,
            selectionStyle: .accent,
            selectionNamespace: selectionNamespace,
            selectionID: "width-selection",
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
                widthHovered = nil
                withAnimation(.spring(response: 0.30, dampingFraction: 0.72)) {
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
                withAnimation(.spring(response: 0.25, dampingFraction: 0.65)) {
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
                .resizable()
                .renderingMode(.template)
                .frame(
                    width: ToolbarLayout.iconSize(for: name),
                    height: ToolbarLayout.iconSize(for: name)
                )
        } else {
            Image("platzhalter")
                .resizable()
                .renderingMode(.original)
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

enum ToolbarSelectionStyle: Equatable {
    case accent
    case neutral
    case history

    var hapticStyle: ToolbarHapticStyle {
        switch self {
        case .history: return .impact
        case .accent, .neutral: return .selection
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
    var hapticIntensity: CGFloat
    var isInteractionEnabled: Bool
    var isEnabled: Bool
    let cancelsOnMove: Bool
    var onBegan: (() -> Void)?
    var onEnded: (() -> Void)?

    private weak var probeView: ToolbarInteractionProbeView?
    private weak var preparedView: UIView?
    private weak var preparedFeedbackView: UIView?
    private weak var lastFeedbackView: UIView?
    private var lastFeedbackLocation = CGPoint.zero
    private var impactGenerator: UIImpactFeedbackGenerator?
    private var selectionGenerator: UISelectionFeedbackGenerator?
    // Any? keeps the stored property available on iOS 16. The concrete type is
    // only referenced inside iOS 17.5 availability branches below.
    private var canvasGenerator: Any?
    private(set) var frame = CGRect.zero

    init(
        hapticStyle: ToolbarHapticStyle = .selection,
        hapticIntensity: CGFloat = 0.45,
        isInteractionEnabled: Bool = true,
        isEnabled: Bool = true,
        cancelsOnMove: Bool = true,
        onBegan: (() -> Void)? = nil,
        onEnded: (() -> Void)? = nil
    ) {
        self.hapticStyle = hapticStyle
        self.hapticIntensity = hapticIntensity
        self.isInteractionEnabled = isInteractionEnabled
        self.isEnabled = isEnabled
        self.cancelsOnMove = cancelsOnMove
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
        impactGenerator = nil
        selectionGenerator = nil
        if #available(iOS 17.5, *) {
            canvasGenerator = nil
        }
        frame = .zero
        end(playReleaseFeedback: false)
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
        lastFeedbackView = view
        lastFeedbackLocation = location
        onBegan?()
        playFeedback(view: view, location: location)
        return true
    }

    func end(playReleaseFeedback: Bool = true) {
        guard isTouching else { return }
        isTouching = false
        // Every control now acknowledges both ends of the touch. The gripper
        // supplies a much smaller intensity; the release uses the same view
        // and coordinate context as the original down event.
        if playReleaseFeedback, isInteractionEnabled, isEnabled,
           let view = lastFeedbackView, view.window != nil {
            playFeedback(
                view: view,
                location: lastFeedbackLocation,
                intensity: max(0.08, hapticIntensity * 0.55)
            )
        }
        lastFeedbackView = nil
        onEnded?()
    }

    // The probe is only a geometry/hit-testing aid and is deliberately
    // interaction-transparent. Feedback generators must instead be associated
    // with the real, visible app view in the window. Otherwise UIKit has no
    // usable interaction context for Apple Pencil Pro, even though the probe
    // itself is attached to the view hierarchy.
    private func resolvedFeedbackView(for view: UIView) -> UIView {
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

    // Prepare once for the actual visible view. If the probe is attached
    // before its window exists, attach/didMoveToWindow causes a new generator
    // to be created with the window's root view and the correct coordinates.
    private func prepareGenerators(for view: UIView) {
        let feedbackView = resolvedFeedbackView(for: view)
        if preparedView !== view || preparedFeedbackView !== feedbackView {
            preparedView = view
            preparedFeedbackView = feedbackView
            if #available(iOS 17.5, *) {
                impactGenerator = UIImpactFeedbackGenerator(style: .light, view: feedbackView)
                selectionGenerator = UISelectionFeedbackGenerator(view: feedbackView)
                canvasGenerator = UICanvasFeedbackGenerator(view: feedbackView)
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
        intensity requestedIntensity: CGFloat? = nil
    ) {
        let feedbackView = resolvedFeedbackView(for: view)
        prepareGenerators(for: view)
        let point = feedbackLocation(location, in: view, to: feedbackView)
        let intensity = min(max(requestedIntensity ?? hapticIntensity, 0), 1)
        if #available(iOS 17.5, *) {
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
        guard isInteractionEnabled, isEnabled else { return }
        let feedbackView = resolvedFeedbackView(for: view)
        prepareGenerators(for: view)
        if #available(iOS 17.5, *) {
            let point = feedbackLocation(location, in: view, to: feedbackView)
            (canvasGenerator as? UICanvasFeedbackGenerator)?.alignmentOccurred(at: point)
        }
    }

    func pathCompleted(view: UIView, location: CGPoint) {
        guard isInteractionEnabled, isEnabled else { return }
        let feedbackView = resolvedFeedbackView(for: view)
        prepareGenerators(for: view)
        if #available(iOS 17.5, *) {
            let point = feedbackLocation(location, in: view, to: feedbackView)
            (canvasGenerator as? UICanvasFeedbackGenerator)?.pathCompleted(at: point)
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

    func target(at point: CGPoint, in window: UIWindow) -> ToolbarInteractionTarget? {
        let candidates = targets.values.compactMap { target -> ToolbarInteractionTarget? in
            target.refreshFrame(in: window)
            guard target.isInteractionEnabled,
                  target.isEnabled,
                  target.isAttached(to: window),
                  !target.frame.isEmpty,
                  target.frame.contains(point) else { return nil }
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

    let content: Content
    let accessibilityLabel: String
    let isSelected: Bool
    let isSelectionHighlighted: Bool
    let isInteractionHighlighted: Bool
    let isHovered: Bool
    let isEnabled: Bool
    let interactionEnabled: Bool
    let size: CGFloat
    let contentScale: CGFloat
    let selectionStyle: ToolbarSelectionStyle
    let magneticHoverEnabled: Bool
    let selectionNamespace: Namespace.ID?
    let selectionID: String?
    let floatingWindowTitle: String?
    let floatingWindowSize: CGSize
    let floatingWindowDirection: FloatingWindowDirection
    let onHoverChanged: (Bool) -> Void
    let onPressedChanged: (Bool) -> Void
    let action: () -> Void

    @StateObject private var interactionTarget: ToolbarInteractionTarget
    @Environment(\.toolbarContentRotation) private var contentRotation: Angle
    @Environment(\.toolbarDockSide) private var toolbarDockSide: ToolbarDockSide?

    private var resolvedFloatingWindowDirection: FloatingWindowDirection {
        guard case .generous = floatingWindowDirection else {
            return floatingWindowDirection
        }
        // Open into the free side of a docked bar: left dock -> right bubble,
        // right dock -> left bubble, and likewise for horizontal docks.
        switch toolbarDockSide {
        case .leading: return .trailing
        case .trailing: return .leading
        case .top: return .bottom
        case .bottom: return .top
        case nil: return .generous
        }
    }

    init(
        content: Content,
        accessibilityLabel: String,
        isSelected: Bool,
        isSelectionHighlighted: Bool,
        isInteractionHighlighted: Bool,
        isHovered: Bool,
        isEnabled: Bool = true,
        interactionEnabled: Bool = true,
        size: CGFloat = ToolbarLayout.buttonSize,
        contentScale: CGFloat = 1,
        selectionStyle: ToolbarSelectionStyle = .accent,
        magneticHoverEnabled: Bool = false,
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
            hapticIntensity: selectionStyle == .history ? 0.72 : 0.45,
            isInteractionEnabled: interactionEnabled,
            isEnabled: isEnabled,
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
        self.size = size
        self.contentScale = contentScale
        self.selectionStyle = selectionStyle
        self.magneticHoverEnabled = magneticHoverEnabled
        self.selectionNamespace = selectionNamespace
        self.selectionID = selectionID
        self.floatingWindowTitle = floatingWindowTitle
        self.floatingWindowSize = floatingWindowSize
        self.floatingWindowDirection = floatingWindowDirection
        self.onHoverChanged = onHoverChanged
        self.onPressedChanged = onPressedChanged
        self.action = action
    }

    var body: some View {
        ZStack {
            Button {
                // The disabled history item remains visually pressable, but its
                // action is suppressed. No undo/redo behavior is introduced.
                guard isEnabled else { return }
                let window = interactionTarget.window
                let anchorFrame = interactionTarget.frame(in: window)
                // A first tap commits a new selection. Only re-clicking the
                // already selected item opens its initially empty mini-window.
                let shouldOpenFloatingWindow = isSelected && floatingWindowTitle != nil
                action()
                if shouldOpenFloatingWindow, let title = floatingWindowTitle, let window {
                    FloatingWindowManager.shared.present(
                        FloatingWindowConfiguration(
                            identifier: accessibilityLabel,
                            title: title,
                            size: floatingWindowSize,
                            direction: resolvedFloatingWindowDirection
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
                    enabled: isEnabled,
                    colorScheme: colorScheme,
                    size: size,
                    contentScale: contentScale,
                    selectionStyle: selectionStyle,
                    magneticHoverEnabled: magneticHoverEnabled,
                    contentRotation: contentRotation,
                    selectionNamespace: selectionNamespace,
                    selectionID: selectionID,
                    interactionEnabled: interactionEnabled,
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
        .onChange(of: interactionEnabled) { enabled in
            interactionTarget.isInteractionEnabled = enabled
            if !enabled { interactionTarget.end(playReleaseFeedback: false) }
        }
        .onChange(of: isEnabled) { enabled in
            interactionTarget.isEnabled = enabled
            if !enabled { interactionTarget.end(playReleaseFeedback: false) }
        }
        .onDisappear {
            interactionTarget.end(playReleaseFeedback: false)
        }
    }
}

struct ToolbarButtonStyle: ButtonStyle {
    let hovered: Bool
    let selectionHighlighted: Bool
    let interactionHighlighted: Bool
    let selected: Bool
    let touching: Bool
    let enabled: Bool
    let colorScheme: ColorScheme?
    let size: CGFloat
    let contentScale: CGFloat
    let selectionStyle: ToolbarSelectionStyle
    let magneticHoverEnabled: Bool
    let contentRotation: Angle
    let selectionNamespace: Namespace.ID?
    let selectionID: String?
    let interactionEnabled: Bool
    let onHoverChanged: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        // Do not use ButtonStyle.Configuration.isPressed here. On Pencil input
        // it can lag behind the actual touch-down by roughly half a second.
        // The persistent circle and the transient press feedback are separate.
        // Keep the generic scale feedback while a selected tool is held, but do
        // not show a second transient background on that selected item.
        let isToolSelection = selectionNamespace != nil
        let pressed = touching
        let interactionVisible: Bool
        let selectionColor: Color
        let interactionColor: Color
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
            // A tool click must not paint a second transient blue circle on
            // the item being clicked. Hover remains independent; the persistent
            // matched-geometry selection circle supplies the selection effect.
            interactionVisible = !selected && hovered && !pressed
            foreground = selected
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
                ? !selected && hovered && !pressed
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

        // Keep the press animation, but make the background growth almost
        // imperceptible. Color dots opt out of this generic background scale
        // and retain their own bounce from the previous version.
        let isColorButton = selectionStyle == .neutral && selectionNamespace == nil
        let circlePressScale: CGFloat = pressed && !isColorButton ? 1.02 : 1
        return ZStack {
            ZStack {
                selectionBackground(for: selectionColor, scale: circlePressScale)
                interactionBackground(
                    for: interactionColor,
                    visible: interactionVisible,
                    scale: circlePressScale
                )
            }
            configuration.label
                .frame(width: size, height: size)
                .foregroundStyle(foreground)
                .opacity(enabled ? 1 : 0.38)
                .scaleEffect((pressed ? 0.94 : selectionScale) * contentScale)
                // Counter-rotate only the artwork. The toolbar, its dividers,
                // and the hit-testing layout remain in the docked coordinate
                // system, while every icon stays upright for the user.
                .rotationEffect(contentRotation)
                // Hover tracking remains active for every button. Only color
                // dots opt into actual magnetic displacement.
                .magneticHover(
                    isEnabled: interactionEnabled && enabled,
                    motionEnabled: magneticHoverEnabled,
                    onHoverChanged: onHoverChanged
                )
        }
        .frame(width: size, height: size)
        // The circle has a deliberate, stronger spring than the label. The
        // transient layer is neutral for tool/width controls; only the
        // matched-geometry selection circle supplies the persistent blue.
        .animation(.spring(response: 0.22, dampingFraction: 0.55), value: pressed)
        .animation(.spring(response: 0.30, dampingFraction: 0.65), value: contentScale)
        .animation(.easeOut(duration: 0.15), value: hovered)
        .animation(nil, value: interactionVisible)
        .animation(.spring(response: 0.30, dampingFraction: 0.72), value: selectionHighlighted)
    }

    @ViewBuilder
    private func selectionBackground(for color: Color, scale: CGFloat) -> some View {
        if selectionHighlighted {
            if let namespace = selectionNamespace, let id = selectionID {
                Circle()
                    .fill(color)
                    .frame(width: size, height: size)
                    .scaleEffect(scale)
                    .matchedGeometryEffect(id: id, in: namespace)
            } else {
                Circle()
                    .fill(color)
                    .frame(width: size, height: size)
                    .scaleEffect(scale)
            }
        }
    }

    private func interactionBackground(
        for color: Color,
        visible: Bool,
        scale: CGFloat
    ) -> some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .scaleEffect(scale)
            .opacity(visible ? 1 : 0)
    }
}

struct ColorButton: View {
    let option: ToolbarColorOption
    let interactionEnabled: Bool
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
            size: ToolbarLayout.colorButtonSize,
            contentScale: bounceScale,
            selectionStyle: .neutral,
            magneticHoverEnabled: true,
            onHoverChanged: onHoverChanged,
            onPressedChanged: onPressedChanged,
            action: {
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
    @Environment(\.toolbarContentRotation) private var contentRotation: Angle

    var body: some View {
        let dotColor = ToolbarColors.icon(for: colorScheme)
        let dotOpacity = isPressed ? 0.85 : (isHovered ? 0.70 : 0.55)

        return ZStack {
            VStack(spacing: 4) {
                ForEach(0..<ToolbarLayout.gripperRowCount, id: \.self) { _ in
                    HStack(spacing: 4) {
                        ForEach(0..<ToolbarLayout.gripperColumnCount, id: \.self) { _ in
                            Circle()
                                .fill(dotColor.opacity(dotOpacity))
                                .frame(
                                    width: ToolbarLayout.gripperDotSize,
                                    height: ToolbarLayout.gripperDotSize
                                )
                        }
                    }
                    .frame(
                        width: (2 * ToolbarLayout.gripperDotSize) + 4,
                        alignment: .center
                    )
                }
            }
            // Rotate only the glyph. Its frame, probe, and the independent
            // backdrop keep exactly the same geometry as before.
            .rotationEffect(contentRotation)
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
