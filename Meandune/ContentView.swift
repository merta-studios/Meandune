import SwiftUI
import UIKit

// The top bar is deliberately decorative for now. Keeping its geometry in one
// place makes the content area below it the single source of truth for every
// floating control and overlay.
enum AppTopBarLayout {
    static let height: CGFloat = 48
    static let bottomCornerRadius: CGFloat = 20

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
        let radius = min(cornerRadius, rect.width / 2, rect.height / 2)
        guard radius > 0 else { return Path(rect) }

        // Inverted bottom corners: the center of the bottom edge sits above
        // the side edges, and each quadratic curve bows down into its side.
        // This is the concave "Hohlkehle" from the design reference, not a
        // conventional convex pill/capsule corner.
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - radius, y: rect.maxY - radius),
            control: CGPoint(x: rect.maxX, y: rect.maxY - radius)
        )
        path.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY - radius))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY),
            control: CGPoint(x: rect.minX, y: rect.maxY - radius)
        )
        path.closeSubpath()
        return path
    }
}

/// Open outline used instead of stroking the complete top-bar shape. It has no
/// top edge and no vertical side edges, only the two concave corners and the
/// bottom edge requested by the design.
struct AppTopBarBottomOutlineShape: Shape {
    let cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let radius = min(cornerRadius, rect.width / 2, rect.height / 2)
        guard radius > 0 else {
            var line = Path()
            line.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            line.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            return line
        }
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + radius, y: rect.maxY - radius),
            control: CGPoint(x: rect.minX, y: rect.maxY - radius)
        )
        path.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.maxY - radius))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY),
            control: CGPoint(x: rect.maxX, y: rect.maxY - radius)
        )
        return path
    }
}

struct AppTopBar: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            AppTopBarShape(cornerRadius: AppTopBarLayout.bottomCornerRadius)
                .fill(ToolbarColors.background(for: colorScheme))
            AppTopBarBottomOutlineShape(cornerRadius: AppTopBarLayout.bottomCornerRadius)
                .stroke(ToolbarColors.border(for: colorScheme), lineWidth: 1.25)
                .padding(ToolbarLayout.borderInset)
        }
        .shadow(
            color: colorScheme == .dark
                ? Color.black.opacity(0.28)
                : Color.black.opacity(0.06),
            radius: 7,
            x: 0,
            y: 3
        )
        .allowsHitTesting(false)
        .accessibilityHidden(true)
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

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color(.systemGroupedBackground)
                ToolbarView()
                FloatingWindowHost(contentState: state)
                PencilHoverOverlay(contentState: state)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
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
            let contentHeight = AppTopBarLayout.contentHeight(
                for: size.height,
                systemInsets: insets
            )

            ZStack(alignment: .topLeading) {
                VStack(spacing: 0) {
                    Color.clear.frame(width: size.width, height: insets.top)
                    AppTopBar()
                        .frame(width: size.width, height: AppTopBarLayout.height)
                    Color(.systemGroupedBackground)
                        .frame(width: size.width, height: contentHeight)
                    Color.clear.frame(width: size.width, height: insets.bottom)
                }
                .frame(width: size.width, height: size.height)
                .zIndex(1000)

                // The toolbar uses the complete window as its drag container,
                // so it can pass above the top bar instead of being clipped to
                // the content area below it.
                ToolbarView()
                    .frame(width: size.width, height: size.height)
                    .zIndex(2000)

                FloatingWindowHost(contentState: contentState)
                    .frame(width: size.width, height: size.height)
                    .zIndex(3000)
                PencilHoverOverlay(contentState: contentState)
                    .frame(width: size.width, height: size.height)
                    .zIndex(4000)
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
