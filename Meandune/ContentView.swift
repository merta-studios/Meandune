import SwiftUI
import UIKit

// The top bar is deliberately decorative for now. Keeping its geometry in one
// place makes the content area below it the single source of truth for every
// floating control and overlay.
enum AppTopBarLayout {
    // The top bar grows downward beneath the iPadOS status bar. The existing
    // concave lower contour remains unchanged and controls stay side by side.
    static let height: CGFloat = 56 /* centered row: brand + actions share this zone */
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
    /// Extra leading space reserved for the system traffic-light buttons
    /// in multitasking windows (zero in full screen).
    let systemControlsLeadingInset: CGFloat
    /// True when the window does not span the full screen (floating /
    /// below the system bar) — detected geometrically, NOT via insets:
    /// the floating window still reports a top inset of 24, so the
    /// allowance-based raise branch never fired in that mode (ten
    /// versions of "unchanged"). Geometry cannot lie here.
    let belowSystemBar: Bool

    init(
        systemInsets: UIEdgeInsets = .zero,
        systemControlsLeadingInset: CGFloat = 0,
        belowSystemBar: Bool = false
    ) {
        self.systemInsets = systemInsets
        self.systemControlsLeadingInset = systemControlsLeadingInset
        self.belowSystemBar = belowSystemBar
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
            // Buttons are centered in the band between the status-bar
            // allowance's bottom edge and the straight docking line:
            // - App below the system bar (floating window, allowance 0):
            //   center 16pt from the top (tiny bit higher than before).
            // - App spanning the system bar (allowance 24): center 42pt,
            //   unchanged/perfect.
            // Centering in the full frame instead put glyphs a constant
            // 10pt too low (the concave corners); centering from the
            // frame top under the status bar put them 12pt too high.
            .frame(
                maxWidth: .infinity,
                minHeight: AppTopBarLayout.dockingLineOffset,
                idealHeight: AppTopBarLayout.dockingLineOffset,
                maxHeight: AppTopBarLayout.dockingLineOffset
            )
            .padding(.top, topBarTopPadding)
            .padding(.leading, 12 + systemControlsLeadingInset)
            .padding(.trailing, 12)
        }
        // Clip descendants (press/hover effects) to the bar's own contour
        // so click feedback can never paint over the bar's rims/corners.
        .clipShape(AppTopBarShape(cornerRadius: AppTopBarLayout.bottomCornerRadius))
        // Any touch beginning on the top bar (also between buttons) closes
        // an open mini-window, matching the canvas net in ContentArea.
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    FloatingWindowManager.shared.handleTouch(at: value.location)
                }
        )
    }

    private var topBarTopPadding: CGFloat {
        // Below the system bar (floating window, detected geometrically
        // by the caller): row center 12pt from the window top — clearly
        // higher than the allowance positioning, glyphs still inside.
        if belowSystemBar { return -6 }
        // On/under the system bar: the established allowance, untouched
        // (perfect). The insets-only fallback keeps the old raise for
        // any geometry the caller misclassifies.
        let allowance = min(systemInsets.top, 24)
        return allowance > 0 ? allowance : -12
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
                withAnimation(.easeOut(duration: 0.12)) {
                    hovered = hovering
                }
            },
            onPressedChanged: { isPressed in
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
        // Forward every actual value, including zero. UIKit can report zero in
        // an early layout pass and a nonzero value a moment later; the latest
        // callback is the authoritative one after resize/rotation as well.
        onInsetsChanged?(window?.safeAreaInsets ?? safeAreaInsets)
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
        guard let window else { return }
        onFrameChanged?(convert(bounds, to: window))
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
                // Canvas backdrop (renders nothing). The dismissal
                // gesture and hover tracking live on the ZStack
                // CONTAINER below instead of this Rectangle: SwiftUI
                // hit-testing kept returning nil over the empty canvas
                // even with a contentShape'd Rectangle child (sixteen
                // versions of evidence), while container-level
                // continuous hover plus a container contentShape are
                // the documented workaround that reliably covers the
                // whole area. Descendants (toolbar, bubble) still win
                // their own touches where they are hittable.
                Rectangle()
                    .fill(Color.clear)
                    .contentShape(Rectangle())
                    // Touch net on the canvas rectangle itself: only
                    // touches that miss every control land here, so it
                    // can never fire for the tap that opens a window
                    // (the .34 container-gesture instant-close bug).
                    // The UIKit nets cover the same points redundantly.
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                FloatingWindowManager.shared.handleTouch(at: value.location)
                            }
                    )
                ToolbarView(systemInsets: toolbarInsets)
                    .zIndex(2000)
                FloatingWindowHost(contentState: state)
                    .zIndex(3000)
                PencilHoverOverlay(contentState: state)
                    .zIndex(4000)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Container-level hover (see the Rectangle note): tracks
            // the Pencil over the bare canvas. Coordinates are this
            // container's local space, whose origin sits at the window
            // origin. NOTE: no simultaneous DragGesture here — a
            // container gesture also receives descendant touches and
            // fired after the anchor button's action on touch-up,
            // instantly closing the window it had just opened (the
            // .34 open+close bug). Touch dismissal runs through the
            // UIKit nets (window hitTest/sendEvent, app tap, catcher),
            // which all fire at touch-down before any button action.
            .toolbarContinuousHover { phase in
                switch phase {
                case .active(let location):
                    PencilHoverOverlayState.shared.showHoverLocation(location)
                case .ended:
                    PencilHoverOverlayState.shared.swiftUILocationEnded()
                }
            }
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
                // interaction. This fallback also covers preview hosts.
                if state.frameInWindow == .zero {
                    state.frameInWindow = proxy.frame(in: .global)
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
            // In a multitasking window that is smaller than the screen,
            // iPadOS draws its traffic-light window controls (red/yellow/
            // green) at the window's top-left corner. The bar must shift
            // its left buttons right so they never hide underneath.
            let showsSystemWindowControls = size.width < UIScreen.main.bounds.width - 0.5
                || size.height < UIScreen.main.bounds.height - 0.5
            let contentTop = min(insets.top, 24) + AppTopBarLayout.dockingLineOffset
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
                AppTopBar(
                    systemInsets: insets,
                    systemControlsLeadingInset: showsSystemWindowControls ? 48 : 0,
                    belowSystemBar: showsSystemWindowControls
                )
                    .frame(
                        width: size.width,
                        // Cap the status-bar allowance: a floating window
                        // below the system bar can report a much larger
                        // top inset for its chrome, which would otherwise
                        // stretch the bar and push the buttons too low.
                        height: min(insets.top, 24) + AppTopBarLayout.height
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
