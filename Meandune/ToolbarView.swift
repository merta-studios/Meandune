import SwiftUI
import UIKit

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
            // A light inner border keeps every dark-palette dot distinguishable.
            return Color.white.opacity(0.32)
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

enum ToolbarLayout {
    static let naturalHeight: CGFloat = 104
    static let sectionHeight: CGFloat = 96
    static let outerPadding: CGFloat = 4
    static let buttonSize: CGFloat = 40
    static let colorButtonSize: CGFloat = 36
    static let iconSize: CGFloat = 28
    static let colorDotSize: CGFloat = 26
    static let gripperDotSize: CGFloat = 4.5
    static let gridSpacing: CGFloat = 4
    static let gripperWidth: CGFloat = 40
    static let gripperGap: CGFloat = 8
    static let gripperPadding: CGFloat = 4
    static let mainSectionPadding: CGFloat = 10
    static let thicknessLeadingPadding: CGFloat = 10
    static let thicknessTrailingPadding: CGFloat = 8
    static let colorSectionPadding: CGFloat = 2
    static let dividerWidth: CGFloat = 1
    static let dividerHeight: CGFloat = 68
    static let cornerRadius: CGFloat = 28
    static let edgeMargin: CGFloat = 12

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
        (5 * colorButtonSize) + (4 * gridSpacing) + (2 * colorSectionPadding)
    }

    static var naturalWidth: CGFloat {
        (2 * outerPadding) + gripperSectionWidth + (3 * dividerWidth)
            + mainSectionWidth + subtoolSectionWidth + thicknessSectionWidth
            + colorsSectionWidth
    }

    // The content never scales. A narrow container only reduces the visible
    // viewport; ScrollView exposes the remaining natural-width content.
    static func visibleSize(for container: CGSize) -> CGSize {
        let width = min(naturalWidth, max(0, container.width - (2 * edgeMargin)))
        let height = min(naturalHeight, max(0, container.height))
        return CGSize(width: width, height: height)
    }

    static func initialCenter(for container: CGSize) -> CGPoint {
        let size = visibleSize(for: container)
        let verticalMargin = min(edgeMargin, max(0, (container.height - size.height) / 2))
        return CGPoint(x: container.width / 2, y: verticalMargin + size.height / 2)
    }

    // Keeps the complete bar inside the app window during an elastic drag.
    static func containerConstrainedCenter(
        _ center: CGPoint,
        for container: CGSize,
        visibleSize: CGSize
    ) -> CGPoint {
        let minX = visibleSize.width / 2
        let maxX = max(minX, container.width - visibleSize.width / 2)
        let minY = visibleSize.height / 2
        let maxY = max(minY, container.height - visibleSize.height / 2)
        return CGPoint(
            x: clamp(center.x, lower: minX, upper: maxX),
            y: clamp(center.y, lower: minY, upper: maxY)
        )
    }

    // The settled position always retains the requested margin on every side.
    static func constrainedCenter(
        _ center: CGPoint,
        for container: CGSize,
        visibleSize: CGSize
    ) -> CGPoint {
        let horizontalMargin = min(
            edgeMargin,
            max(0, (container.width - visibleSize.width) / 2)
        )
        let verticalMargin = min(
            edgeMargin,
            max(0, (container.height - visibleSize.height) / 2)
        )
        let minX = horizontalMargin + visibleSize.width / 2
        let maxX = max(minX, container.width - horizontalMargin - visibleSize.width / 2)
        let minY = verticalMargin + visibleSize.height / 2
        let maxY = max(minY, container.height - verticalMargin - visibleSize.height / 2)
        return CGPoint(
            x: clamp(center.x, lower: minX, upper: maxX),
            y: clamp(center.y, lower: minY, upper: maxY)
        )
    }

    static func preservedCenter(
        _ center: CGPoint,
        oldContainer: CGSize,
        newContainer: CGSize
    ) -> CGPoint {
        guard oldContainer.width > 0, oldContainer.height > 0 else {
            return initialCenter(for: newContainer)
        }

        let oldVisibleSize = visibleSize(for: oldContainer)
        let oldCenter = constrainedCenter(
            center,
            for: oldContainer,
            visibleSize: oldVisibleSize
        )
        let relativeX = oldCenter.x / oldContainer.width
        let relativeY = oldCenter.y / oldContainer.height
        let newVisibleSize = visibleSize(for: newContainer)
        let proposedCenter = CGPoint(
            x: relativeX * newContainer.width,
            y: relativeY * newContainer.height
        )
        return constrainedCenter(
            proposedCenter,
            for: newContainer,
            visibleSize: newVisibleSize
        )
    }

    static func dragCenter(_ requested: CGPoint, for container: CGSize) -> CGPoint {
        let visibleSize = visibleSize(for: container)
        let validCenter = constrainedCenter(
            requested,
            for: container,
            visibleSize: visibleSize
        )
        // Resist at the margin, but never let the bar leave the app window.
        // Releasing the grip springs back to the safer constrained position.
        let resistance: CGFloat = 0.16
        let resistedCenter = CGPoint(
            x: validCenter.x + (requested.x - validCenter.x) * resistance,
            y: validCenter.y + (requested.y - validCenter.y) * resistance
        )
        return containerConstrainedCenter(
            resistedCenter,
            for: container,
            visibleSize: visibleSize
        )
    }

    private static func clamp(_ value: CGFloat, lower: CGFloat, upper: CGFloat) -> CGFloat {
        min(max(value, lower), upper)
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
            ? Color.white.opacity(0.16)
            : Color.gray.opacity(0.24)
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
    @State private var previousContainerSize = CGSize.zero
    @State private var hasPosition = false
    @State private var dragStartCenter: CGPoint?
    @State private var isDragging = false
    @State private var isGripperHovered = false
    @Namespace private var selectionNamespace

    private var mainHighlight: MainTool? {
        mainPressed ?? mainHovered ?? selectedMainTool
    }

    private var subHighlight: Subtool? {
        subPressed ?? subHovered ?? selectedSubtool
    }

    private var widthHighlight: LineWidth? {
        widthPressed ?? widthHovered ?? selectedLineWidth
    }

    private var colorHighlight: ToolbarColorOption? {
        colorPressed ?? colorHovered ?? selectedColor
    }

    private var historyHighlight: Int? {
        historyPressed ?? historyHovered
    }

    var body: some View {
        GeometryReader { geometry in
            let containerSize = geometry.size
            let visibleSize = ToolbarLayout.visibleSize(for: containerSize)
            let proposedCenter = hasPosition
                ? toolbarCenter
                : ToolbarLayout.initialCenter(for: containerSize)
            let center = ToolbarLayout.containerConstrainedCenter(
                proposedCenter,
                for: containerSize,
                visibleSize: visibleSize
            )

            ZStack(alignment: .topLeading) {
                toolbarScrollContent(
                    containerSize: containerSize,
                    visibleSize: visibleSize
                )
                .position(x: center.x, y: center.y)
                // Drag updates are intentionally not animated. The spring is
                // used only when the grip is released at a margin.
                .animation(
                    isDragging
                        ? nil
                        : .spring(response: 0.30, dampingFraction: 0.72),
                    value: center
                )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                previousContainerSize = containerSize
                if !hasPosition {
                    toolbarCenter = ToolbarLayout.initialCenter(for: containerSize)
                    hasPosition = true
                }
            }
            .onChange(of: geometry.size) { newSize in
                resizeContainer(to: newSize)
            }
        }
    }

    private func resizeContainer(to newSize: CGSize) {
        let oldSize = previousContainerSize
        previousContainerSize = newSize
        guard oldSize != newSize else { return }
        guard hasPosition, oldSize.width > 0, oldSize.height > 0 else {
            toolbarCenter = ToolbarLayout.initialCenter(for: newSize)
            hasPosition = true
            return
        }
        toolbarCenter = ToolbarLayout.preservedCenter(
            toolbarCenter,
            oldContainer: oldSize,
            newContainer: newSize
        )
    }

    @ViewBuilder
    private func toolbarScrollContent(
        containerSize: CGSize,
        visibleSize: CGSize
    ) -> some View {
        ZStack {
            toolbarBackground
                .frame(width: visibleSize.width, height: visibleSize.height)
            ScrollView(.horizontal, showsIndicators: false) {
                toolbarContent(containerSize: containerSize)
                    .frame(
                        width: ToolbarLayout.naturalWidth,
                        height: ToolbarLayout.naturalHeight
                    )
            }
            .frame(width: visibleSize.width, height: visibleSize.height)
            // A grip drag must not also scroll the narrow viewport.
            .scrollDisabled(isDragging)
        }
        .frame(width: visibleSize.width, height: visibleSize.height)
        // This clip is essential: the rectangular gripper background can reach
        // its own edges without spilling over the rounded bar corners.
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
    }

    private func toolbarContent(containerSize: CGSize) -> some View {
        HStack(spacing: 0) {
            gripperSection(containerSize: containerSize)
            toolbarDivider()
            mainToolsSection()
            toolbarDivider()
            subtoolsSection()
            toolbarDivider()
            thicknessSection()
            // The width/color divider is intentionally omitted; the other
            // section dividers remain in place.
            colorsSection()
        }
        .padding(ToolbarLayout.outerPadding)
        .frame(
            width: ToolbarLayout.naturalWidth,
            height: ToolbarLayout.naturalHeight
        )
    }

    private var toolbarBackground: some View {
        RoundedRectangle(
            cornerRadius: ToolbarLayout.cornerRadius,
            style: .continuous
        )
        .fill(ToolbarColors.background(for: colorScheme))
        .overlay(
            RoundedRectangle(
                cornerRadius: ToolbarLayout.cornerRadius,
                style: .continuous
            )
            .stroke(ToolbarColors.border(for: colorScheme), lineWidth: 1)
        )
    }

    private func toolbarDivider() -> some View {
        Rectangle()
            .fill(ToolbarColors.divider(for: colorScheme))
            .frame(width: ToolbarLayout.dividerWidth, height: ToolbarLayout.dividerHeight)
    }

    private func gripperSection(containerSize: CGSize) -> some View {
        let drag = DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                if dragStartCenter == nil {
                    dragStartCenter = ToolbarLayout.containerConstrainedCenter(
                        toolbarCenter,
                        for: containerSize,
                        visibleSize: ToolbarLayout.visibleSize(for: containerSize)
                    )
                }
                isDragging = true
                guard let start = dragStartCenter else { return }
                let requested = CGPoint(
                    x: start.x + value.translation.width,
                    y: start.y + value.translation.height
                )
                toolbarCenter = ToolbarLayout.dragCenter(
                    requested,
                    for: containerSize
                )
            }
            .onEnded { _ in
                let finalCenter = ToolbarLayout.constrainedCenter(
                    toolbarCenter,
                    for: containerSize,
                    visibleSize: ToolbarLayout.visibleSize(for: containerSize)
                )
                withAnimation(.spring(response: 0.30, dampingFraction: 0.72)) {
                    toolbarCenter = finalCenter
                }
                dragStartCenter = nil
                isDragging = false
            }

        return HStack(spacing: ToolbarLayout.gripperGap) {
            GripperView(
                isPressed: isDragging,
                isHovered: isGripperHovered,
                onHoverChanged: { isGripperHovered = $0 }
            )
            .highPriorityGesture(drag)

            HStack(spacing: ToolbarLayout.gridSpacing) {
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
        }
        .padding(.horizontal, ToolbarLayout.gripperPadding)
        .frame(
            width: ToolbarLayout.gripperSectionWidth,
            height: ToolbarLayout.sectionHeight
        )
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
            isHighlighted: historyHighlight == index,
            isHovered: historyHovered == index,
            isEnabled: isEnabled,
            selectionStyle: .history,
            selectionNamespace: selectionNamespace,
            selectionID: "history-highlight",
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
            isHighlighted: mainHighlight == tool,
            isHovered: mainHovered == tool,
            selectionStyle: .accent,
            selectionNamespace: selectionNamespace,
            selectionID: "main-highlight",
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
                withAnimation(.spring(response: 0.30, dampingFraction: 0.72)) {
                    selectedMainTool = tool
                }
            }
        )
    }

    private func subtoolsSection() -> some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.buttonSize), spacing: ToolbarLayout.gridSpacing),
                count: 4
            ),
            spacing: ToolbarLayout.gridSpacing
        ) {
            ForEach(Subtool.allCases, id: \.self) { tool in
                subtoolButton(tool)
            }
        }
        .padding(.horizontal, ToolbarLayout.mainSectionPadding)
        .padding(.vertical, 6)
        .frame(width: ToolbarLayout.subtoolSectionWidth, height: ToolbarLayout.sectionHeight)
    }

    private func subtoolButton(_ tool: Subtool) -> some View {
        ToolbarButton(
            content: ToolbarAssetImage(name: tool.assetName),
            accessibilityLabel: tool.rawValue,
            isSelected: selectedSubtool == tool,
            isHighlighted: subHighlight == tool,
            isHovered: subHovered == tool,
            selectionStyle: .accent,
            selectionNamespace: selectionNamespace,
            selectionID: "sub-highlight",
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
                withAnimation(.spring(response: 0.30, dampingFraction: 0.72)) {
                    selectedSubtool = tool
                }
            }
        )
    }

    private func thicknessSection() -> some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.buttonSize), spacing: ToolbarLayout.gridSpacing),
                count: 2
            ),
            spacing: ToolbarLayout.gridSpacing
        ) {
            ForEach(LineWidth.allCases, id: \.self) { width in
                thicknessButton(width)
            }
        }
        .padding(.leading, ToolbarLayout.thicknessLeadingPadding)
        .padding(.trailing, ToolbarLayout.thicknessTrailingPadding)
        .padding(.vertical, 6)
        .frame(width: ToolbarLayout.thicknessSectionWidth, height: ToolbarLayout.sectionHeight)
    }

    private func thicknessButton(_ width: LineWidth) -> some View {
        ToolbarButton(
            content: LineWidthGlyph(
                lineWidth: width.previewLineWidth,
                color: ToolbarColors.icon(for: colorScheme)
            ),
            accessibilityLabel: width.rawValue,
            isSelected: selectedLineWidth == width,
            isHighlighted: widthHighlight == width,
            isHovered: widthHovered == width,
            selectionStyle: .neutral,
            selectionNamespace: selectionNamespace,
            selectionID: "width-highlight",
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
                withAnimation(.easeInOut(duration: 0.18)) {
                    selectedLineWidth = width
                }
            }
        )
    }

    private func colorsSection() -> some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.colorButtonSize), spacing: ToolbarLayout.gridSpacing),
                count: 5
            ),
            spacing: ToolbarLayout.gridSpacing
        ) {
            ForEach(ToolbarColorOption.allCases, id: \.self) { option in
                colorButton(option)
            }
        }
        .padding(.horizontal, ToolbarLayout.colorSectionPadding)
        .padding(.vertical, 10)
        .frame(width: ToolbarLayout.colorsSectionWidth, height: ToolbarLayout.sectionHeight)
    }

    private func colorButton(_ option: ToolbarColorOption) -> some View {
        ColorButton(
            option: option,
            isSelected: selectedColor == option,
            isHighlighted: colorHighlight == option,
            isHovered: colorHovered == option,
            selectionNamespace: selectionNamespace,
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
                .frame(width: ToolbarLayout.iconSize, height: ToolbarLayout.iconSize)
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

enum ToolbarSelectionStyle {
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

// Apple reserves system magnetism for highlight/lift pointer effects. This
// custom effect keeps the hit target fixed and attracts only the visible label,
// with distance falloff and a bounded velocity contribution. It therefore cannot
// make the button run away from the pointer like a moving hit target would.
enum ToolbarMagnet {
    static let maximumOffset: CGFloat = 3.5
    static let activationPadding: CGFloat = 12

    static func offset(
        for location: CGPoint,
        velocity: CGSize,
        in size: CGSize
    ) -> CGSize {
        let dx = location.x - size.width / 2
        let dy = location.y - size.height / 2
        let distance = sqrt((dx * dx) + (dy * dy))
        let radius = (max(size.width, size.height) / 2) + activationPadding
        guard distance > 0.01, distance < radius else { return .zero }

        let directionX = dx / distance
        let directionY = dy / distance
        let proximity = max(0, 1 - (distance / radius))
        let velocityAlong = (velocity.width * directionX) + (velocity.height * directionY)
        let flickBoost = velocityAlong > 0
            ? min(1.5, velocityAlong * 0.002)
            : 0
        let strength = min(
            maximumOffset,
            (distance * 0.22 * proximity) + flickBoost
        )
        return CGSize(width: directionX * strength, height: directionY * strength)
    }
}

struct ToolbarHoverTracker {
    private(set) var location: CGPoint?
    private(set) var velocity = CGSize.zero
    private var previousLocation: CGPoint?
    private var previousDate: Date?

    mutating func update(to newLocation: CGPoint, at date: Date = Date()) {
        if let previousLocation = previousLocation, let previousDate = previousDate {
            let interval = date.timeIntervalSince(previousDate)
            if interval > 0.001 {
                velocity = CGSize(
                    width: (newLocation.x - previousLocation.x) / interval,
                    height: (newLocation.y - previousLocation.y) / interval
                )
            } else {
                velocity = .zero
            }
        } else {
            velocity = .zero
        }
        location = newLocation
        self.previousLocation = newLocation
        previousDate = date
    }

    mutating func end() {
        self = ToolbarHoverTracker()
    }
}

struct ToolbarButton<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme

    let content: Content
    let accessibilityLabel: String
    let isSelected: Bool
    let isHighlighted: Bool
    let isHovered: Bool
    let isEnabled: Bool
    let size: CGFloat
    let contentScale: CGFloat
    let selectionStyle: ToolbarSelectionStyle
    let selectionNamespace: Namespace.ID?
    let selectionID: String?
    let onHoverChanged: (Bool) -> Void
    let onPressedChanged: (Bool) -> Void
    let action: () -> Void

    @State private var hoverTracker = ToolbarHoverTracker()
    @State private var hapticBox = ToolbarHapticBox()

    private var magnetOffset: CGSize {
        guard let location = hoverTracker.location else { return .zero }
        return ToolbarMagnet.offset(
            for: location,
            velocity: hoverTracker.velocity,
            in: CGSize(width: size, height: size)
        )
    }

    init(
        content: Content,
        accessibilityLabel: String,
        isSelected: Bool,
        isHighlighted: Bool,
        isHovered: Bool,
        isEnabled: Bool = true,
        size: CGFloat = ToolbarLayout.buttonSize,
        contentScale: CGFloat = 1,
        selectionStyle: ToolbarSelectionStyle = .accent,
        selectionNamespace: Namespace.ID? = nil,
        selectionID: String? = nil,
        onHoverChanged: @escaping (Bool) -> Void,
        onPressedChanged: @escaping (Bool) -> Void,
        action: @escaping () -> Void
    ) {
        self.content = content
        self.accessibilityLabel = accessibilityLabel
        self.isSelected = isSelected
        self.isHighlighted = isHighlighted
        self.isHovered = isHovered
        self.isEnabled = isEnabled
        self.size = size
        self.contentScale = contentScale
        self.selectionStyle = selectionStyle
        self.selectionNamespace = selectionNamespace
        self.selectionID = selectionID
        self.onHoverChanged = onHoverChanged
        self.onPressedChanged = onPressedChanged
        self.action = action
    }

    var body: some View {
        Button {
            // The disabled history item remains visually pressable, but its
            // action is suppressed. No undo/redo behavior is introduced.
            guard isEnabled else { return }
            hapticBox.trigger(style: selectionStyle.hapticStyle, at: hoverTracker.location)
            action()
        } label: {
            content
        }
        .buttonStyle(
            ToolbarButtonStyle(
                hovered: isHovered,
                highlighted: isHighlighted,
                selected: isSelected,
                enabled: isEnabled,
                colorScheme: colorScheme,
                size: size,
                contentScale: contentScale,
                selectionStyle: selectionStyle,
                selectionNamespace: selectionNamespace,
                selectionID: selectionID,
                magnetOffset: magnetOffset,
                onPressedChanged: { pressed in
                    onPressedChanged(pressed)
                    if pressed { hapticBox.prepare() }
                }
            )
        )
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .toolbarContinuousHover { phase in
            switch phase {
            case .active(let location):
                let wasActive = hoverTracker.location != nil
                hoverTracker.update(to: location)
                if !wasActive { onHoverChanged(true) }
            case .ended:
                if hoverTracker.location != nil { onHoverChanged(false) }
                hoverTracker.end()
            }
        }
        .background(
            ToolbarHapticProbe { hapticBox.attach($0) }
                .frame(width: size, height: size)
                .allowsHitTesting(false)
        )
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(isEnabled ? "Aktiviert" : "Derzeit nicht verfügbar")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct ToolbarButtonStyle: ButtonStyle {
    let hovered: Bool
    let highlighted: Bool
    let selected: Bool
    let enabled: Bool
    let colorScheme: ColorScheme?
    let size: CGFloat
    let contentScale: CGFloat
    let selectionStyle: ToolbarSelectionStyle
    let selectionNamespace: Namespace.ID?
    let selectionID: String?
    let magnetOffset: CGSize
    let onPressedChanged: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let background: Color
        let foreground: Color
        let selectionScale: CGFloat

        switch selectionStyle {
        case .accent:
            foreground = selected
                ? ToolbarColors.accentForeground(for: colorScheme)
                : ToolbarColors.icon(for: colorScheme)
            selectionScale = selected ? 1.03 : 1
            if pressed {
                background = ToolbarColors.accentPressed(for: colorScheme)
            } else if hovered && !selected {
                background = ToolbarColors.hovered(for: colorScheme)
            } else {
                background = ToolbarColors.accent(for: colorScheme)
            }
        case .neutral:
            foreground = ToolbarColors.icon(for: colorScheme)
            selectionScale = 1
            if pressed {
                background = ToolbarColors.neutralPressed(for: colorScheme)
            } else if hovered {
                background = ToolbarColors.hovered(for: colorScheme)
            } else {
                background = ToolbarColors.selectedNeutral(for: colorScheme)
            }
        case .history:
            foreground = ToolbarColors.icon(for: colorScheme)
            selectionScale = 1
            background = pressed
                ? ToolbarColors.neutralPressed(for: colorScheme)
                : ToolbarColors.hovered(for: colorScheme)
        }

        return ZStack {
            Group {
                if highlighted {
                    if let namespace = selectionNamespace, let id = selectionID {
                        Circle()
                            .fill(background)
                            .frame(width: size, height: size)
                            .matchedGeometryEffect(id: id, in: namespace)
                    } else {
                        Circle()
                            .fill(background)
                            .frame(width: size, height: size)
                    }
                }
            }
            configuration.label
                .frame(width: size, height: size)
                .foregroundStyle(foreground)
                .opacity(enabled ? 1 : 0.38)
                .scaleEffect((pressed ? 0.94 : selectionScale) * contentScale)
                // Only the visible label moves; the hit target and shared
                // background remain stationary during magnetic hover.
                .offset(magnetOffset)
        }
        .frame(width: size, height: size)
        .onChange(of: configuration.isPressed, perform: onPressedChanged)
        .animation(.spring(response: 0.28, dampingFraction: 0.65), value: magnetOffset)
        .animation(.spring(response: 0.25, dampingFraction: 0.55), value: pressed)
        .animation(.spring(response: 0.30, dampingFraction: 0.65), value: contentScale)
        .animation(.easeOut(duration: 0.15), value: hovered)
        .animation(.spring(response: 0.30, dampingFraction: 0.72), value: highlighted)
    }
}

struct ColorButton: View {
    let option: ToolbarColorOption
    let isSelected: Bool
    let isHighlighted: Bool
    let isHovered: Bool
    let selectionNamespace: Namespace.ID?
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
            isHighlighted: isHighlighted,
            isHovered: isHovered,
            size: ToolbarLayout.colorButtonSize,
            contentScale: bounceScale,
            selectionStyle: .neutral,
            selectionNamespace: selectionNamespace,
            selectionID: "color-highlight",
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
            if isSelected {
                Circle()
                    .stroke(ToolbarColors.colorRing(for: colorScheme), lineWidth: 1.25)
                    .frame(width: 20, height: 20)
            }
        }
    }
}

struct GripperView: View {
    let isPressed: Bool
    let isHovered: Bool
    let onHoverChanged: (Bool) -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let backgroundColor: Color
        if isPressed {
            backgroundColor = ToolbarColors.pressed(for: colorScheme)
        } else if isHovered {
            backgroundColor = ToolbarColors.hovered(for: colorScheme)
        } else {
            backgroundColor = .clear
        }
        let dotColor = ToolbarColors.icon(for: colorScheme)

        return VStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: 4) {
                    ForEach(0..<2, id: \.self) { _ in
                        Circle()
                            .fill(dotColor.opacity(isPressed ? 0.85 : 0.55))
                            .frame(
                                width: ToolbarLayout.gripperDotSize,
                                height: ToolbarLayout.gripperDotSize
                            )
                    }
                }
                .frame(width: 14, alignment: .center)
            }
        }
        .frame(
            width: ToolbarLayout.gripperWidth,
            height: ToolbarLayout.sectionHeight,
            alignment: .center
        )
        // Rectangle reaches the gripper's own left/top/bottom edges. The outer
        // rounded toolbar clip prevents any spill at the bar's corners.
        .background(Rectangle().fill(backgroundColor))
        .contentShape(Rectangle())
        .onHover { onHoverChanged($0) }
        .accessibilityLabel("Werkzeugleiste verschieben")
        .accessibilityHint("Gedrückt halten und ziehen")
    }
}

struct ToolbarContinuousHoverModifier: ViewModifier {
    let action: (HoverPhase) -> Void

    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.onContinuousHover(coordinateSpace: .local, perform: action)
        } else {
            // This overload is available from iOS 16 and supplies the same
            // local HoverPhase values on the minimum deployment target.
            content.onContinuousHover(perform: action)
        }
    }
}

extension View {
    func toolbarContinuousHover(_ action: @escaping (HoverPhase) -> Void) -> some View {
        self.modifier(ToolbarContinuousHoverModifier(action: action))
    }
}

// A real, attached UIKit view lets the system route view/location-aware
// feedback to Apple Pencil Pro where supported. The system still decides
// whether haptics are enabled and whether the hardware can play them.
final class ToolbarHapticBox {
    private weak var view: UIView?
    private var impactGenerator: UIImpactFeedbackGenerator?
    private var selectionGenerator: UISelectionFeedbackGenerator?

    func attach(_ view: UIView) {
        guard self.view !== view else { return }
        self.view = view
        if #available(iOS 17.5, *) {
            impactGenerator = UIImpactFeedbackGenerator(style: .light, view: view)
            selectionGenerator = UISelectionFeedbackGenerator(view: view)
        } else {
            impactGenerator = UIImpactFeedbackGenerator(style: .light)
            selectionGenerator = UISelectionFeedbackGenerator()
        }
        prepare()
    }

    func prepare() {
        impactGenerator?.prepare()
        selectionGenerator?.prepare()
    }

    func trigger(style: ToolbarHapticStyle, at location: CGPoint?) {
        guard let view = view else { return }
        let requestedPoint = location ?? CGPoint(x: view.bounds.midX, y: view.bounds.midY)
        // Hover coordinates and the probe can have different local origins.
        // Clamp to the attached view so the system always receives a valid point.
        let point = CGPoint(
            x: min(max(requestedPoint.x, view.bounds.minX), view.bounds.maxX),
            y: min(max(requestedPoint.y, view.bounds.minY), view.bounds.maxY)
        )
        switch style {
        case .impact:
            if #available(iOS 17.5, *) {
                impactGenerator?.impactOccurred(intensity: 0.45, at: point)
            } else {
                impactGenerator?.impactOccurred()
            }
        case .selection:
            if #available(iOS 17.5, *) {
                selectionGenerator?.selectionChanged(at: point)
            } else {
                selectionGenerator?.selectionChanged()
            }
        }
        prepare()
    }
}

struct ToolbarHapticProbe: UIViewRepresentable {
    let onView: (UIView) -> Void

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        onView(view)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}
}
