import SwiftUI
import UIKit

enum FloatingWindowDirection {
    case top
    case bottom
    case leading
    case trailing
    // Button windows choose the side with more room while retaining a tall,
    // useful content area.
    case generous
}

enum FloatingWindowTailDirection {
    case top
    case bottom
    case leading
    case trailing
}

struct FloatingWindowConfiguration {
    let id = UUID()
    // The identifier is stable across presentations; id is only used to
    // restart the opening animation for a genuinely new window.
    let identifier: String
    let title: String
    let size: CGSize
    let direction: FloatingWindowDirection
    let content: AnyView?

    static let standardWidth: CGFloat = 320
    static let defaultSize = CGSize(width: standardWidth, height: 240)

    init(
        identifier: String? = nil,
        title: String,
        size: CGSize = defaultSize,
        direction: FloatingWindowDirection = .generous,
        content: AnyView? = nil
    ) {
        self.identifier = identifier ?? title
        self.title = title
        self.size = size
        self.direction = direction
        self.content = content
    }
}

// One app-wide owner guarantees that presenting another item replaces the
// current mini-window instead of stacking windows. Presenting the same stable
// identifier again toggles it closed.
final class FloatingWindowManager: ObservableObject {
    static let shared = FloatingWindowManager()

    @Published private(set) var configuration: FloatingWindowConfiguration?
    @Published private(set) var anchorFrame = CGRect.zero
    @Published private(set) var visibleFrame = CGRect.zero

    private weak var window: UIWindow?

    private init() {}

    var isVisible: Bool {
        configuration != nil
    }

    func present(
        _ configuration: FloatingWindowConfiguration,
        anchorFrame: CGRect,
        in window: UIWindow
    ) {
        if let current = self.configuration,
           current.identifier == configuration.identifier,
           self.window === window {
            dismiss()
            return
        }
        if self.window !== window {
            visibleFrame = .zero
        }
        self.configuration = configuration
        self.anchorFrame = anchorFrame
        self.window = window
    }

    func updateVisibleFrame(_ frame: CGRect) {
        guard frame.width > 0, frame.height > 0, visibleFrame != frame else { return }
        visibleFrame = frame
    }

    // Outside dismissal is deliberately immediate. In particular, do not
    // animate this path: Pencil and finger outside clicks must feel identical.
    func dismiss() {
        configuration = nil
        anchorFrame = .zero
        visibleFrame = .zero
        window = nil
    }

    private var containerFrame: CGRect {
        if visibleFrame.width > 0, visibleFrame.height > 0 {
            return visibleFrame
        }
        return window?.bounds ?? .zero
    }

    private func localAnchor() -> CGRect {
        let container = containerFrame
        return anchorFrame.offsetBy(dx: -container.minX, dy: -container.minY)
    }

    private func localPoint(_ point: CGPoint) -> CGPoint {
        let container = containerFrame
        return CGPoint(x: point.x - container.minX, y: point.y - container.minY)
    }

    private func currentFrame() -> CGRect {
        guard let configuration else { return .zero }
        return FloatingWindowGeometry.frame(
            for: configuration,
            anchor: localAnchor(),
            container: containerFrame.size
        )
    }

    @discardableResult
    func handleTouch(at point: CGPoint, in window: UIWindow) -> Bool {
        guard configuration != nil, self.window === window else { return false }
        let point = localPoint(point)
        let frame = currentFrame()
        if frame.contains(point) { return true }

        // Do not dismiss on the began event when the user is about to toggle
        // the window through its own toolbar button. The button action performs
        // the actual toggle after this event has been routed.
        let anchor = localAnchor().insetBy(dx: -4, dy: -4)
        if anchor.contains(point) { return true }

        dismiss()
        return false
    }

    func contains(_ point: CGPoint, in window: UIWindow) -> Bool {
        guard configuration != nil, self.window === window else { return false }
        return currentFrame().contains(localPoint(point))
    }
}

enum FloatingWindowGeometry {
    static let gap: CGFloat = 10
    static let margin: CGFloat = 8

    static func frame(
        for configuration: FloatingWindowConfiguration,
        anchor: CGRect,
        container: CGSize
    ) -> CGRect {
        let horizontalMargin = min(margin, container.width / 2)
        let verticalMargin = min(margin, container.height / 2)
        let maxWidth = max(0, container.width - (2 * horizontalMargin))
        let maxHeight = max(0, container.height - (2 * verticalMargin))
        let size = CGSize(
            width: min(configuration.size.width, maxWidth),
            height: min(configuration.size.height, maxHeight)
        )
        let direction = resolvedDirection(
            configuration.direction,
            anchor: anchor,
            size: size,
            container: container
        )

        var x = anchor.midX - size.width / 2
        var y = anchor.midY - size.height / 2
        switch direction {
        case .top:
            y = anchor.minY - gap - size.height
        case .bottom:
            y = anchor.maxY + gap
        case .leading:
            x = anchor.minX - gap - size.width
            y = anchor.midY - size.height / 2
        case .trailing:
            x = anchor.maxX + gap
            y = anchor.midY - size.height / 2
        case .generous:
            break
        }

        x = clamp(
            x,
            lower: horizontalMargin,
            upper: max(horizontalMargin, container.width - horizontalMargin - size.width)
        )
        y = clamp(
            y,
            lower: verticalMargin,
            upper: max(verticalMargin, container.height - verticalMargin - size.height)
        )
        return CGRect(origin: CGPoint(x: x, y: y), size: size)
    }

    static func tailDirection(
        for frame: CGRect,
        anchor: CGRect
    ) -> FloatingWindowTailDirection {
        if frame.maxY < anchor.minY { return .bottom }
        if frame.minY > anchor.maxY { return .top }
        if frame.maxX < anchor.minX { return .trailing }
        if frame.minX > anchor.maxX { return .leading }
        let distances = [
            (FloatingWindowTailDirection.top, abs(frame.minY - anchor.minY)),
            (FloatingWindowTailDirection.bottom, abs(frame.maxY - anchor.maxY)),
            (FloatingWindowTailDirection.leading, abs(frame.minX - anchor.minX)),
            (FloatingWindowTailDirection.trailing, abs(frame.maxX - anchor.maxX))
        ]
        if let nearest = distances.min(by: { $0.1 < $1.1 }) {
            return nearest.0
        }
        return .bottom
    }

    private static func resolvedDirection(
        _ requested: FloatingWindowDirection,
        anchor: CGRect,
        size: CGSize,
        container: CGSize
    ) -> FloatingWindowDirection {
        guard case .generous = requested else { return requested }
        let above = anchor.minY - gap - margin
        let below = container.height - anchor.maxY - gap - margin
        if below >= size.height || below >= above { return .bottom }
        return .top
    }

    private static func clamp(_ value: CGFloat, lower: CGFloat, upper: CGFloat) -> CGFloat {
        min(max(value, lower), upper)
    }
}

struct FloatingWindowHost: View {
    @ObservedObject var contentState: ContentAreaState
    @ObservedObject private var manager: FloatingWindowManager

    init(contentState: ContentAreaState) {
        self.contentState = contentState
        self.manager = .shared
    }

    var body: some View {
        GeometryReader { proxy in
            if let configuration = manager.configuration {
                let visibleFrame = contentState.frameInWindow == .zero
                    ? proxy.frame(in: .global)
                    : contentState.frameInWindow
                let anchor = manager.anchorFrame.offsetBy(
                    dx: -visibleFrame.minX,
                    dy: -visibleFrame.minY
                )
                let frame = FloatingWindowGeometry.frame(
                    for: configuration,
                    anchor: anchor,
                    container: proxy.size
                )
                FloatingWindow(
                    configuration: configuration,
                    frame: frame,
                    anchorFrame: anchor
                )
                .position(x: frame.midX, y: frame.midY)
                .id(configuration.id)
                .zIndex(3000)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .zIndex(3000)
        .background(
            ContentFrameObserver { frame in
                if contentState.frameInWindow != frame {
                    contentState.frameInWindow = frame
                }
                manager.updateVisibleFrame(frame)
            }
            .allowsHitTesting(false)
        )
        .onAppear {
            manager.updateVisibleFrame(contentState.frameInWindow)
        }
        .onChange(of: contentState.frameInWindow) { frame in
            manager.updateVisibleFrame(frame)
        }
    }
}

struct FloatingWindow: View {
    let configuration: FloatingWindowConfiguration
    let frame: CGRect
    let anchorFrame: CGRect

    @Environment(\.colorScheme) private var colorScheme
    @State private var appeared = false

    private var tailDirection: FloatingWindowTailDirection {
        FloatingWindowGeometry.tailDirection(for: frame, anchor: anchorFrame)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(bubbleBackground)
                .frame(width: frame.width, height: frame.height)
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(bubbleBorder, lineWidth: 1)
                .frame(width: frame.width, height: frame.height)

            // Draw the tail after the bubble so its fill covers the bubble rim
            // at the attachment point. Only its two outer sides are stroked.
            FloatingWindowTail(direction: tailDirection)
                .fill(bubbleBackground)
                .frame(width: 18, height: 12)
                .offset(tailOrigin)
            FloatingWindowTailOutline(direction: tailDirection)
                .stroke(bubbleBorder, lineWidth: 1)
                .frame(width: 18, height: 12)
                .offset(tailOrigin)
        }
        .frame(width: frame.width, height: frame.height)
        .shadow(
            color: colorScheme == .dark
                ? Color.black.opacity(0.35)
                : Color.black.opacity(0.14),
            radius: 12,
            x: 0,
            y: 5
        )
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(alignment: .top) {
            VStack(spacing: 0) {
                Text(configuration.title)
                    .font(AppTypography.font(size: 16, emphasized: true))
                    .foregroundStyle(ToolbarColors.icon(for: colorScheme))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 18)
                if let content = configuration.content {
                    content
                        .padding(12)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                } else {
                    Spacer(minLength: 0)
                }
            }
            .frame(width: frame.width, height: frame.height)
            .padding(.bottom, 8)
        }
        .scaleEffect(appeared ? 1 : 0.88, anchor: animationAnchor)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                appeared = true
            }
        }
        .accessibilityLabel(configuration.title)
    }

    private var bubbleBackground: Color {
        colorScheme == .dark
            ? Color(red: 0.16, green: 0.17, blue: 0.19)
            : Color(red: 0.995, green: 0.995, blue: 0.99)
    }

    private var bubbleBorder: Color {
        colorScheme == .dark
            ? Color.gray.opacity(0.65)
            : Color.gray.opacity(0.48)
    }

    private var tailOrigin: CGSize {
        let anchorX = anchorFrame.midX - frame.minX
        let anchorY = anchorFrame.midY - frame.minY
        switch tailDirection {
        case .top, .bottom:
            let x = clamp(
                anchorX - 9,
                lower: 8,
                upper: max(8, frame.width - 26)
            )
            return CGSize(width: x, height: tailDirection == .top ? -10 : frame.height - 2)
        case .leading, .trailing:
            let y = clamp(
                anchorY - 6,
                lower: 8,
                upper: max(8, frame.height - 20)
            )
            return CGSize(width: tailDirection == .leading ? -10 : frame.width - 8, height: y)
        }
    }

    private var animationAnchor: UnitPoint {
        let tailCenterX = tailOrigin.width + 9
        let tailCenterY = tailOrigin.height + 6
        switch tailDirection {
        case .top:
            return UnitPoint(x: normalized(tailCenterX, total: frame.width), y: 0)
        case .bottom:
            return UnitPoint(x: normalized(tailCenterX, total: frame.width), y: 1)
        case .leading:
            return UnitPoint(x: 0, y: normalized(tailCenterY, total: frame.height))
        case .trailing:
            return UnitPoint(x: 1, y: normalized(tailCenterY, total: frame.height))
        }
    }

    private func normalized(_ value: CGFloat, total: CGFloat) -> CGFloat {
        guard total > 0 else { return 0.5 }
        return clamp(value / total, lower: 0, upper: 1)
    }

    private func clamp(_ value: CGFloat, lower: CGFloat, upper: CGFloat) -> CGFloat {
        min(max(value, lower), upper)
    }
}

private func floatingTailPoints(
    direction: FloatingWindowTailDirection,
    in rect: CGRect
) -> (CGPoint, CGPoint, CGPoint) {
    switch direction {
    case .top:
        return (
            CGPoint(x: rect.minX, y: rect.maxY),
            CGPoint(x: rect.midX, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.maxY)
        )
    case .bottom:
        return (
            CGPoint(x: rect.minX, y: rect.minY),
            CGPoint(x: rect.midX, y: rect.maxY),
            CGPoint(x: rect.maxX, y: rect.minY)
        )
    case .leading:
        return (
            CGPoint(x: rect.maxX, y: rect.minY),
            CGPoint(x: rect.minX, y: rect.midY),
            CGPoint(x: rect.maxX, y: rect.maxY)
        )
    case .trailing:
        return (
            CGPoint(x: rect.minX, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.midY),
            CGPoint(x: rect.minX, y: rect.maxY)
        )
    }
}

struct FloatingWindowTail: Shape {
    let direction: FloatingWindowTailDirection

    func path(in rect: CGRect) -> Path {
        let points = floatingTailPoints(direction: direction, in: rect)
        var path = Path()
        path.move(to: points.0)
        path.addLine(to: points.1)
        path.addLine(to: points.2)
        path.closeSubpath()
        return path
    }
}

struct FloatingWindowTailOutline: Shape {
    let direction: FloatingWindowTailDirection

    func path(in rect: CGRect) -> Path {
        let points = floatingTailPoints(direction: direction, in: rect)
        var path = Path()
        path.move(to: points.0)
        path.addLine(to: points.1)
        path.addLine(to: points.2)
        // Deliberately no closing line: the bubble rim is covered by the tail
        // fill, and a base stroke would look like a seam.
        return path
    }
}
