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
        case .veryThin: return 1
        case .mediumThin: return 2.5
        case .mediumThick: return 4.5
        case .thick: return 7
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
}

enum ToolbarLayout {
    static let width: CGFloat = 688
    static let height: CGFloat = 104
    static let sectionHeight: CGFloat = 88
    static let buttonSize: CGFloat = 36
    static let colorButtonSize: CGFloat = 34
    static let spacing: CGFloat = 4
}

enum ToolbarColors {
    static let accent = Color(red: 0.78, green: 0.94, blue: 0.96)
    static let accentPressed = Color(red: 0.68, green: 0.88, blue: 0.91)
    static let accentForeground = Color(red: 0.04, green: 0.48, blue: 0.58)
    static let icon = Color(red: 0.25, green: 0.27, blue: 0.29)
    static let hovered = Color.gray.opacity(0.14)
    static let pressed = Color.gray.opacity(0.26)
    static let selectedNeutral = Color.gray.opacity(0.20)
    static let neutralPressed = Color.gray.opacity(0.32)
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

    var body: some View {
        GeometryReader { geometry in
            let scale = Self.scale(for: geometry.size)
            ZStack {
                toolbarContent(containerSize: geometry.size, scale: scale)
                    .scaleEffect(scale)
                    .offset(x: toolbarOffset.width, y: toolbarOffset.height)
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
            toolbarDivider()
            colorsSection()
        }
        .padding(8)
        .frame(width: ToolbarLayout.width, height: ToolbarLayout.height)
        .background(toolbarBackground)
    }

    private var toolbarBackground: some View {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(Color(red: 0.995, green: 0.995, blue: 0.99))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(Color.gray.opacity(0.28), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.12), radius: 12, x: 0, y: 6)
    }

    private func toolbarDivider() -> some View {
        Rectangle()
            .fill(Color.gray.opacity(0.25))
            .frame(width: 1, height: 64)
    }

    private func gripperSection(containerSize: CGSize, scale: CGFloat) -> some View {
        let backgroundColor: Color
        if isGripperPressed {
            backgroundColor = Color.gray.opacity(0.24)
        } else if isGripperHovered {
            backgroundColor = Color.gray.opacity(0.12)
        } else {
            backgroundColor = .clear
        }

        return HStack(spacing: ToolbarLayout.spacing) {
            GripperView(
                isPressed: isGripperPressed,
                onPressedChanged: { isGripperPressed = $0 },
                onDragStarted: { dragStartOffset = toolbarOffset },
                onDragChanged: { translation in
                    let requestedOffset = CGSize(
                        width: dragStartOffset.width + translation.width,
                        height: dragStartOffset.height + translation.height
                    )
                    toolbarOffset = Self.clampedOffset(
                        requestedOffset,
                        for: containerSize,
                        scale: scale
                    )
                }
            )
            VStack(spacing: ToolbarLayout.spacing) {
                ToolbarButton(
                    content: ToolbarAssetImage(name: "rueckgaengig"),
                    accessibilityLabel: "Rückgängig",
                    isSelected: false,
                    selectionStyle: .accent,
                    action: {}
                )
                ToolbarButton(
                    content: ToolbarAssetImage(name: "wiederholen"),
                    accessibilityLabel: "Vorgängig",
                    isSelected: false,
                    isEnabled: false,
                    selectionStyle: .accent,
                    action: {}
                )
            }
        }
        .frame(width: 72, height: 76)
        .padding(.horizontal, 6)
        .frame(width: 84, height: ToolbarLayout.sectionHeight)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(backgroundColor)
        )
        .onHover { isGripperHovered = $0 }
        .animation(.easeInOut(duration: 0.15), value: isGripperHovered)
        .animation(.easeInOut(duration: 0.12), value: isGripperPressed)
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
                    action: { selectedMainTool = tool }
                )
            }
        }
        .frame(width: 156, height: 76)
        .padding(6)
        .frame(width: 168, height: ToolbarLayout.sectionHeight)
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
                    action: { selectedSubtool = tool }
                )
            }
        }
        .frame(width: 156, height: 76)
        .padding(6)
        .frame(width: 168, height: ToolbarLayout.sectionHeight)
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
                    action: { selectedLineWidth = width }
                )
            }
        }
        .frame(width: 76, height: 76)
        .padding(6)
        .frame(width: 88, height: ToolbarLayout.sectionHeight)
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
                    action: { selectedColor = option }
                )
            }
        }
        .frame(width: 148, height: 72)
        .padding(.horizontal, 6)
        .frame(width: 160, height: ToolbarLayout.sectionHeight)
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
                .frame(width: 22, height: 22)
        } else {
            Image("platzhalter")
                .resizable()
                .renderingMode(.original)
                .frame(width: 22, height: 22)
        }
    }
}

struct LineWidthGlyph: View {
    let lineWidth: CGFloat

    var body: some View {
        Path { path in
            path.move(to: CGPoint(x: 6, y: 18))
            path.addLine(to: CGPoint(x: 30, y: 18))
        }
        .stroke(
            Color(red: 0.25, green: 0.27, blue: 0.29),
            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
        )
        .frame(width: 36, height: 36)
    }
}

enum ToolbarSelectionStyle {
    case accent
    case neutral
}

struct ToolbarButton<Content: View>: View {
    let content: Content
    let accessibilityLabel: String
    let isSelected: Bool
    let isEnabled: Bool
    let selectionStyle: ToolbarSelectionStyle
    let action: () -> Void

    @State private var isHovered = false

    init(
        content: Content,
        accessibilityLabel: String,
        isSelected: Bool,
        isEnabled: Bool = true,
        selectionStyle: ToolbarSelectionStyle = .accent,
        action: @escaping () -> Void
    ) {
        self.content = content
        self.accessibilityLabel = accessibilityLabel
        self.isSelected = isSelected
        self.isEnabled = isEnabled
        self.selectionStyle = selectionStyle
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
                selectionStyle: selectionStyle
            )
        )
        .frame(width: ToolbarLayout.buttonSize, height: ToolbarLayout.buttonSize)
        .disabled(!isEnabled)
        .onHover { isHovered = $0 }
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct ToolbarButtonStyle: ButtonStyle {
    let hovered: Bool
    let selected: Bool
    let enabled: Bool
    let selectionStyle: ToolbarSelectionStyle

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let background: Color
        let foreground: Color

        switch selectionStyle {
        case .accent:
            foreground = selected ? ToolbarColors.accentForeground : ToolbarColors.icon
            if selected {
                background = pressed ? ToolbarColors.accentPressed : ToolbarColors.accent
            } else if pressed {
                background = ToolbarColors.pressed
            } else if hovered {
                background = ToolbarColors.hovered
            } else {
                background = .clear
            }
        case .neutral:
            foreground = ToolbarColors.icon
            if selected {
                background = pressed ? ToolbarColors.neutralPressed : ToolbarColors.selectedNeutral
            } else if pressed {
                background = ToolbarColors.pressed
            } else if hovered {
                background = ToolbarColors.hovered
            } else {
                background = .clear
            }
        }

        return configuration.label
            .frame(width: ToolbarLayout.buttonSize, height: ToolbarLayout.buttonSize)
            .background(Circle().fill(background))
            .foregroundColor(foreground)
            .opacity(enabled ? 1 : 0.35)
            .scaleEffect(pressed ? 0.92 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.55), value: pressed)
            .animation(.easeOut(duration: 0.15), value: hovered)
            .animation(.easeInOut(duration: 0.15), value: selected)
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
                if isSelected {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 28, height: 28)
                }
                Circle()
                    .fill(option.uiColor)
                    .frame(width: 22, height: 22)
                if isSelected {
                    Circle()
                        .stroke(Color.black.opacity(0.85), lineWidth: 1)
                        .frame(width: 31, height: 31)
                }
            }
        }
        .buttonStyle(ColorButtonStyle(hovered: isHovered, selected: isSelected))
        .frame(width: ToolbarLayout.colorButtonSize, height: ToolbarLayout.colorButtonSize)
        .onHover { isHovered = $0 }
        .accessibilityLabel(option.rawValue)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct ColorButtonStyle: ButtonStyle {
    let hovered: Bool
    let selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        let outerOpacity = configuration.isPressed ? 0.32 : (hovered ? 0.16 : 0)
        return ZStack {
            Circle()
                .fill(Color.gray.opacity(outerOpacity))
                .frame(width: 34, height: 34)
            configuration.label
        }
        .frame(width: 34, height: 34)
        .scaleEffect(configuration.isPressed ? 1.18 : 1)
        .animation(.spring(response: 0.28, dampingFraction: 0.42), value: configuration.isPressed)
        .animation(.easeOut(duration: 0.15), value: hovered)
        .animation(.easeInOut(duration: 0.15), value: selected)
    }
}

struct GripperView: View {
    let isPressed: Bool
    let onPressedChanged: (Bool) -> Void
    let onDragStarted: () -> Void
    let onDragChanged: (CGSize) -> Void

    @State private var dragging = false

    var body: some View {
        VStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: 4) {
                    ForEach(0..<2, id: \.self) { _ in
                        Circle()
                            .fill(isPressed ? Color.gray.opacity(0.75) : Color.gray.opacity(0.50))
                            .frame(width: 3, height: 3)
                    }
                }
            }
        }
        .frame(width: 32, height: 76)
        .contentShape(Rectangle())
        .accessibilityLabel("Werkzeugleiste verschieben")
        .accessibilityHint("Gedrückt halten und ziehen")
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    if !dragging {
                        dragging = true
                        onDragStarted()
                    }
                    onPressedChanged(true)
                    onDragChanged(value.translation)
                }
                .onEnded { _ in
                    dragging = false
                    onPressedChanged(false)
                }
        )
    }
}
