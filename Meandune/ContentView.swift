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

        // Square at the system-bar edge, continuously rounded at the bottom.
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - radius))
        path.addArc(
            center: CGPoint(x: rect.maxX - radius, y: rect.maxY - radius),
            radius: radius,
            startAngle: .degrees(0),
            endAngle: .degrees(90),
            clockwise: false
        )
        path.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
        path.addArc(
            center: CGPoint(x: rect.minX + radius, y: rect.maxY - radius),
            radius: radius,
            startAngle: .degrees(90),
            endAngle: .degrees(180),
            clockwise: false
        )
        path.closeSubpath()
        return path
    }
}

struct AppTopBar: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            AppTopBarShape(cornerRadius: AppTopBarLayout.bottomCornerRadius)
                .fill(ToolbarColors.background(for: colorScheme))
            AppTopBarShape(cornerRadius: AppTopBarLayout.bottomCornerRadius)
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
    private var hasReportedInsets = false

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
        let insets = window?.safeAreaInsets ?? safeAreaInsets
        // A zero first layout pass is not necessarily the final safe area. Keep
        // the SwiftUI fallback until UIKit has a real value; once UIKit has
        // reported a value, zero is valid and must be forwarded as well.
        guard insets != .zero || hasReportedInsets else { return }
        hasReportedInsets = true
        onInsetsChanged?(insets)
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

final class ContentAreaState: ObservableObject {
    @Published var systemInsets: UIEdgeInsets?
    @Published var frameInWindow = CGRect.zero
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
    @Environment(\.safeAreaInsets) private var swiftUISafeAreaInsets: EdgeInsets
    @Environment(\.colorScheme) private var colorScheme

    private var environmentInsets: UIEdgeInsets {
        UIEdgeInsets(
            top: swiftUISafeAreaInsets.top,
            left: swiftUISafeAreaInsets.leading,
            bottom: swiftUISafeAreaInsets.bottom,
            right: swiftUISafeAreaInsets.trailing
        )
    }

    private var systemInsets: UIEdgeInsets {
        contentState.systemInsets ?? environmentInsets
    }

    var body: some View {
        GeometryReader { root in
            let size = root.size
            let insets = systemInsets
            let contentHeight = AppTopBarLayout.contentHeight(
                for: size.height,
                systemInsets: insets
            )

            VStack(spacing: 0) {
                Color.clear.frame(width: size.width, height: insets.top)
                AppTopBar()
                    .frame(width: size.width, height: AppTopBarLayout.height)
                ContentArea(state: contentState)
                    .frame(width: size.width, height: contentHeight)
                Color.clear.frame(width: size.width, height: insets.bottom)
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
        .onChange(of: swiftUISafeAreaInsets) { insets in
            contentState.systemInsets = UIEdgeInsets(
                top: insets.top,
                left: insets.leading,
                bottom: insets.bottom,
                right: insets.trailing
            )
        }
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
