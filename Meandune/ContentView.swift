import SwiftUI
import UIKit

// The top bar is deliberately decorative for now. Keeping its geometry in one
// place makes the content area below it the single source of truth for every
// floating control and overlay.
enum AppTopBarLayout {
    // The top bar grows downward beneath the iPadOS status bar. The existing
    // concave lower contour remains unchanged and controls stay side by side.
    static let height: CGFloat = 64
    static let bottomCornerRadius: CGFloat = 20
    /// The straight lower border between the two rounded corners. Docking
    /// measurements use this line rather than the corners' lowest points.
    static let dockingLineOffset: CGFloat = height - bottomCornerRadius

    static func visibleContentHeight(
        for windowHeight: CGFloat,
        systemInsets: UIEdgeInsets
    ) -> CGFloat {
        max(
            0,
            windowHeight - systemInsets.top - dockingLineOffset - systemInsets.bottom
        )
    }

    static func contentHeight(
        for windowHeight: CGFloat,
        systemInsets: UIEdgeInsets
    ) -> CGFloat {
        max(
            0,
            windowHeight - systemInsets.top - height - systemInsets.bottom
        )
    }
}

struct AppTopBarShape: Shape {
    let cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let radius = min(cornerRadius, min(rect.width / 2, rect.height))
        guard radius > 0 else { return Path(rect) }
        let bottom = rect.maxY
        let innerY = bottom - radius
        let k = 0.5522847498

        // Closed fill only. Its lower contour runs from the right side endpoint
        // up to the higher inner edge and back down to the left side endpoint.
        // The open border below uses the reverse, left-to-right segments.
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: bottom))
        path.addCurve(
            to: CGPoint(x: rect.maxX - radius, y: innerY),
            control1: CGPoint(x: rect.maxX, y: bottom - radius * k),
            control2: CGPoint(x: rect.maxX - radius + radius * k, y: innerY)
        )
        path.addLine(to: CGPoint(x: rect.minX + radius, y: innerY))
        path.addCurve(
            to: CGPoint(x: rect.minX, y: bottom),
            control1: CGPoint(x: rect.minX + radius - radius * k, y: innerY),
            control2: CGPoint(x: rect.minX, y: bottom - radius * k)
        )
        path.closeSubpath()
        return path
    }
}

/// Only the lower edge and its two inverted corners are stroked. There is no
/// closed rectangle stroke, so no gray rim appears on top, left or right.
struct AppTopBarBorderShape: Shape {
    let cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let radius = min(cornerRadius, min(rect.width / 2, rect.height))
        guard radius > 0 else { return Path() }
        let bottom = rect.maxY
        let innerY = bottom - radius
        let k = 0.5522847498
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: bottom))
        path.addCurve(
            to: CGPoint(x: rect.minX + radius, y: innerY),
            control1: CGPoint(x: rect.minX, y: bottom - radius * k),
            control2: CGPoint(x: rect.minX + radius - radius * k, y: innerY)
        )
        path.addLine(to: CGPoint(x: rect.maxX - radius, y: innerY))
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: bottom),
            control1: CGPoint(x: rect.maxX - radius + radius * k, y: innerY),
            control2: CGPoint(x: rect.maxX, y: bottom - radius * k)
        )
        // Deliberately do not closeSubpath: the side/top rims stay unstroked.
        return path
    }
}

struct AppTopBar: View {
    @Environment(\.colorScheme) private var colorScheme
    let systemInsets: UIEdgeInsets

    init(systemInsets: UIEdgeInsets = .zero) {
        self.systemInsets = systemInsets
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            AppTopBarShape(cornerRadius: AppTopBarLayout.bottomCornerRadius)
                .fill(ToolbarColors.background(for: colorScheme))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            AppTopBarBorderShape(cornerRadius: AppTopBarLayout.bottomCornerRadius)
                .stroke(ToolbarColors.border(for: colorScheme), lineWidth: 1.25)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    TopBarButton(label: "Zurück", assetName: "zurueck")
                    TopBarButton(label: "Seitenleiste", assetName: "seitenleiste")
                    TopBarButton(label: "Seite hinzufügen", assetName: "seite-hinzufuegen")
                    TopBarButton(label: "Teilen", assetName: "teilen")
                }
                Spacer(minLength: 0)
                // This group is listed from the right edge outwards in the
                // requested order, hence its reversed visual left-to-right order.
                HStack(spacing: 8) {
                    TopBarButton(label: "Nur lesen", assetName: "nur-lesen")
                    TopBarButton(label: "Suchen", assetName: "suchen")
                    TopBarButton(label: "KI Assistent", assetName: "ai-assistent")
                    TopBarButton(label: "Mehr", assetName: "mehr")
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 12)
            .padding(.top, systemInsets.top + 2)
        }
    }
}

struct TopBarButton: View {
    let label: String
    let assetName: String

    @State private var hovered = false
    @State private var pressed = false

    var body: some View {
        ToolbarButton(
            content: ToolbarAssetImage(name: assetName),
            accessibilityLabel: label,
            isSelected: false,
            isSelectionHighlighted: false,
            isInteractionHighlighted: pressed,
            isHovered: hovered,
            selectionStyle: .history,
            onHoverChanged: { hovering in
                withAnimation(.spring(response: 0.24, dampingFraction: 0.75)) {
                    hovered = hovering
                }
            },
            onPressedChanged: { isPressed in
                // Press feedback is immediate; only the toolbar's main tool
                // selection is allowed to slide on release.
                pressed = isPressed
            },
            action: {}
        )
    }
}

// UIKit reports the actual window insets, including changes caused by a
// resize, rotation, or a system bar appearing/disappearing. SwiftUI's environment
// value is used as an additional lower bound during the first layout pass.
final class SafeAreaInsetsProbeView: UIView {
    var onInsetsChanged: ((UIEdgeInsets) -> Void)?
    private var updateScheduled = false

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
        refresh()
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        refresh()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        refresh()
    }

    func refresh() {
        // UIKit calls this from layout and safe-area callbacks. Publishing the
        // result synchronously would mutate SwiftUI state during a view update.
        // Coalesce the callbacks and deliver the latest value on the next turn.
        guard !updateScheduled else { return }
        updateScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.updateScheduled = false
            // Forward every actual value, including zero. UIKit can report zero
            // early and a nonzero value after resize/rotation; the latest value
            // remains authoritative.
            self.onInsetsChanged?(self.window?.safeAreaInsets ?? self.safeAreaInsets)
        }
    }
}

struct SafeAreaInsetsObserver: UIViewRepresentable {
    let onInsetsChanged: (UIEdgeInsets) -> Void

    func makeUIView(context: Context) -> SafeAreaInsetsProbeView {
        let view = SafeAreaInsetsProbeView()
        view.onInsetsChanged = onInsetsChanged
        return view
    }

    func updateUIView(_ view: SafeAreaInsetsProbeView, context: Context) {
        view.onInsetsChanged = onInsetsChanged
        view.refresh()
    }

    static func dismantleUIView(_ view: SafeAreaInsetsProbeView, coordinator: Coordinator) {
        view.onInsetsChanged = nil
    }
}

// A UIKit probe avoids guessing whether SwiftUI's .global coordinate space is
// the window or the screen. All floating geometry uses this exact window frame.
final class ContentFrameProbeView: UIView {
    var onFrameChanged: ((CGRect) -> Void)?
    private var updateScheduled = false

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
        refresh()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        refresh()
    }

    func refresh() {
        guard window != nil, !updateScheduled else { return }
        updateScheduled = true
        // Never publish a new frame from updateUIView/layoutSubviews itself.
        // The asynchronous callback reads the latest window and bounds instead.
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.updateScheduled = false
            guard let window = self.window else { return }
            self.onFrameChanged?(self.convert(self.bounds, to: window))
        }
    }
}

struct ContentFrameObserver: UIViewRepresentable {
    let onFrameChanged: (CGRect) -> Void

    func makeUIView(context: Context) -> ContentFrameProbeView {
        let view = ContentFrameProbeView()
        view.onFrameChanged = onFrameChanged
        return view
    }

    func updateUIView(_ view: ContentFrameProbeView, context: Context) {
        view.onFrameChanged = onFrameChanged
        view.refresh()
    }

    static func dismantleUIView(_ view: ContentFrameProbeView, coordinator: Coordinator) {
        view.onFrameChanged = nil
    }
}

private func meanduneCurrentWindowSafeAreaInsets() -> UIEdgeInsets {
    for scene in UIApplication.shared.connectedScenes {
        guard let windowScene = scene as? UIWindowScene else { continue }
        let window = windowScene.windows.first(where: { $0.isKeyWindow })
            ?? windowScene.windows.first
        if let window {
            return window.safeAreaInsets
        }
    }
    return .zero
}

final class ContentAreaState: ObservableObject {
    @Published var systemInsets: UIEdgeInsets?
    @Published var frameInWindow = CGRect.zero

    init() {
        // This is only an initial fallback. SafeAreaInsetsProbeView subsequently
        // supplies the actual window value and every later resize update.
        systemInsets = meanduneCurrentWindowSafeAreaInsets()
    }
}

struct ContentArea: View {
    @ObservedObject var state: ContentAreaState
    let toolbarInsets: UIEdgeInsets

    init(state: ContentAreaState, toolbarInsets: UIEdgeInsets = .zero) {
        self.state = state
        self.toolbarInsets = toolbarInsets
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color.clear
                    .allowsHitTesting(false)
                ToolbarView(systemInsets: toolbarInsets)
                    .zIndex(2000)
                FloatingWindowHost(contentState: state)
                    .zIndex(3000)
                PencilHoverOverlay(contentState: state)
                    .zIndex(4000)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // The host is full-window now. Clipping is left to the root window,
            // so floating controls can pass above a sidebar or the top bar.
            .background(
                ContentFrameObserver { frame in
                    if state.frameInWindow != frame {
                        state.frameInWindow = frame
                    }
                }
                .allowsHitTesting(false)
            )
            .onAppear {
                // The UIKit probe normally supplies this before the first
                // interaction. This fallback also covers preview hosts, but
                // must not publish state from inside the appear/update cycle.
                let frame = proxy.frame(in: .global)
                DispatchQueue.main.async {
                    if state.frameInWindow == .zero {
                        state.frameInWindow = frame
                    }
                }
            }
        }
    }
}

struct ContentView: View {
    @StateObject private var contentState = ContentAreaState()
    @Environment(\.colorScheme) private var colorScheme

    private var systemInsets: UIEdgeInsets {
        contentState.systemInsets ?? .zero
    }

    var body: some View {
        GeometryReader { root in
            let size = root.size
            let insets = systemInsets
            let contentTop = insets.top + AppTopBarLayout.dockingLineOffset
            // The floating host uses the full window. The top inset preserves
            // the existing content-area docking geometry while allowing the
            // toolbar and Pencil overlay to travel over other app layers.
            let toolbarInsets = UIEdgeInsets(
                top: contentTop,
                left: insets.left,
                bottom: insets.bottom,
                right: insets.right
            )

            ZStack(alignment: .topLeading) {
                // One continuous canvas background covers the safe area too.
                // There is deliberately no separate bottom safe-area color or
                // bar layer that could read as a gray/white strip over the app.
                Color(.systemGroupedBackground)
                    .frame(width: size.width, height: size.height)
                    .allowsHitTesting(false)
                    .zIndex(0)
                AppTopBar(systemInsets: insets)
                    .frame(
                        width: size.width,
                        height: insets.top + AppTopBarLayout.height
                    )
                    .zIndex(2000)
                ContentArea(state: contentState, toolbarInsets: toolbarInsets)
                    .frame(width: size.width, height: size.height)
                    .zIndex(3000)
            }
            .frame(width: size.width, height: size.height)
            .background(
                SafeAreaInsetsObserver { insets in
                    if contentState.systemInsets != Optional(insets) {
                        contentState.systemInsets = insets
                    }
                }
                .allowsHitTesting(false)
            )
            .clipped()
            .ignoresSafeArea()
        }
        .ignoresSafeArea()
        .font(AppTypography.font())
        .accessibilityLabel("Meandune")
        .environment(\.colorScheme, colorScheme)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
