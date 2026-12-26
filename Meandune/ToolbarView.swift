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
    static let colorTrailingPadding: CGFloat = 12
    static let dividerWidth: CGFloat = 1
    static let dividerHeight: CGFloat = 68
    static let cornerRadius: CGFloat = 28
    static let edgeMargin: CGFloat = 12
    static let borderInset: CGFloat = 0.75

    static var gripperSectionWidth: CGFloat {
        gripperWidth + gripperGap + (2 * buttonSize) + gridSpacing + (2 * gripperPadding)
    }

    // The gripper backdrop reaches the bar's left, top and bottom edges. Its
    // right edge stays beside the six dots, before the history buttons.
    static var gripperBackgroundWidth: CGFloat {
        outerPadding + gripperPadding + gripperWidth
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

    static func canScroll(for container: CGSize) -> Bool {
        visibleSize(for: container).width < naturalWidth - 0.5
    }

    static func initialCenter(for container: CGSize) -> CGPoint {
        let size = visibleSize(for: container)
        let verticalMargin = min(edgeMargin, max(0, (container.height - size.height) / 2))
        return CGPoint(x: container.width / 2, y: verticalMargin + size.height / 2)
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

        // Preserve the relative center without first clamping the old position.
        // Clamping twice during a continuous resize caused visible wobble.
        let relativeX = center.x / oldContainer.width
        let relativeY = center.y / oldContainer.height
        let proposedCenter = CGPoint(
            x: relativeX * newContainer.width,
            y: relativeY * newContainer.height
        )
        return constrainedCenter(
            proposedCenter,
            for: newContainer,
            visibleSize: visibleSize(for: newContainer)
        )
    }

    // During a drag the bar is deliberately allowed to leave the window.
    // constrainedCenter is applied only when the grip is released.
    static func dragCenter(_ requested: CGPoint, for container: CGSize) -> CGPoint {
        requested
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
    @State private var previousContainerSize = CGSize.zero
    @State private var hasPosition = false
    @State private var dragStartCenter: CGPoint?
    @State private var isDragging = false
    @State private var isGripperPressed = false
    @State private var isGripperHovered = false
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
            let visibleSize = ToolbarLayout.visibleSize(for: containerSize)
            let center = hasPosition
                ? toolbarCenter
                : ToolbarLayout.initialCenter(for: containerSize)

            ZStack(alignment: .topLeading) {
                toolbarScrollContent(
                    containerSize: containerSize,
                    visibleSize: visibleSize
                )
                .position(x: center.x, y: center.y)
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
                // Resize updates are deliberately not animated. Only the drag
                // release uses a spring, so continuous resizing cannot wobble.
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
        let canScroll = ToolbarLayout.canScroll(for: containerSize)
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
            // A full-size bar is not scrollable. A narrowed viewport is the
            // only situation in which its hidden content can be revealed.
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
        // Draw the actual gray rim after clipping, inset by half the stroke.
        // It therefore remains visible instead of being cut in half at an edge.
        .overlay(toolbarBorder(for: visibleSize))
    }

    private func toolbarContent(containerSize: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            gripperBackground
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
        .frame(
            width: ToolbarLayout.naturalWidth,
            height: ToolbarLayout.naturalHeight
        )
    }

    private var gripperBackground: some View {
        GripperBackgroundShape(cornerRadius: ToolbarLayout.cornerRadius)
            .fill(ToolbarColors.gripperBase(for: colorScheme))
            .frame(
                width: ToolbarLayout.gripperBackgroundWidth,
                height: ToolbarLayout.naturalHeight
            )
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

    private func gripperSection(containerSize: CGSize) -> some View {
        let drag = DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                if dragStartCenter == nil {
                    dragStartCenter = toolbarCenter
                }
                isDragging = true
                isGripperPressed = true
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
                isGripperPressed = false
            }

        return HStack(spacing: ToolbarLayout.gripperGap) {
            GripperView(
                isPressed: isGripperPressed || isDragging,
                isHovered: isGripperHovered,
                onHoverChanged: { isGripperHovered = $0 }
            )
            .simultaneousGesture(drag)
            // Zero duration supplies touch-down feedback before translation.
            .onLongPressGesture(
                minimumDuration: 0,
                maximumDistance: .infinity,
                perform: {},
                onPressingChanged: { pressing in
                    isGripperPressed = pressing
                }
            )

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
                mainPressed = nil
                mainHovered = nil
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
            isSelectionHighlighted: selectedSubtool == tool,
            isInteractionHighlighted: subInteractionHighlight == tool,
            isHovered: subHovered == tool,
            selectionStyle: .accent,
            selectionNamespace: selectionNamespace,
            selectionID: "sub-selection",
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
            isSelectionHighlighted: selectedLineWidth == width,
            isInteractionHighlighted: widthInteractionHighlight == width,
            isHovered: widthHovered == width,
            selectionStyle: .neutral,
            selectionNamespace: selectionNamespace,
            selectionID: "width-selection",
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
        .padding(.leading, ToolbarLayout.colorSectionPadding)
        .padding(.trailing, ToolbarLayout.colorTrailingPadding)
        .padding(.vertical, 10)
        .frame(width: ToolbarLayout.colorsSectionWidth, height: ToolbarLayout.sectionHeight)
    }

    private func colorButton(_ option: ToolbarColorOption) -> some View {
        ColorButton(
            option: option,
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
                colorHovered = nil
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
    let isSelectionHighlighted: Bool
    let isInteractionHighlighted: Bool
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
    @State private var isTouching = false
    @State private var hapticGeneration = 0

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
        isSelectionHighlighted: Bool,
        isInteractionHighlighted: Bool,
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
        self.isSelectionHighlighted = isSelectionHighlighted
        self.isInteractionHighlighted = isInteractionHighlighted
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
            action()
        } label: {
            content
        }
        .buttonStyle(
            ToolbarButtonStyle(
                hovered: isHovered,
                selectionHighlighted: isSelectionHighlighted,
                interactionHighlighted: isInteractionHighlighted,
                selected: isSelected,
                touching: isTouching,
                enabled: isEnabled,
                colorScheme: colorScheme,
                size: size,
                contentScale: contentScale,
                selectionStyle: selectionStyle,
                selectionNamespace: selectionNamespace,
                selectionID: selectionID,
                magnetOffset: magnetOffset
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
        .onLongPressGesture(
            minimumDuration: 0,
            maximumDistance: .infinity,
            perform: {},
            onPressingChanged: { pressing in
                updateTouching(pressing)
            }
        )
        .background(
            ToolbarHapticProbe { hapticBox.attach($0) }
                .frame(width: size, height: size)
                .allowsHitTesting(false)
        )
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(isEnabled ? "Aktiviert" : "Derzeit nicht verfügbar")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .modifier(
            ToolbarSensoryFeedbackModifier(
                trigger: hapticGeneration,
                style: selectionStyle.hapticStyle
            )
        )
    }

    private func updateTouching(_ pressing: Bool) {
        guard isTouching != pressing else { return }
        isTouching = pressing
        onPressedChanged(pressing)
        guard pressing else { return }

        // On iOS 17+ the modifier observes this generation and associates the
        // feedback with the button. Older systems use the UIKit fallback.
        hapticGeneration += 1
        if #available(iOS 17.0, *) {
            // Sensory feedback is driven by hapticGeneration above.
        } else {
            hapticBox.prepare()
            hapticBox.trigger(style: selectionStyle.hapticStyle, at: hoverTracker.location)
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
    let selectionNamespace: Namespace.ID?
    let selectionID: String?
    let magnetOffset: CGSize

    func makeBody(configuration: Configuration) -> some View {
        // Do not use ButtonStyle.Configuration.isPressed here. On Pencil input
        // it can lag behind the actual touch-down by roughly half a second.
        let pressed = touching
        let interactionVisible = interactionHighlighted || pressed
        let selectionColor: Color
        let interactionColor: Color
        let foreground: Color
        let selectionScale: CGFloat

        switch selectionStyle {
        case .accent:
            foreground = selected || pressed
                ? ToolbarColors.accentForeground(for: colorScheme)
                : ToolbarColors.icon(for: colorScheme)
            selectionScale = selected ? 1.03 : 1
            selectionColor = ToolbarColors.accent(for: colorScheme)
            interactionColor = pressed
                ? ToolbarColors.accentPressed(for: colorScheme)
                : ToolbarColors.hovered(for: colorScheme)
        case .neutral:
            foreground = ToolbarColors.icon(for: colorScheme)
            selectionScale = 1
            selectionColor = ToolbarColors.selectedNeutral(for: colorScheme)
            interactionColor = pressed
                ? ToolbarColors.neutralPressed(for: colorScheme)
                : ToolbarColors.hovered(for: colorScheme)
        case .history:
            foreground = ToolbarColors.icon(for: colorScheme)
            selectionScale = 1
            selectionColor = .clear
            interactionColor = pressed
                ? ToolbarColors.neutralPressed(for: colorScheme)
                : ToolbarColors.hovered(for: colorScheme)
        }

        return ZStack {
            selectionBackground(for: selectionColor)
            interactionBackground(for: interactionColor, visible: interactionVisible)
            configuration.label
                .frame(width: size, height: size)
                .foregroundStyle(foreground)
                .opacity(enabled ? 1 : 0.38)
                .scaleEffect((pressed ? 0.94 : selectionScale) * contentScale)
                // Only the visible label moves; hit targets and selection
                // backgrounds remain stationary during magnetic hover.
                .offset(magnetOffset)
        }
        .frame(width: size, height: size)
        .animation(.spring(response: 0.28, dampingFraction: 0.65), value: magnetOffset)
        .animation(.spring(response: 0.25, dampingFraction: 0.55), value: pressed)
        .animation(.spring(response: 0.30, dampingFraction: 0.65), value: contentScale)
        .animation(.easeOut(duration: 0.15), value: hovered)
        .animation(.easeInOut(duration: 0.16), value: interactionVisible)
        .animation(.spring(response: 0.30, dampingFraction: 0.72), value: selectionHighlighted)
    }

    @ViewBuilder
    private func selectionBackground(for color: Color) -> some View {
        if selectionHighlighted {
            if let namespace = selectionNamespace, let id = selectionID {
                Circle()
                    .fill(color)
                    .frame(width: size, height: size)
                    .matchedGeometryEffect(id: id, in: namespace)
            } else {
                Circle()
                    .fill(color)
                    .frame(width: size, height: size)
            }
        }
    }

    private func interactionBackground(for color: Color, visible: Bool) -> some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .opacity(visible ? 1 : 0)
    }
}

struct ToolbarSensoryFeedbackModifier: ViewModifier {
    let trigger: Int
    let style: ToolbarHapticStyle

    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            let feedback: SensoryFeedback
            switch style {
            case .impact:
                feedback = .impact(weight: .light, intensity: 0.45)
            case .selection:
                feedback = .selection
            }
            return AnyView(content.sensoryFeedback(feedback, trigger: trigger))
        } else {
            return AnyView(content)
        }
    }
}

struct ColorButton: View {
    let option: ToolbarColorOption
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
            size: ToolbarLayout.colorButtonSize,
            contentScale: bounceScale,
            selectionStyle: .neutral,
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

struct GripperView: View {
    let isPressed: Bool
    let isHovered: Bool
    let onHoverChanged: (Bool) -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let dotColor = ToolbarColors.icon(for: colorScheme)
        let dotOpacity = isPressed ? 0.85 : (isHovered ? 0.70 : 0.55)

        return VStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: 4) {
                    ForEach(0..<2, id: \.self) { _ in
                        Circle()
                            .fill(dotColor.opacity(dotOpacity))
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
        .contentShape(Rectangle())
        .onHover { onHoverChanged($0) }
        .accessibilityLabel("Werkzeugleiste verschieben")
        .accessibilityHint("Gedrückt halten und ziehen")
    }
}

// A left-rounded, right-square shape follows the bar's outer contour exactly.
// It reaches the left/top/bottom edges without a rectangular corner spill.
struct GripperBackgroundShape: Shape {
    let cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let radius = min(cornerRadius, min(rect.width / 2, rect.height / 2))
        guard radius > 0, rect.width > 0, rect.height > 0 else {
            return Path(rect)
        }

        let k = 0.5522847498
        let minX = rect.minX
        let minY = rect.minY
        let maxX = rect.maxX
        let maxY = rect.maxY
        var path = Path()
        path.move(to: CGPoint(x: maxX, y: minY))
        path.addLine(to: CGPoint(x: minX + radius, y: minY))
        path.addCurve(
            to: CGPoint(x: minX, y: minY + radius),
            control1: CGPoint(x: minX + radius * (1 - k), y: minY),
            control2: CGPoint(x: minX, y: minY + radius * (1 - k))
        )
        path.addLine(to: CGPoint(x: minX, y: maxY - radius))
        path.addCurve(
            to: CGPoint(x: minX + radius, y: maxY),
            control1: CGPoint(x: minX, y: maxY - radius * (1 - k)),
            control2: CGPoint(x: minX + radius * (1 - k), y: maxY)
        )
        path.addLine(to: CGPoint(x: maxX, y: maxY))
        path.closeSubpath()
        return path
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
