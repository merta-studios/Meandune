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
                // 2.0pt (0.0.0.41): the 1.25pt rim read as too thin.
                .stroke(ToolbarColors.border(for: colorScheme), lineWidth: 2.0)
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
            // Button-row center (row height = dockingLineOffset = 36,
            // center = top padding + 18). Mapping corrected in 0.0.0.41
            // after ten versions of mode confusion: the user's
            // "unter der Systemleiste: perfekt" is FULL SCREEN
            // (center 42pt, restored in topBarTopPadding), and
            // "ueber der Systemleiste" is the FLOATING window.
            // Floating trajectory: center 10pt jammed at the top edge
            // ("viel zu hoch", pre-.41), center 28pt in .41 ("zu tief,
            // alle Buttons"). 0.0.0.42: padding 4 (center 22pt) —
            // raised 6pt from .41, still clear of the window edge.
            // Full screen: inset-capped 24 (center 42pt, perfect,
            // never touched again).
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
        // NOTE: no dismissal gesture here anymore (Agent4) — a
        // simultaneous DragGesture here also received descendant touches
        // and fired after button actions. The single dismissal net is
        // MultiTouchWindow.hitTest, which sees top-bar points too.
        .clipShape(AppTopBarShape(cornerRadius: AppTopBarLayout.bottomCornerRadius))
    }

    private var topBarTopPadding: CGFloat {
        // Floating window (detected geometrically by the caller):
        // padding 4, row center 22pt. Was 10/28pt in 0.0.0.41 — the
        // owner reported all buttons too deep there; 22pt splits the
        // correction between the .41 overshoot and the old jammed
        // position without touching the perfect full-screen state.
        if belowSystemBar { return 4 }
        // Full screen: the long-standing inset-capped allowance
        // (center 42pt) — repeatedly "perfekt"; the .39/.40 flat-40
        // lowering experiment (58pt) is reverted.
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

/// Improvised floating button (0.0.0.44): opens the Pencil shadow
/// settings (PencilShadowSettingsView from the PencilSpiegel22 packet)
/// in a mini-window anchored at the button itself. Same stable
/// identifier ("Extras") as the Extras toolbar button, so the two
/// toggle paths stay consistent.
struct PencilShadowSettingsFloatingButton: UIViewRepresentable {
    final class Coordinator: NSObject {
        @objc func tapped(_ sender: UIButton, forEvent event: UIEvent) {
            guard let window = sender.window else { return }
            let anchor = sender.convert(sender.bounds, to: window)
            let touch = event.allTouches?.first
            FloatingWindowManager.shared.present(
                FloatingWindowConfiguration(
                    identifier: MainTool.extras.rawValue,
                    title: "Pencil-Schatten",
                    size: CGSize(width: 340, height: 430),
                    direction: .generous,
                    dockSide: nil,
                    content: AnyView(PencilShadowSettingsView())
                ),
                anchorFrame: anchor,
                in: window,
                initiatingTouchPoint: touch?.location(in: window),
                initiatingTouchID: touch.map { ObjectIdentifier($0) }
            )
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIButton {
        let button = UIButton(type: .custom)
        button.setImage(
            UIImage(named: MainTool.extras.assetName)?.withRenderingMode(.alwaysTemplate),
            for: .normal
        )
        button.tintColor = .label
        button.backgroundColor = UIColor.secondarySystemBackground.withAlphaComponent(0.88)
        button.layer.cornerRadius = 26
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.separator.cgColor
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.18
        button.layer.shadowRadius = 6
        button.layer.shadowOffset = CGSize(width: 0, height: 2)
        button.accessibilityLabel = "Pencil-Schatten Einstellungen"
        button.addTarget(
            context.coordinator,
            action: #selector(Coordinator.tapped(_:forEvent:)),
            for: .touchUpInside
        )
        return button
    }

    func updateUIView(_ uiView: UIButton, context: Context) {}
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
                    // Top-bar strip stays uncovered (0.0.0.44): this
                    // full-window rectangle sits ABOVE AppTopBar in the
                    // root ZStack and swallowed its SwiftUI continuous
                    // hover (buttons looked dead on hover while their
                    // probe press feedback still worked). Insetting the
                    // hit rect below the docking line leaves the top
                    // strip to the top-bar buttons; canvas touches there
                    // are still covered by CanvasInteractionView.
                    .padding(.top, toolbarInsets.top)
                    // No dismissal gesture here anymore (Agent4): neither
                    // the container gesture (.34 open+close bug) nor a
                    // rectangle gesture is needed — the single net in
                    // MultiTouchWindow.hitTest sees every touch-begin in
                    // the window, including empty-canvas points.
                ToolbarView(systemInsets: toolbarInsets)
                    .zIndex(2000)
                FloatingWindowHost(contentState: state)
                    .zIndex(3000)
                PencilHoverOverlay(contentState: state)
                    .zIndex(4000)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // NO container-level continuous-hover Pencil feed here
            // anymore (Agent4): location-only poses with stale angles
            // alternated with the recognizers' full-angle poses and read
            // as jitter. Hover now comes solely from UIKit sources with
            // full pose data: the catcher recognizer on empty canvas,
            // the window/root recognizers over controls, the hitTest
            // hover feed, and the app/window sendEvent hover taps.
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
                // interaction. Fallback ONLY as a zero-origin rect sized
                // like this area: proxy.frame(in: .global) is screen
                // coordinates and poisoned every window-coordinate
                // consumer in floating windows (0.0.0.42). This area
                // fills the window at origin zero, so this is exact.
                if state.frameInWindow == .zero {
                    state.frameInWindow = CGRect(origin: .zero, size: proxy.size)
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
            // Full screen: the flat 40pt allowance (row center 58pt) —
            // the toolbar docking line must follow the taller bar.
            // Floating windows keep the established inset cap (perfect).
            let contentTop = (showsSystemWindowControls ? 10 : min(insets.top, 24))
                + AppTopBarLayout.dockingLineOffset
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
                        // Full screen uses the same flat 40pt allowance as
                        // the button padding so bar shape and row align.
                        height: (showsSystemWindowControls ? 10 : min(insets.top, 24))
                            + AppTopBarLayout.height
                    )
                    .zIndex(2000)
                ContentArea(state: contentState, toolbarInsets: toolbarInsets)
                    .frame(width: size.width, height: size.height)
                    .zIndex(3000)
                // Improvised Pencil-shadow settings button (0.0.0.44,
                // owner's explicit request): a small always-visible
                // round button in the bottom-trailing corner opens the
                // shadow settings mini-window in one tap. It is a real
                // UIButton so its frame is an exact present() anchor.
                PencilShadowSettingsFloatingButton()
                    .frame(width: 52, height: 52)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, 18)
                    .padding(.bottom, 18)
                    .zIndex(3500)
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
