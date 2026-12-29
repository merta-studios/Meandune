import SwiftUI
import UIKit

// Apple reserves system magnetism for pointer/lift effects. This subtle visual
// effect moves only rendered content; the control's hit target stays fixed.
// Labels use 3.5 pt and button backgrounds use a separate, deliberately
// sub-point limit so their magnetic response is barely perceptible.
enum MagneticHover {
    static let maximumOffset: CGFloat = 3.5
    static let backgroundMaximumOffset: CGFloat = 0.65
    static let activationPadding: CGFloat = 12

    static func offset(
        for location: CGPoint,
        velocity: CGSize,
        in size: CGSize,
        maximumOffset: CGFloat = maximumOffset
    ) -> CGSize {
        let dx = location.x - size.width / 2
        let dy = location.y - size.height / 2
        let distance = sqrt((dx * dx) + (dy * dy))
        let radius = (max(size.width, size.height) / 2) + activationPadding
        guard distance > 0.01, distance < radius else { return .zero }

        let directionX = dx / distance
        let directionY = dy / distance
        let proximity = max(0, 1 - (distance / radius))
        let velocityAlong = (velocity.width * directionX) + (velocity.height * directionY)
        let flickBoost = velocityAlong > 0
            ? min(1.5, velocityAlong * 0.002)
            : 0
        let strength = min(
            maximumOffset,
            (distance * 0.22 * proximity) + flickBoost
        )
        return CGSize(width: directionX * strength, height: directionY * strength)
    }
}

struct MagneticHoverTracker {
    private(set) var location: CGPoint?
    private(set) var velocity = CGSize.zero
    private var previousLocation: CGPoint?
    private var previousDate: Date?

    mutating func update(to newLocation: CGPoint, at date: Date = Date()) {
        if let previousLocation, let previousDate {
            let interval = date.timeIntervalSince(previousDate)
            if interval > 0.001 {
                velocity = CGSize(
                    width: (newLocation.x - previousLocation.x) / interval,
                    height: (newLocation.y - previousLocation.y) / interval
                )
            } else {
                velocity = .zero
            }
        } else {
            velocity = .zero
        }
        location = newLocation
        previousLocation = newLocation
        previousDate = date
    }

    mutating func end() {
        self = MagneticHoverTracker()
    }
}

struct MagneticHoverModifier: ViewModifier {
    let maximumOffset: CGFloat
    let isEnabled: Bool
    /// Hover tracking remains available when motion is disabled. This lets
    /// non-color controls show their normal hover state without moving.
    let motionEnabled: Bool
    let onHoverChanged: ((Bool) -> Void)?

    @State private var tracker = MagneticHoverTracker()
    @State private var location: CGPoint?
    @State private var hoverSize = CGSize.zero

    private var offset: CGSize {
        guard motionEnabled, let location else { return .zero }
        return MagneticHover.offset(
            for: location,
            velocity: tracker.velocity,
            in: hoverSize,
            maximumOffset: maximumOffset
        )
    }

    func body(content: Content) -> some View {
        content
            .background(
                GeometryReader { proxy in
                    Rectangle()
                        .fill(Color.clear)
                        .allowsHitTesting(false)
                        .onAppear { hoverSize = proxy.size }
                        .onChange(of: proxy.size) { hoverSize = $0 }
                }
            )
            .offset(offset)
            .toolbarContinuousHover { phase in
                guard isEnabled else {
                    if location != nil { onHoverChanged?(false) }
                    tracker.end()
                    location = nil
                    return
                }
                switch phase {
                case .active(let newLocation):
                    let wasActive = location != nil
                    tracker.update(to: newLocation)
                    location = newLocation
                    if !wasActive { onHoverChanged?(true) }
                case .ended:
                    if location != nil { onHoverChanged?(false) }
                    tracker.end()
                    location = nil
                }
            }
            .onChange(of: isEnabled) { enabled in
                guard !enabled else { return }
                if location != nil { onHoverChanged?(false) }
                tracker.end()
                location = nil
            }
    }
}

struct ToolbarContinuousHoverModifier: ViewModifier {
    let action: (HoverPhase) -> Void

    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.onContinuousHover(coordinateSpace: .local, perform: action)
        } else {
            content.onContinuousHover(perform: action)
        }
    }
}

extension View {
    func toolbarContinuousHover(_ action: @escaping (HoverPhase) -> Void) -> some View {
        self.modifier(ToolbarContinuousHoverModifier(action: action))
    }

    // One-call magnetic hover for labels and other non-interactive content.
    // The optional callback keeps the existing toolbar hover state in sync.
    func magneticHover(
        maximumOffset: CGFloat = MagneticHover.maximumOffset,
        isEnabled: Bool = true,
        motionEnabled: Bool = true,
        onHoverChanged: ((Bool) -> Void)? = nil
    ) -> some View {
        self.modifier(
            MagneticHoverModifier(
                maximumOffset: maximumOffset,
                isEnabled: isEnabled,
                motionEnabled: motionEnabled,
                onHoverChanged: onHoverChanged
            )
        )
    }
}
