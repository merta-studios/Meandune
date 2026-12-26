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
    case magicWand = "Zauberstab"

    var assetName: String {
        switch self {
        case .fountainPen: return "fueller"
        case .ballpoint: return "kugelschreiber"
        case .brush: return "pinsel"
        case .marker: return "textmarker"
        case .pencil: return "buntstift"
        case .tape: return "klebeband"
        case .magicWand: return "zubehoer"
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
        }
    }
}

enum ToolbarLayout {
    static let width: CGFloat = 744
    static let height: CGFloat = 108
    static let sectionHeight: CGFloat = 96
    static let buttonSize: CGFloat = 42
    static let colorButtonSize: CGFloat = 38
    static let iconSize: CGFloat = 28
    static let colorDotSize: CGFloat = 26
    static let gripperDotSize: CGFloat = 4
    static let spacing: CGFloat = 4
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

// The system decides whether haptics can play on the current device and with
// the connected Pencil. No device or Pencil capability check is needed here.
final class ToolbarHaptics: ObservableObject {
    private let impactGenerator = UIImpactFeedbackGenerator(style: .light)
    private let selectionGenerator = UISelectionFeedbackGenerator()

    func prepare() {
        impactGenerator.prepare()
        selectionGenerator.prepare()
    }

    func buttonPressed() {
        impactGenerator.impactOccurred()
    }

    func selectionChanged() {
        selectionGenerator.selectionChanged()
    }
}

struct ToolbarView: View {
    @StateObject private var haptics = ToolbarHaptics()

    @State private var selectedMainTool: MainTool = .pencil
    @State private var selectedSubtool: Subtool = .fountainPen
    @State private var selectedLineWidth: LineWidth = .veryThin
    @State private var selectedColor: ToolbarColorOption = .black

    @State private var toolbarOffset = CGSize.zero
    @GestureState private var dragTranslation = CGSize.zero
    @State private var isGripperHovered = false
    @State private var isGripperPressed = false
    @Namespace private var selectionNamespace

    var body: some View {
        GeometryReader { geometry in
            let scale = Self.scale(for: geometry.size)
            let displayOffset = Self.clampedOffset(
                Self.translatedOffset(toolbarOffset, dragTranslation),
                for: geometry.size,
                scale: scale
            )
            ZStack {
                toolbarContent(containerSize: geometry.size, scale: scale)
                    .scaleEffect(scale)
                    .offset(x: displayOffset.width, y: displayOffset.height)
                    // A drag is direct manipulation, not an animated transition.
                    .animation(nil, value: dragTranslation)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                toolbarOffset = Self.initialOffset(for: geometry.size, scale: scale)
                haptics.prepare()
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
            toolbarDivider()
            colorsSection()
        }
        .toolbarGlassContainer()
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
            .frame(width: 1, height: 72)
    }

    private func gripperSection(containerSize: CGSize, scale: CGFloat) -> some View {
        // GestureState keeps the moving translation separate from the committed
        // offset, so each drag frame updates only the position of the toolbar.
        let drag = DragGesture(minimumDistance: 0)
            .updating($dragTranslation) { _, translation, _ in
                dragTranslation = translation
            }
            .onChanged { _ in
                isGripperPressed = true
            }
            .onEnded { value in
                let requestedOffset = Self.translatedOffset(toolbarOffset, value.translation)
                toolbarOffset = Self.clampedOffset(
                    requestedOffset,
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
                    action: buttonAction {}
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
        .frame(width: 78, height: 88)
        .padding(.leading, 2)
        .padding(.trailing, 4)
        .frame(width: 84, height: ToolbarLayout.sectionHeight)
        // Deliberately no section background: only GripperView owns the gray
        // hover/press state, so Undo and Redo cannot inherit it.
    }

    private func mainToolsSection() -> some View {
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
                    action: buttonAction(selection: true) {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) {
                            selectedMainTool = tool
                        }
                    }
                )
            }
        }
        .frame(width: 180, height: 88)
        .padding(4)
        .frame(width: 188, height: ToolbarLayout.sectionHeight)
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
                    action: buttonAction(selection: true) {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) {
                            selectedSubtool = tool
                        }
                    }
                )
            }
        }
        .frame(width: 180, height: 88)
        .padding(4)
        .frame(width: 188, height: ToolbarLayout.sectionHeight)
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
                    content: LineWidthGlyph(lineWidth: width.lineWidth),
                    accessibilityLabel: width.rawValue,
                    isSelected: selectedLineWidth == width,
                    selectionStyle: .neutral,
                    selectionNamespace: selectionNamespace,
                    selectionID: "width-selection",
                    action: buttonAction(selection: true) {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selectedLineWidth = width
                        }
                    }
                )
            }
        }
        .frame(width: 88, height: 88)
        .padding(4)
        .frame(width: 96, height: ToolbarLayout.sectionHeight)
    }

    private func colorsSection() -> some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(ToolbarLayout.colorButtonSize), spacing: ToolbarLayout.spacing),
                count: 4
            ),
            spacing: ToolbarLayout.spacing
        ) {
            ForEach(ToolbarColorOption.allCases, id: \.self) { option in
                ColorButton(
                    option: option,
                    isSelected: selectedColor == option,
                    action: buttonAction(selection: true) {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.65)) {
                            selectedColor = option
                        }
                    }
                )
            }
        }
        .frame(width: 164, height: 80)
        .padding(.horizontal, 4)
        .frame(width: 172, height: ToolbarLayout.sectionHeight)
    }

    private func buttonAction(selection: Bool = false, _ action: @escaping () -> Void) -> () -> Void {
        {
            action()
            if selection {
                haptics.selectionChanged()
            } else {
                haptics.buttonPressed()
            }
        }
    }

    private static func scale(for size: CGSize) -> CGFloat {
        let horizontalScale = max(1, size.width - 24) / ToolbarLayout.width
        let verticalScale = max(1, size.height - 24) / ToolbarLayout.height
        return min(1, min(horizontalScale, verticalScale))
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
        let inset = ToolbarLayout.buttonSize * 0.26
        let centerY = ToolbarLayout.buttonSize / 2
        return Path { path in
            path.move(to: CGPoint(x: inset, y: centerY))
            path.addLine(to: CGPoint(x: ToolbarLayout.buttonSize - inset, y: centerY))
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
        Button(action: action) {
            content
        }
        .buttonStyle(
            ToolbarButtonStyle(
                hovered: isHovered,
                selected: isSelected,
                enabled: isEnabled,
                selectionStyle: selectionStyle,
                selectionNamespace: selectionNamespace,
                selectionID: selectionID
            )
        )
        .frame(width: ToolbarLayout.buttonSize, height: ToolbarLayout.buttonSize)
        .disabled(!isEnabled)
        .onHover { isHovered = $0 }
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .toolbarNativeEffects()
    }
}

struct ToolbarButtonStyle: ButtonStyle {
    let hovered: Bool
    let selected: Bool
    let enabled: Bool
    let selectionStyle: ToolbarSelectionStyle
    let selectionNamespace: Namespace.ID?
    let selectionID: String?

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && enabled
        let usesNativeHover: Bool
        if #available(iOS 17.0, *) {
            usesNativeHover = true
        } else {
            usesNativeHover = false
        }
        let customHover = hovered && !usesNativeHover && enabled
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
            } else if customHover {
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
            } else if customHover {
                background = ToolbarColors.hovered
            } else {
                background = .clear
            }
        case .history:
            // History placeholders keep their existing behavior and never
            // inherit the gripper's gray background.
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

    var body: some View {
        Button(action: action) {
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
                    // Selection is only a thin white inner ring, never a larger
                    // dot or an additional dark outer ring.
                    Circle()
                        .stroke(Color.white, lineWidth: 1)
                        .frame(width: 20, height: 20)
                        .transition(.opacity)
                }
            }
        }
        .buttonStyle(ColorButtonStyle(hovered: isHovered, selected: isSelected))
        .frame(width: ToolbarLayout.colorButtonSize, height: ToolbarLayout.colorButtonSize)
        .onHover { isHovered = $0 }
        .accessibilityLabel(option.rawValue)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .toolbarNativeEffects()
    }
}

struct ColorButtonStyle: ButtonStyle {
    let hovered: Bool
    let selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        let usesNativeHover: Bool
        if #available(iOS 17.0, *) {
            usesNativeHover = true
        } else {
            usesNativeHover = false
        }
        let fallbackHover = hovered && !usesNativeHover
        let outerOpacity = configuration.isPressed
            ? 0.16
            : (fallbackHover ? 0.08 : 0)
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
        // No scale effect: selection and pressing never change color-dot size.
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

        return VStack(alignment: .leading, spacing: 4) {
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
            }
        }
        .frame(width: 32, height: 88, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(backgroundColor)
        )
        .contentShape(Rectangle())
        .onHover { onHoverChanged($0) }
        .accessibilityLabel("Werkzeugleiste verschieben")
        .accessibilityHint("Gedrückt halten und ziehen")
    }
}

extension View {
    /// SwiftUI hover events also serve Pencil-as-pointer input. Liquid Glass
    /// is gated for iOS 26; iOS 17–25 use the native hover effect and iOS 16
    /// retains the lightweight custom hover fallback.
    @ViewBuilder
    func toolbarNativeEffects() -> some View {
        if #available(iOS 26.0, *) {
            self
                .glassEffect(.regular.tint(.white).interactive(), in: Circle())
                .hoverEffect(.highlight)
        } else if #available(iOS 17.0, *) {
            self.hoverEffect(.highlight)
        } else {
            self
        }
    }

    /// A single container renders the button glass shapes together and lets
    /// them morph during selection transitions without per-button containers.
    @ViewBuilder
    func toolbarGlassContainer() -> some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 2) { self }
        } else {
            self
        }
    }
}
