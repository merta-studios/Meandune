import SwiftUI
import UIKit

enum FloatingWindowDirection {
    case top
    case bottom
    case leading
    case trailing
    // Existing toolbar items use this roomy vertical presentation. It chooses
    // the side with more space and keeps a generous vertical content area.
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
    let title: String
    let size: CGSize
    let direction: FloatingWindowDirection
    let content: AnyView?

    static let defaultSize = CGSize(width: 240, height: 150)

    init(
        title: String,
        size: CGSize = defaultSize,
        direction: FloatingWindowDirection = .generous,
        content: AnyView? = nil
    ) {
        self.title = title
        self.size = size
        self.direction = direction
        self.content = content
    }
}

// One app-wide owner guarantees that presenting another item replaces the
// current mini-window instead of stacking windows.
final class FloatingWindowManager: ObservableObject {
    static let shared = FloatingWindowManager()

    @Published private(set) var configuration: FloatingWindowConfiguration?
    @Published private(set) var anchorFrame = CGRect.zero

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
        self.configuration = configuration
        self.anchorFrame = anchorFrame
        self.window = window
    }

    // Outside dismissal is deliberately immediate. In particular, do not
    // animate this path: Pencil and finger outside clicks must feel identical.
    func dismiss() {
        configuration = nil
        anchorFrame = .zero
        window = nil
    }

    @discardableResult
    func handleTouch(at point: CGPoint, in window: UIWindow) -> Bool {
        guard configuration != nil, self.window === window else { return false }
        let frame = FloatingWindowGeometry.frame(
            for: configuration!,
            anchor: anchorFrame,
            container: window.bounds.size
        )
        if frame.contains(point) { return true }
        dismiss()
        return false
    }

    func contains(_ point: CGPoint, in window: UIWindow) -> Bool {
        guard let configuration, self.window === window else { return false }
        return FloatingWindowGeometry.frame(
            for: configuration,
            anchor: anchorFrame,
            container: window.bounds.size
        ).contains(point)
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
        let maxWidth = max(0, container.width - (2 * margin))
        let maxHeight = max(0, container.height - (2 * margin))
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
            // resolvedDirection always resolves this case before placement.
            break
        }

        x = clamp(x, lower: margin, upper: max(margin, container.width - margin - size.width))
        y = clamp(y, lower: margin, upper: max(margin, container.height - margin - size.height))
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
        // If clamping placed the bubble over the anchor, use the nearest side.
        let distances = [
            (FloatingWindowTailDirection.top, abs(frame.minY - anchor.minY)),
            (FloatingWindowTailDirection.bottom, abs(frame.maxY - anchor.maxY)),
            (FloatingWindowTailDirection.leading, abs(frame.minX - anchor.minX)),
            (FloatingWindowTailDirection.trailing, abs(frame.maxX - anchor.maxX))
        ]
        if let nearest = distances.min { $0.1 < $1.1 } {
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
    @ObservedObject private var manager = FloatingWindowManager.shared

    var body: some View {
        GeometryReader { proxy in
            if let configuration = manager.configuration {
                let frame = FloatingWindowGeometry.frame(
                    for: configuration,
                    anchor: manager.anchorFrame,
                    container: proxy.size
                )
                FloatingWindow(
                    configuration: configuration,
                    frame: frame,
                    anchorFrame: manager.anchorFrame
                )
                .position(x: frame.midX, y: frame.midY)
                .id(configuration.id)
                .zIndex(3000)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .zIndex(3000)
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
        ZStack {
            FloatingWindowTail(direction: tailDirection)
                .fill(bubbleBackground)
                .frame(width: 18, height: 12)
                .position(tailPosition)

            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(bubbleBackground)
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(bubbleBorder, lineWidth: 1)
            }
            .shadow(
                color: colorScheme == .dark
                    ? Color.black.opacity(0.35)
                    : Color.black.opacity(0.14),
                radius: 12,
                x: 0,
                y: 5
            )
        }
        .frame(width: frame.width, height: frame.height)
        // The bubble itself is a hit-test surface. Without this explicit shape,
        // an empty part of the bubble could route a tap to a toolbar button
        // underneath while the window-level outside-click guard only handles
        // custom haptics. Children remain above this surface and stay usable.
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(alignment: .top) {
            VStack(spacing: 0) {
                Text(configuration.title)
                    .font(AppTypography.font(size: 15, emphasized: true))
                    .foregroundStyle(ToolbarColors.icon(for: colorScheme))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 10)
                if let content = configuration.content {
                    content
                        .padding(12)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                } else {
                    // The first presentation is intentionally an empty window.
                    Spacer(minLength: 0)
                }
            }
            .frame(width: frame.width, height: frame.height)
            .padding(.bottom, 8)
        }
        .scaleEffect(appeared ? 1 : 0.88)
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

    private var tailPosition: CGPoint {
        switch tailDirection {
        case .top:
            return CGPoint(x: frame.width / 2, y: -5)
        case .bottom:
            return CGPoint(x: frame.width / 2, y: frame.height + 5)
        case .leading:
            return CGPoint(x: -5, y: frame.height / 2)
        case .trailing:
            return CGPoint(x: frame.width + 5, y: frame.height / 2)
        }
    }
}

struct FloatingWindowTail: Shape {
    let direction: FloatingWindowTailDirection

    func path(in rect: CGRect) -> Path {
        var path = Path()
        switch direction {
        case .top:
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        case .bottom:
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        case .leading:
            path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        case .trailing:
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        }
        path.closeSubpath()
        return path
    }
}
