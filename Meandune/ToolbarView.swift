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

    var uiColor: Color {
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

    var innerBorderColor: Color {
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
    static let width: CGFloat = 731
    static let height: CGFloat = 100
    static let sectionHeight: CGFloat = 88
    static let buttonSize: CGFloat = 38
    static let colorButtonSize: CGFloat = 34
    static let iconSize: CGFloat = 25
    static let colorDotSize: CGFloat = 24
    static let gripperDotSize: CGFloat = 4
    static let spacing: CGFloat = 4
    static let displayScale: CGFloat = 0.94
}

enum ToolbarColors {
    static let accent = Color(red: 0.78, green: 0.94, blue: 0.96)
    static let accentPressed = Color(red: 0.68, green: 0.88, blue: 0.91)
    static let accentForeground = Color(red: 0.04, green: 0.48, blue: 0.58)
    static let icon = Color(red: 0.25, green: 0.27, blue: 0.29)
    static let hovered = Color.gray.opacity(0.10)
    static let pressed = Color.gray.opacity(0.22)
    static let selectedNeutral = Color.gray.opacity(0.18)
    static let neutralPressed = Color.gray.opacity(0.28)
}

struct ToolbarView: View {
    @State private var selectedMainTool: MainTool = .pencil
    @State private var selectedSubtool: Subtool = .fountainPen
    @State private var selectedLineWidth: LineWidth = .veryThin
    @State private var selectedColor: ToolbarColorOption = .black

    @State private var toolbarOffset = CGSize.zero
    @State private var dragStartOffset = CGSize.zero
    @State private var isGripperHovered = false
    @State private var isGripperPressed = false
    @Namespace private var selectionNamespace

    var body: some View {
        GeometryReader { geometry in
            let scale = Self.scale(for: geometry.size)
            let displayOffset = Self.clampedOffset(
                toolbarOffset,
                for: geometry.size,
                scale: scale
            )
            ZStack {
                toolbarContent(containerSize: geometry.size, scale: scale)
                    .scaleEffect(scale)
                    .offset(x: displayOffset.width, y: displayOffset.height)
                    // Direct manipulation must not lag behind the pointer.
                    .animation(nil, value: displayOffset)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                toolbarOffset = Self.initialOffset(for: geometry.size, scale: scale)
            }
            .onChange(of: geometry.size) { _ in
                toolbarOffset = Self.clampedOffset(
                    toolbarOffset,
                    for: geometry.size,
                    scale: scale
                )
            }
        }
    }

    @ViewBuilder
    private func toolbarContent(containerSize: CGSize, scale: CGFloat) -> some View {
        HStack(spacing: 0) {
            gripperSection(containerSize: containerSize, scale: scale)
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
        .padding(6)
        .frame(width: ToolbarLayout.width, height: ToolbarLayout.height)
        .background(toolbarBackground)
    }

    private var toolbarBackground: some View {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(Color(red: 0.995, green: 0.995, blue: 0.99))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(Color.gray.opacity(0.24), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 2)
    }

    private func toolbarDivider() -> some View {
        Rectangle()
            .fill(Color.gray.opacity(0.22))
            .frame(width: 1, height: 64)
    }

    private func gripperSection(containerSize: CGSize, scale: CGFloat) -> some View {
        let drag = DragGesture(minimumDistance: 0)
            .onChanged { value in
                if !isGripperPressed {
                    dragStartOffset = toolbarOffset
                }
                isGripperPressed = true
                let requestedOffset = Self.translatedOffset(
                    dragStartOffset,
                    value.translation
                )
                toolbarOffset = Self.clampedOffset(
                    requestedOffset,
                    for: containerSize,
                    scale: scale
                )
            }
            .onEnded { _ in
                toolbarOffset = Self.clampedOffset(
                    toolbarOffset,
                    for: containerSize,
                    scale: scale
                )
                isGripperPressed = false
            }

        return HStack(spacing: ToolbarLayout.spacing) {
            GripperView(
                isPressed: isGripperPressed,
                isHovered: isGripperHovered,
                onHoverChanged: { isGripperHovered = $0 }
            )
            .gesture(drag)
            VStack(spacing: ToolbarLayout.spacing) {
                ToolbarButton(
                    content: ToolbarAssetImage(name: "rueckgaengig"),
                    accessibilityLabel: "Rückgängig",
                    isSelected: false,
                    selectionStyle: .history,
                    action: {}
                )
                ToolbarButton(
                    content: ToolbarAssetImage(name: "wiederholen"),
                    accessibilityLabel: "Vorgängig",
                    isSelected: false,
                    isEnabled: false,
                    selectionStyle: .history,
                    action: {}
                )
            }
        }
        .frame(width: 74, height: ToolbarLayout.sectionHeight)
        .padding(.trailing, 4)
        .frame(width: 78, height: ToolbarLayout.sectionHeight)
        // Only GripperView owns the gray hover/press rectangle. Undo and Redo
        // stay outside that rectangle and retain their transparent styling.
    }

    private func mainToolsSection() -> some View {
        // Two rows of 38-point buttons plus their 4-point spacing.
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.buttonSize), spacing: ToolbarLayout.spacing),
                count: 4
            ),
            spacing: ToolbarLayout.spacing
        ) {
            ForEach(MainTool.allCases, id: \.self) { tool in
                ToolbarButton(
                    content: ToolbarAssetImage(name: tool.assetName),
                    accessibilityLabel: tool.rawValue,
                    isSelected: selectedMainTool == tool,
                    selectionStyle: .accent,
                    selectionNamespace: selectionNamespace,
                    selectionID: "main-selection",
                    action: {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) {
                            selectedMainTool = tool
                        }
                    }
                )
            }
        }
        .frame(width: 164, height: 80)
        .padding(4)
        .frame(width: 172, height: ToolbarLayout.sectionHeight)
    }

    private func subtoolsSection() -> some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.buttonSize), spacing: ToolbarLayout.spacing),
                count: 4
            ),
            spacing: ToolbarLayout.spacing
        ) {
            ForEach(Subtool.allCases, id: \.self) { tool in
                ToolbarButton(
                    content: ToolbarAssetImage(name: tool.assetName),
                    accessibilityLabel: tool.rawValue,
                    isSelected: selectedSubtool == tool,
                    selectionStyle: .accent,
                    selectionNamespace: selectionNamespace,
                    selectionID: "sub-selection",
                    action: {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) {
                            selectedSubtool = tool
                        }
                    }
                )
            }
        }
        .frame(width: 164, height: 80)
        .padding(4)
        .frame(width: 172, height: ToolbarLayout.sectionHeight)
    }

    private func thicknessSection() -> some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.buttonSize), spacing: ToolbarLayout.spacing),
                count: 2
            ),
            spacing: ToolbarLayout.spacing
        ) {
            ForEach(LineWidth.allCases, id: \.self) { width in
                ToolbarButton(
                    content: LineWidthGlyph(lineWidth: width.previewLineWidth),
                    accessibilityLabel: width.rawValue,
                    isSelected: selectedLineWidth == width,
                    selectionStyle: .neutral,
                    selectionNamespace: selectionNamespace,
                    selectionID: "width-selection",
                    action: {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selectedLineWidth = width
                        }
                    }
                )
            }
        }
        .frame(width: 80, height: 80)
        .padding(4)
        .frame(width: 88, height: ToolbarLayout.sectionHeight)
    }

    private func colorsSection() -> some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.colorButtonSize), spacing: ToolbarLayout.spacing),
                count: 5
            ),
            spacing: ToolbarLayout.spacing
        ) {
            ForEach(ToolbarColorOption.allCases, id: \.self) { option in
                ColorButton(
                    option: option,
                    isSelected: selectedColor == option,
                    action: {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.65)) {
                            selectedColor = option
                        }
                    }
                )
            }
        }
        .frame(width: 186, height: 72)
        .padding(.leading, 4)
        .padding(.trailing, 16)
        .padding(.vertical, 8)
        .frame(width: 206, height: ToolbarLayout.sectionHeight)
    }

    private static func scale(for size: CGSize) -> CGFloat {
        let horizontalScale = max(1, size.width - 24) / ToolbarLayout.width
        let verticalScale = max(1, size.height - 24) / ToolbarLayout.height
        return min(
            ToolbarLayout.displayScale,
            min(horizontalScale, verticalScale)
        )
    }

    private static func initialOffset(for size: CGSize, scale: CGFloat) -> CGSize {
        let verticalMargin: CGFloat = 16
        let maxVerticalOffset = max(
            0,
            (size.height - ToolbarLayout.height * scale) / 2 - verticalMargin
        )
        return CGSize(width: 0, height: maxVerticalOffset)
    }

    private static func translatedOffset(_ base: CGSize, _ translation: CGSize) -> CGSize {
        CGSize(
            width: base.width + translation.width,
            height: base.height + translation.height
        )
    }

    private static func clampedOffset(_ offset: CGSize, for size: CGSize, scale: CGFloat) -> CGSize {
        let margin: CGFloat = 16
        let maxHorizontalOffset = max(
            0,
            (size.width - ToolbarLayout.width * scale) / 2 - margin
        )
        let maxVerticalOffset = max(
            0,
            (size.height - ToolbarLayout.height * scale) / 2 - margin
        )
        return CGSize(
            width: min(max(offset.width, -maxHorizontalOffset), maxHorizontalOffset),
            height: min(max(offset.height, -maxVerticalOffset), maxVerticalOffset)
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

    var body: some View {
        let lineLength: CGFloat = 12
        let centerX = ToolbarLayout.buttonSize / 2
        let centerY = ToolbarLayout.buttonSize / 2
        return Path { path in
            path.move(to: CGPoint(x: centerX - lineLength / 2, y: centerY))
            path.addLine(to: CGPoint(x: centerX + lineLength / 2, y: centerY))
        }
        .stroke(
            Color(red: 0.25, green: 0.27, blue: 0.29),
            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
        )
        .frame(width: ToolbarLayout.buttonSize, height: ToolbarLayout.buttonSize)
    }
}

enum ToolbarSelectionStyle {
    case accent
    case neutral
    case history
}

enum ToolbarMagnet {
    static let maximumOffset: CGFloat = 3
    static let response: CGFloat = 0.12

    static func offset(for location: CGPoint, in size: CGSize) -> CGSize {
        let centerX = size.width / 2
        let centerY = size.height / 2
        let dx = location.x - centerX
        let dy = location.y - centerY
        return CGSize(
            width: min(max(dx * response, -maximumOffset), maximumOffset),
            height: min(max(dy * response, -maximumOffset), maximumOffset)
        )
    }
}

struct ToolbarButton<Content: View>: View {
    let content: Content
    let accessibilityLabel: String
    let isSelected: Bool
    let isEnabled: Bool
    let selectionStyle: ToolbarSelectionStyle
    let selectionNamespace: Namespace.ID?
    let selectionID: String?
    let action: () -> Void

    @State private var isHovered = false
    @State private var hoverLocation: CGPoint?
    @State private var feedbackTrigger = 0

    private var magnetOffset: CGSize {
        guard isHovered, let location = hoverLocation else {
            return .zero
        }
        return ToolbarMagnet.offset(
            for: location,
            in: CGSize(
                width: ToolbarLayout.buttonSize,
                height: ToolbarLayout.buttonSize
            )
        )
    }

    init(
        content: Content,
        accessibilityLabel: String,
        isSelected: Bool,
        isEnabled: Bool = true,
        selectionStyle: ToolbarSelectionStyle = .accent,
        selectionNamespace: Namespace.ID? = nil,
        selectionID: String? = nil,
        action: @escaping () -> Void
    ) {
        self.content = content
        self.accessibilityLabel = accessibilityLabel
        self.isSelected = isSelected
        self.isEnabled = isEnabled
        self.selectionStyle = selectionStyle
        self.selectionNamespace = selectionNamespace
        self.selectionID = selectionID
        self.action = action
    }

    var body: some View {
        Button {
            action()
            feedbackTrigger += 1
        } label: {
            content
        }
        .buttonStyle(
            ToolbarButtonStyle(
                hovered: isHovered,
                selected: isSelected,
                enabled: isEnabled,
                selectionStyle: selectionStyle,
                selectionNamespace: selectionNamespace,
                selectionID: selectionID,
                magnetOffset: magnetOffset
            )
        )
        .frame(width: ToolbarLayout.buttonSize, height: ToolbarLayout.buttonSize)
        // Keep the hit area and hover tracking stable while the visible button
        // content moves towards the pointer.
        .contentShape(Rectangle())
        .toolbarContinuousHover { phase in
            switch phase {
            case .active(let location):
                hoverLocation = location
                isHovered = true
            case .ended:
                hoverLocation = nil
                isHovered = false
            }
        }
        .disabled(!isEnabled)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .toolbarHapticFeedback(style: selectionStyle, trigger: feedbackTrigger)
    }
}

struct ToolbarButtonStyle: ButtonStyle {
    let hovered: Bool
    let selected: Bool
    let enabled: Bool
    let selectionStyle: ToolbarSelectionStyle
    let selectionNamespace: Namespace.ID?
    let selectionID: String?
    let magnetOffset: CGSize

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && enabled
        let activeHover = hovered && enabled
        let background: Color
        let foreground: Color
        let selectionScale: CGFloat

        switch selectionStyle {
        case .accent:
            foreground = selected ? ToolbarColors.accentForeground : ToolbarColors.icon
            selectionScale = selected ? 1.04 : 1
            if selected {
                background = pressed ? ToolbarColors.accentPressed : ToolbarColors.accent
            } else if pressed {
                background = ToolbarColors.pressed
            } else if activeHover {
                background = ToolbarColors.hovered
            } else {
                background = .clear
            }
        case .neutral:
            foreground = ToolbarColors.icon
            selectionScale = 1
            if selected {
                background = pressed ? ToolbarColors.neutralPressed : ToolbarColors.selectedNeutral
            } else if pressed {
                background = ToolbarColors.pressed
            } else if activeHover {
                background = ToolbarColors.hovered
            } else {
                background = .clear
            }
        case .history:
            // History placeholders remain uncolored and never inherit the
            // gripper's gray background.
            foreground = ToolbarColors.icon
            selectionScale = 1
            background = .clear
        }

        return configuration.label
            .frame(width: ToolbarLayout.buttonSize, height: ToolbarLayout.buttonSize)
            .background(
                Group {
                    if selected,
                       let namespace = selectionNamespace,
                       let id = selectionID {
                        Circle()
                            .fill(background)
                            .matchedGeometryEffect(id: id, in: namespace)
                    } else {
                        Circle()
                            .fill(background)
                    }
                }
            )
            .foregroundStyle(foreground)
            .opacity(enabled ? 1 : 0.35)
            .scaleEffect(pressed ? 0.96 : selectionScale)
            // The circle and the complete label share this offset, so icons
            // and all other button content glide together.
            .offset(magnetOffset)
            .animation(.easeOut(duration: 0.12), value: magnetOffset)
            .animation(.spring(response: 0.25, dampingFraction: 0.55), value: pressed)
            .animation(.easeOut(duration: 0.15), value: hovered)
            .animation(.spring(response: 0.32, dampingFraction: 0.72), value: selected)
    }
}

struct ColorButton: View {
    let option: ToolbarColorOption
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false
    @State private var hoverLocation: CGPoint?
    @State private var feedbackTrigger = 0

    private var magnetOffset: CGSize {
        guard isHovered, let location = hoverLocation else {
            return .zero
        }
        return ToolbarMagnet.offset(
            for: location,
            in: CGSize(
                width: ToolbarLayout.colorButtonSize,
                height: ToolbarLayout.colorButtonSize
            )
        )
    }

    var body: some View {
        Button {
            action()
            feedbackTrigger += 1
        } label: {
            ZStack {
                // Every color has exactly the same frame and fill.
                Circle()
                    .fill(option.uiColor)
                    .frame(width: ToolbarLayout.colorDotSize, height: ToolbarLayout.colorDotSize)
                // A darker border of the color's own hue sits inside the fill.
                Circle()
                    .stroke(option.innerBorderColor, lineWidth: 1.2)
                    .frame(
                        width: ToolbarLayout.colorDotSize - 2,
                        height: ToolbarLayout.colorDotSize - 2
                    )
                if isSelected {
                    // Only the requested inner white ring is slightly thicker.
                    Circle()
                        .stroke(Color.white, lineWidth: 1.25)
                        .frame(width: 20, height: 20)
                        .transition(.opacity)
                }
            }
        }
        .buttonStyle(
            ColorButtonStyle(
                hovered: isHovered,
                selected: isSelected,
                magnetOffset: magnetOffset
            )
        )
        .frame(width: ToolbarLayout.colorButtonSize, height: ToolbarLayout.colorButtonSize)
        .contentShape(Rectangle())
        .toolbarContinuousHover { phase in
            switch phase {
            case .active(let location):
                hoverLocation = location
                isHovered = true
            case .ended:
                hoverLocation = nil
                isHovered = false
            }
        }
        .accessibilityLabel(option.rawValue)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .toolbarHapticFeedback(style: .neutral, trigger: feedbackTrigger)
    }
}

struct ColorButtonStyle: ButtonStyle {
    let hovered: Bool
    let selected: Bool
    let magnetOffset: CGSize

    func makeBody(configuration: Configuration) -> some View {
        let outerOpacity = configuration.isPressed
            ? 0.16
            : (hovered ? 0.08 : 0)
        return ZStack {
            if outerOpacity > 0 {
                Circle()
                    .fill(Color.gray.opacity(outerOpacity))
                    .frame(
                        width: ToolbarLayout.colorButtonSize,
                        height: ToolbarLayout.colorButtonSize
                    )
            }
            configuration.label
        }
        .frame(width: ToolbarLayout.colorButtonSize, height: ToolbarLayout.colorButtonSize)
        .offset(magnetOffset)
        // No scale effect: selection and pressing never change color-dot size.
        .animation(.easeOut(duration: 0.12), value: magnetOffset)
        .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
        .animation(.easeOut(duration: 0.15), value: hovered)
        .animation(.easeInOut(duration: 0.15), value: selected)
    }
}

struct GripperView: View {
    let isPressed: Bool
    let isHovered: Bool
    let onHoverChanged: (Bool) -> Void

    var body: some View {
        let backgroundColor: Color
        if isPressed {
            backgroundColor = Color.gray.opacity(0.20)
        } else if isHovered {
            backgroundColor = Color.gray.opacity(0.10)
        } else {
            backgroundColor = .clear
        }

        return VStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: 4) {
                    ForEach(0..<2, id: \.self) { _ in
                        Circle()
                            .fill(isPressed ? Color.gray.opacity(0.75) : Color.gray.opacity(0.50))
                            .frame(
                                width: ToolbarLayout.gripperDotSize,
                                height: ToolbarLayout.gripperDotSize
                            )
                    }
                }
                .frame(width: 12, alignment: .center)
            }
        }
        .frame(
            width: 32,
            height: ToolbarLayout.sectionHeight,
            alignment: .center
        )
        // A full rectangle makes the gray area reach every edge of the
        // gripper-only region; Undo/Redo are not part of this view.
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

    @ViewBuilder
    func toolbarHapticFeedback(style: ToolbarSelectionStyle, trigger: Int) -> some View {
        if #available(iOS 17.0, *) {
            switch style {
            case .history:
                // Attach feedback to this button's view. SwiftUI supplies the
                // view context; the system decides whether Pencil Pro plays it.
                self.sensoryFeedback(
                    .impact(weight: .light, intensity: 0.2),
                    trigger: trigger
                )
            case .accent, .neutral:
                self.sensoryFeedback(.selection, trigger: trigger)
            }
        } else {
            self
        }
    }
}
