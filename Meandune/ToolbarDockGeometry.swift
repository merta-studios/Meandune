import SwiftUI
import UIKit

/// The four screen edges on which the toolbar can settle.
enum ToolbarDockSide: String, CaseIterable, Equatable {
    case leading
    case trailing
    case top
    case bottom
}

struct ToolbarContentRotationKey: EnvironmentKey {
    static let defaultValue = Angle.zero
}

struct ToolbarDockSideKey: EnvironmentKey {
    static let defaultValue: ToolbarDockSide? = nil
}

struct ToolbarIsDraggingKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// Rotation applied by the parent toolbar. Controls counter-rotate it.
    var toolbarContentRotation: Angle {
        get { self[ToolbarContentRotationKey.self] }
        set { self[ToolbarContentRotationKey.self] = newValue }
    }

    var toolbarDockSide: ToolbarDockSide? {
        get { self[ToolbarDockSideKey.self] }
        set { self[ToolbarDockSideKey.self] = newValue }
    }

    /// True while the gripper drag owns the toolbar. Buttons use it to jump
    /// (never animate) across an orientation change and to stay quiet while
    /// the bar travels underneath a hovering input.
    var toolbarIsDragging: Bool {
        get { self[ToolbarIsDraggingKey.self] }
        set { self[ToolbarIsDraggingKey.self] = newValue }
    }
}

/// Pure geometry for unrestricted dragging, invisible docking triangles and
/// settled bounds. The triangles are hit regions only; no view is drawn.
enum ToolbarDockGeometry {
    /// ContentArea starts at the top bar's straight docking line. Its rounded
    /// corners extend another 20 points downward; docking triangles must not
    /// reach into that covered corner area.
    private static let topBarTriangleInset = AppTopBarLayout.bottomCornerRadius

    private static func requiresTopBarClearance(_ dock: ToolbarDockSide?) -> Bool {
        // ContentArea already starts at the top bar's straight docking line,
        // so applying another top-bar inset here would double the clearance.
        _ = dock
        return false
    }

    static func shouldRotate(for side: ToolbarDockSide?, in container: CGSize) -> Bool {
        _ = container
        guard let side else { return false }
        // The dock side, not a transient aspect-ratio test, owns orientation.
        return side == .leading || side == .trailing
    }

    static func rotation(for side: ToolbarDockSide?, in container: CGSize) -> Angle {
        shouldRotate(for: side, in: container) ? .degrees(90) : .zero
    }

    /// Size in the toolbar's local, unrotated coordinate system.
    static func visibleSize(
        for container: CGSize,
        dock: ToolbarDockSide?,
        safeAreaInsets: UIEdgeInsets = .zero,
        naturalWidth: CGFloat = ToolbarLayout.naturalWidth
    ) -> CGSize {
        let additionalTopClearance = requiresTopBarClearance(dock) ? AppTopBarLayout.height : 0
        let available = CGSize(
            width: max(0, container.width - safeAreaInsets.left - safeAreaInsets.right),
            height: max(
                0,
                container.height - safeAreaInsets.top - additionalTopClearance
                    - safeAreaInsets.bottom
            )
        )
        let layoutContainer: CGSize
        if shouldRotate(for: dock, in: container) {
            layoutContainer = CGSize(width: available.height, height: available.width)
        } else {
            layoutContainer = available
        }
        return ToolbarLayout.visibleSize(
            for: layoutContainer,
            contentWidth: naturalWidth
        )
    }

    /// Size after the quarter-turn, in screen coordinates.
    static func boundsSize(
        for visibleSize: CGSize,
        dock: ToolbarDockSide?,
        in container: CGSize
    ) -> CGSize {
        shouldRotate(for: dock, in: container)
            ? CGSize(width: max(0, visibleSize.height), height: max(0, visibleSize.width))
            : CGSize(width: max(0, visibleSize.width), height: max(0, visibleSize.height))
    }

    /// A right-isosceles triangle whose hypotenuse is centered on an edge.
    /// The hypotenuse is the shorter screen dimension, so the triangle stays
    /// inside even for an extreme portrait or landscape container.
    static func triangleVertices(
        in container: CGSize,
        side: ToolbarDockSide,
        safeAreaInsets: UIEdgeInsets = .zero
    ) -> [CGPoint] {
        let width = max(0, container.width)
        let height = max(0, container.height)
        let dockingTop = safeAreaInsets.top
        let dockingBottom = max(dockingTop, height - safeAreaInsets.bottom)
        let dockingHeight = max(0, dockingBottom - dockingTop)
        let base = min(width, dockingHeight)
        guard width > 0, dockingHeight > 0, base > 0 else { return [] }
        let halfBase = base / 2
        let centerX = width / 2
        let centerY = dockingTop + dockingHeight / 2
        switch side {
        case .leading:
            return [
                CGPoint(x: 0, y: centerY - halfBase),
                CGPoint(x: 0, y: centerY + halfBase),
                CGPoint(x: halfBase, y: centerY)
            ]
        case .trailing:
            return [
                CGPoint(x: width, y: centerY - halfBase),
                CGPoint(x: width, y: centerY + halfBase),
                CGPoint(x: width - halfBase, y: centerY)
            ]
        case .top:
            let contentTop = dockingTop + topBarTriangleInset
            let top = min(contentTop, max(dockingTop, dockingBottom - halfBase))
            return [
                CGPoint(x: centerX - halfBase, y: top),
                CGPoint(x: centerX + halfBase, y: top),
                CGPoint(x: centerX, y: top + halfBase)
            ]
        case .bottom:
            return [
                CGPoint(x: centerX - halfBase, y: dockingBottom),
                CGPoint(x: centerX + halfBase, y: dockingBottom),
                CGPoint(x: centerX, y: dockingBottom - halfBase)
            ]
        }
    }

    static func triangleContains(
        _ point: CGPoint,
        in container: CGSize,
        side: ToolbarDockSide,
        safeAreaInsets: UIEdgeInsets = .zero
    ) -> Bool {
        guard container.width > 0, container.height > 0,
              point.x.isFinite, point.y.isFinite,
              point.x >= 0, point.x <= container.width,
              point.y >= 0, point.y <= container.height else { return false }
        let vertices = triangleVertices(
            in: container,
            side: side,
            safeAreaInsets: safeAreaInsets
        )
        guard vertices.count == 3 else { return false }

        func cross(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> CGFloat {
            (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
        }
        let first = cross(vertices[0], vertices[1], point)
        let second = cross(vertices[1], vertices[2], point)
        let third = cross(vertices[2], vertices[0], point)
        let hasNegative = first < -0.001 || second < -0.001 || third < -0.001
        let hasPositive = first > 0.001 || second > 0.001 || third > 0.001
        return !(hasNegative && hasPositive)
    }

    static func distanceToEdge(
        _ point: CGPoint,
        side: ToolbarDockSide,
        in container: CGSize,
        safeAreaInsets: UIEdgeInsets = .zero
    ) -> CGFloat {
        switch side {
        case .leading: return max(0, point.x)
        case .trailing: return max(0, container.width - point.x)
        case .top: return max(0, point.y - safeAreaInsets.top - topBarTriangleInset)
        case .bottom: return max(0, container.height - safeAreaInsets.bottom - point.y)
        }
    }

    /// Prefer a containing triangle. A middle or off-screen release falls back
    /// to the nearest edge, so it can never remain in the middle of the app.
    static func dockSide(
        for point: CGPoint,
        in container: CGSize,
        preferredSide: ToolbarDockSide? = nil,
        safeAreaInsets: UIEdgeInsets = .zero
    ) -> ToolbarDockSide {
        guard container.width > 0, container.height > 0,
              point.x.isFinite, point.y.isFinite else {
            return preferredSide ?? .top
        }
        let containing = ToolbarDockSide.allCases.filter {
            triangleContains(point, in: container, side: $0, safeAreaInsets: safeAreaInsets)
        }
        let candidates = containing.isEmpty ? ToolbarDockSide.allCases : containing
        return bestSide(
            among: candidates,
            for: point,
            in: container,
            preferredSide: preferredSide,
            safeAreaInsets: safeAreaInsets
        ) ?? preferredSide ?? .top
    }

    private static func bestSide(
        among sides: [ToolbarDockSide],
        for point: CGPoint,
        in container: CGSize,
        preferredSide: ToolbarDockSide?,
        safeAreaInsets: UIEdgeInsets
    ) -> ToolbarDockSide? {
        guard !sides.isEmpty else { return nil }
        return sides.min { first, second in
            let firstDistance = distanceToEdge(
                point, side: first, in: container, safeAreaInsets: safeAreaInsets
            )
            let secondDistance = distanceToEdge(
                point, side: second, in: container, safeAreaInsets: safeAreaInsets
            )
            if abs(firstDistance - secondDistance) > 0.001 {
                return firstDistance < secondDistance
            }
            if let preferredSide, first == preferredSide, second != preferredSide {
                return true
            }
            if let preferredSide, second == preferredSide, first != preferredSide {
                return false
            }
            return first.rawValue < second.rawValue
        }
    }

    /// Offset from the visible bar center to the gripper's local hit frame.
    /// Positive quarter-turn maps local `(x, y)` to screen `(-y, x)`.
    static func gripperOffset(
        for visibleSize: CGSize,
        dock: ToolbarDockSide?,
        in container: CGSize
    ) -> CGSize {
        // The gripper is centered in the bar's cross axis. Scroll padding is
        // handled by the actual probe/scroll offset, never by shifting this
        // geometric center (especially not in left/right docks).
        let localX = ToolbarLayout.outerPadding
            + ToolbarLayout.gripperPadding
            + ToolbarLayout.gripperWidth / 2
        let localY = ToolbarLayout.outerPadding + ToolbarLayout.sectionHeight / 2
        let offset = CGSize(
            width: localX - visibleSize.width / 2,
            height: localY - visibleSize.height / 2
        )
        guard shouldRotate(for: dock, in: container) else { return offset }
        return CGSize(width: -offset.height, height: offset.width)
    }

    static func gripperCenter(
        forToolbarCenter center: CGPoint,
        visibleSize: CGSize,
        dock: ToolbarDockSide?,
        in container: CGSize
    ) -> CGPoint {
        let offset = gripperOffset(for: visibleSize, dock: dock, in: container)
        return CGPoint(x: center.x + offset.width, y: center.y + offset.height)
    }

    /// Leading-edge anchor for width-only changes. In local coordinates
    /// the gripper end is the leading edge; after the side-dock
    /// quarter-turn it is the screen's top edge. Existing controls keep
    /// their screen positions via the anchor; the only exception is the
    /// settled travel range: if anchoring would push the bar past its
    /// limits, the center is clamped by exactly the overflow amount —
    /// the minimal smooth correction that keeps the bar between the
    /// limits (the same range dragging settles into).
    static func centerPreservingLeadingEdge(
        center: CGPoint,
        visibleSize: CGSize,
        container: CGSize,
        dock: ToolbarDockSide,
        safeAreaInsets: UIEdgeInsets,
        newVisibleSize: CGSize
    ) -> CGPoint {
        var newCenter = center
        let newBounds = boundsSize(for: newVisibleSize, dock: dock, in: container)
        switch dock {
        case .top, .bottom:
            newCenter.x = center.x - visibleSize.width / 2 + newVisibleSize.width / 2
            let xRange = horizontalRange(
                for: newBounds,
                in: container,
                safeAreaInsets: safeAreaInsets
            )
            newCenter.x = clamp(newCenter.x, in: xRange)
            let range = verticalRange(
                for: newBounds,
                in: container,
                safeAreaInsets: safeAreaInsets,
                additionalTopClearance: requiresTopBarClearance(dock) ? AppTopBarLayout.height : 0
            )
            newCenter.y = clamp(center.y, in: range)
        case .leading, .trailing:
            newCenter.y = center.y - visibleSize.width / 2 + newVisibleSize.width / 2
            let yRange = verticalRange(
                for: newBounds,
                in: container,
                safeAreaInsets: safeAreaInsets,
                additionalTopClearance: requiresTopBarClearance(dock) ? AppTopBarLayout.height : 0
            )
            newCenter.y = clamp(newCenter.y, in: yRange)
            let range = horizontalRange(
                for: newBounds,
                in: container,
                safeAreaInsets: safeAreaInsets
            )
            newCenter.x = clamp(center.x, in: range)
        }
        return newCenter
    }

    static func centerPreservingGripper(
        gripper: CGPoint,
        for container: CGSize,
        visibleSize: CGSize,
        dock: ToolbarDockSide,
        safeAreaInsets: UIEdgeInsets = .zero
    ) -> CGPoint {
        let offset = gripperOffset(for: visibleSize, dock: dock, in: container)
        var center = CGPoint(
            x: gripper.x - offset.width,
            y: gripper.y - offset.height
        )
        let bounds = boundsSize(for: visibleSize, dock: dock, in: container)
        switch dock {
        case .leading, .trailing:
            let range = horizontalRange(
                for: bounds,
                in: container,
                safeAreaInsets: safeAreaInsets
            )
            center.x = clamp(center.x, in: range)
        case .top, .bottom:
            let range = verticalRange(
                for: bounds,
                in: container,
                safeAreaInsets: safeAreaInsets,
                additionalTopClearance: requiresTopBarClearance(dock) ? AppTopBarLayout.height : 0
            )
            center.y = clamp(center.y, in: range)
        }
        return center
    }

    /// Rotate a local offset into screen coordinates. SwiftUI's positive
    /// quarter-turn maps local `(x, y)` to screen `(-y, x)`.
    static func rotatedOffset(
        _ offset: CGSize,
        dock: ToolbarDockSide?,
        in container: CGSize
    ) -> CGSize {
        guard shouldRotate(for: dock, in: container) else { return offset }
        return CGSize(width: -offset.height, height: offset.width)
    }

    static func inverseRotatedOffset(
        _ offset: CGSize,
        dock: ToolbarDockSide?,
        in container: CGSize
    ) -> CGSize {
        guard shouldRotate(for: dock, in: container) else { return offset }
        return CGSize(width: offset.height, height: -offset.width)
    }

    /// Center of the six-dot glyph in screen coordinates. Keeping this separate
    /// from the hit-frame center lets a drag preserve the exact local point
    /// underneath the user's input while the toolbar changes orientation.
    static func gripperDotCenter(
        center: CGPoint,
        dock: ToolbarDockSide? = nil,
        in container: CGSize = .zero
    ) -> CGPoint {
        let offset = rotatedOffset(
            CGSize(width: ToolbarLayout.gripperDotHorizontalOffset, height: 0),
            dock: dock,
            in: container
        )
        return CGPoint(x: center.x + offset.width, y: center.y + offset.height)
    }

    /// Screen-space centers of the six dots. Horizontal docks use the upright
    /// 2×3 grid; vertical docks rotate that grid with the bar. The hit frame
    /// and the glyph therefore use exactly the same transform as the toolbar.
    static func gripperPoints(
        center: CGPoint,
        dock: ToolbarDockSide? = nil,
        in container: CGSize = .zero
    ) -> [CGPoint] {
        let columnOffset = (ToolbarLayout.gripperDotSize + ToolbarLayout.gridSpacing) / 2
        let rowOffset = ToolbarLayout.gripperDotSize + ToolbarLayout.gridSpacing
        let dotCenter = gripperDotCenter(center: center, dock: dock, in: container)
        var points: [CGPoint] = []
        points.reserveCapacity(ToolbarLayout.gripperDotCount)
        for row in -1...1 {
            for column in [-1, 1] {
                let local = CGPoint(
                    x: CGFloat(column) * columnOffset,
                    y: CGFloat(row) * rowOffset
                )
                let offset = rotatedOffset(
                    CGSize(width: local.x, height: local.y),
                    dock: dock,
                    in: container
                )
                points.append(CGPoint(
                    x: dotCenter.x + offset.width,
                    y: dotCenter.y + offset.height
                ))
            }
        }
        return points
    }

    /// Choose the side containing the most gripper dots. Distance and the
    /// previous side break ties; if none is inside, use the centroid fallback.
    static func dockSide(
        forGripperPoints points: [CGPoint],
        in container: CGSize,
        preferredSide: ToolbarDockSide? = nil,
        safeAreaInsets: UIEdgeInsets = .zero
    ) -> ToolbarDockSide {
        guard !points.isEmpty, container.width > 0, container.height > 0 else {
            return preferredSide ?? .top
        }
        let finitePoints = points.filter { $0.x.isFinite && $0.y.isFinite }
        guard !finitePoints.isEmpty else { return preferredSide ?? .top }
        let centroid = CGPoint(
            x: finitePoints.reduce(CGFloat(0)) { $0 + $1.x } / CGFloat(finitePoints.count),
            y: finitePoints.reduce(CGFloat(0)) { $0 + $1.y } / CGFloat(finitePoints.count)
        )

        var best: (side: ToolbarDockSide, count: Int, distance: CGFloat)?
        for side in ToolbarDockSide.allCases {
            let count = finitePoints.filter {
                triangleContains(
                    $0, in: container, side: side, safeAreaInsets: safeAreaInsets
                )
            }.count
            let distance = distanceToEdge(
                centroid, side: side, in: container, safeAreaInsets: safeAreaInsets
            )
            let candidate = (side: side, count: count, distance: distance)
            if best == nil {
                best = candidate
                continue
            }
            let current = best!
            let better: Bool
            if count != current.count {
                better = count > current.count
            } else if abs(distance - current.distance) > 0.001 {
                better = distance < current.distance
            } else if let preferredSide, side == preferredSide, current.side != preferredSide {
                better = true
            } else if best?.side == preferredSide, side != preferredSide {
                better = false
            } else {
                better = side.rawValue < current.side.rawValue
            }
            if better { best = candidate }
        }
        if let best, best.count > 0 { return best.side }
        return dockSide(
            for: centroid,
            in: container,
            preferredSide: preferredSide,
            safeAreaInsets: safeAreaInsets
        )
    }

    private static func horizontalRange(
        for bounds: CGSize,
        in container: CGSize,
        safeAreaInsets: UIEdgeInsets = .zero
    ) -> ClosedRange<CGFloat> {
        _ = safeAreaInsets
        // Equal distance from the window edges on every side: the same
        // margin to the physical container edge everywhere. Safe-area
        // insets differ per edge (the top one also carries the app top
        // bar's docking offset) and made top/bottom look farther away.
        let availableWidth = max(0, container.width)
        guard bounds.width < availableWidth else {
            let center = availableWidth / 2
            return center...center
        }
        let margin = min(
            ToolbarLayout.edgeMargin,
            max(0, (availableWidth - bounds.width) / 2)
        )
        let lower = margin + bounds.width / 2
        let upper = container.width - margin - bounds.width / 2
        return lower...max(lower, upper)
    }

    private static func verticalRange(
        for bounds: CGSize,
        in container: CGSize,
        safeAreaInsets: UIEdgeInsets = .zero,
        additionalTopClearance: CGFloat = 0
    ) -> ClosedRange<CGFloat> {
        // The top edge is special: a top-docked bar sits UNDER the app
        // top bar, so its distance is measured from the top bar's
        // docking line (safeAreaInsets.top already is that line;
        // ContentView caps it consistently with the bar's own frame).
        // The gap below the line is the same edge margin as to every
        // other window edge.
        let top = safeAreaInsets.top + additionalTopClearance
        let availableHeight = max(0, container.height - top)
        guard bounds.height < availableHeight else {
            let center = top + availableHeight / 2
            return center...center
        }
        let margin = min(
            ToolbarLayout.edgeMargin,
            max(0, (availableHeight - bounds.height) / 2)
        )
        let lower = top + margin + bounds.height / 2
        let upper = container.height - margin - bounds.height / 2
        return lower...max(lower, upper)
    }

    private static func clamp(_ value: CGFloat, in range: ClosedRange<CGFloat>) -> CGFloat {
        min(max(value, range.lowerBound), range.upperBound)
    }

    /// Always returns an edge-docked center. The axis parallel to the edge
    /// retains the requested position, clamped to the visible bounds.
    static func settledCenter(
        _ requested: CGPoint,
        for container: CGSize,
        visibleSize: CGSize,
        dock: ToolbarDockSide,
        safeAreaInsets: UIEdgeInsets = .zero
    ) -> CGPoint {
        guard container.width > 0, container.height > 0 else { return .zero }
        let safeRequest = requested.x.isFinite && requested.y.isFinite
            ? requested
            : CGPoint(x: container.width / 2, y: container.height / 2)
        let bounds = boundsSize(for: visibleSize, dock: dock, in: container)
        let xRange = horizontalRange(
            for: bounds,
            in: container,
            safeAreaInsets: safeAreaInsets
        )
        let yRange = verticalRange(
            for: bounds,
            in: container,
            safeAreaInsets: safeAreaInsets,
            additionalTopClearance: requiresTopBarClearance(dock) ? AppTopBarLayout.height : 0
        )
        var center = CGPoint(
            x: clamp(safeRequest.x, in: xRange),
            y: clamp(safeRequest.y, in: yRange)
        )
        switch dock {
        case .leading: center.x = xRange.lowerBound
        case .trailing: center.x = xRange.upperBound
        case .top: center.y = yRange.lowerBound
        case .bottom: center.y = yRange.upperBound
        }
        return center
    }

    /// Active dragging deliberately has no bounds clamp.
    static func dragCenter(
        _ requested: CGPoint,
        for container: CGSize
    ) -> CGPoint {
        guard requested.x.isFinite, requested.y.isFinite else {
            return CGPoint(x: container.width / 2, y: container.height / 2)
        }
        return requested
    }

    static func travelRatio(
        for center: CGPoint,
        in container: CGSize,
        visibleSize: CGSize,
        dock: ToolbarDockSide,
        safeAreaInsets: UIEdgeInsets = .zero
    ) -> CGFloat {
        let bounds = boundsSize(for: visibleSize, dock: dock, in: container)
        let range: ClosedRange<CGFloat>
        let value: CGFloat
        switch dock {
        case .leading, .trailing:
            range = verticalRange(
                for: bounds,
                in: container,
                safeAreaInsets: safeAreaInsets,
                additionalTopClearance: requiresTopBarClearance(dock) ? AppTopBarLayout.height : 0
            )
            value = center.y
        case .top, .bottom:
            range = horizontalRange(
                for: bounds,
                in: container,
                safeAreaInsets: safeAreaInsets
            )
            value = center.x
        }
        let distance = range.upperBound - range.lowerBound
        guard distance > 0.5 else { return 0.5 }
        return min(max((value - range.lowerBound) / distance, 0), 1)
    }

    static func center(
        forTravelRatio ratio: CGFloat,
        dock: ToolbarDockSide,
        in container: CGSize,
        visibleSize: CGSize,
        safeAreaInsets: UIEdgeInsets = .zero
    ) -> CGPoint {
        guard container.width > 0, container.height > 0 else { return .zero }
        let bounds = boundsSize(for: visibleSize, dock: dock, in: container)
        var center = settledCenter(
            CGPoint(x: container.width / 2, y: container.height / 2),
            for: container,
            visibleSize: visibleSize,
            dock: dock,
            safeAreaInsets: safeAreaInsets
        )
        let boundedRatio = min(max(ratio, 0), 1)
        switch dock {
        case .leading, .trailing:
            let range = verticalRange(
                for: bounds,
                in: container,
                safeAreaInsets: safeAreaInsets,
                additionalTopClearance: requiresTopBarClearance(dock) ? AppTopBarLayout.height : 0
            )
            center.y = range.lowerBound
                + boundedRatio * (range.upperBound - range.lowerBound)
        case .top, .bottom:
            let range = horizontalRange(
                for: bounds,
                in: container,
                safeAreaInsets: safeAreaInsets
            )
            center.x = range.lowerBound
                + boundedRatio * (range.upperBound - range.lowerBound)
        }
        return center
    }

    static func initialCenter(
        for container: CGSize,
        dock: ToolbarDockSide = .top,
        safeAreaInsets: UIEdgeInsets = .zero,
        naturalWidth: CGFloat = ToolbarLayout.naturalWidth
    ) -> CGPoint {
        let visible = visibleSize(
            for: container,
            dock: dock,
            safeAreaInsets: safeAreaInsets,
            naturalWidth: naturalWidth
        )
        // Center within the usable window, not within the full frame. This
        // matters when the left/right or top/bottom insets are asymmetric.
        let availableWidth = max(
            0,
            container.width - safeAreaInsets.left - safeAreaInsets.right
        )
        let additionalTopClearance = requiresTopBarClearance(dock) ? AppTopBarLayout.height : 0
        let availableHeight = max(
            0,
            container.height - safeAreaInsets.top - additionalTopClearance
                - safeAreaInsets.bottom
        )
        let centered = CGPoint(
            x: safeAreaInsets.left + availableWidth / 2,
            y: safeAreaInsets.top + additionalTopClearance + availableHeight / 2
        )
        return settledCenter(
            centered,
            for: container,
            visibleSize: visible,
            dock: dock,
            safeAreaInsets: safeAreaInsets
        )
    }
}

/// Position memory for a settled four-edge dock. Travel is normalized against
/// the actual free range along that edge, not against the whole application.
struct ToolbarDockPositionMemory {
    let containerSize: CGSize
    let dock: ToolbarDockSide
    let safeAreaInsets: UIEdgeInsets
    private(set) var naturalWidth: CGFloat
    /// Settled center + local visible size at capture time. Width-only
    /// changes anchor the leading edge from these two values, so contents
    /// keep their exact screen positions (see centerPreservingLeadingEdge).
    let center: CGPoint
    let visibleSize: CGSize
    private let travelRatio: CGFloat
    private let gripperAnchor: CGPoint

    init(
        containerSize: CGSize,
        center: CGPoint,
        visibleSize: CGSize,
        dock: ToolbarDockSide,
        safeAreaInsets: UIEdgeInsets = .zero,
        naturalWidth: CGFloat = ToolbarLayout.naturalWidth,
        preserveCenter: Bool = false
    ) {
        self.containerSize = containerSize
        self.dock = dock
        self.safeAreaInsets = safeAreaInsets
        self.naturalWidth = naturalWidth
        // A width-only anchor may intentionally overhang the long edge to keep
        // the gripper fixed. Ordinary memory still stores the settled center.
        let settled = preserveCenter ? center : ToolbarDockGeometry.settledCenter(
            center,
            for: containerSize,
            visibleSize: visibleSize,
            dock: dock,
            safeAreaInsets: safeAreaInsets
        )
        self.center = settled
        self.visibleSize = visibleSize
        self.gripperAnchor = ToolbarDockGeometry.gripperCenter(
            forToolbarCenter: settled,
            visibleSize: visibleSize,
            dock: dock,
            in: containerSize
        )
        self.travelRatio = ToolbarDockGeometry.travelRatio(
            for: settled,
            in: containerSize,
            visibleSize: visibleSize,
            dock: dock,
            safeAreaInsets: safeAreaInsets
        )
    }

    func withNaturalWidth(_ newNaturalWidth: CGFloat) -> ToolbarDockPositionMemory {
        var copy = self
        copy.naturalWidth = newNaturalWidth
        return copy
    }

    /// Anchor a pure content-width change to the current six-dot center. The
    /// optional probe value includes an existing ScrollView displacement;
    /// geometry is the fallback before the probe has a window.
    func centerPreservingGripper(
        for newNaturalWidth: CGFloat,
        gripperAnchor requestedAnchor: CGPoint? = nil
    ) -> CGPoint {
        let visible = ToolbarDockGeometry.visibleSize(
            for: containerSize,
            dock: dock,
            safeAreaInsets: safeAreaInsets,
            naturalWidth: newNaturalWidth
        )
        return ToolbarDockGeometry.centerPreservingGripper(
            gripper: requestedAnchor ?? gripperAnchor,
            for: containerSize,
            visibleSize: visible,
            dock: dock,
            safeAreaInsets: safeAreaInsets
        )
    }

    /// Anchor a pure content-width change to the leading edge: every
    /// existing control keeps its exact screen position and only the far
    /// edge moves, clipping whatever no longer fits.
    func centerPreservingLeadingEdge(for newNaturalWidth: CGFloat) -> CGPoint {
        let visible = ToolbarDockGeometry.visibleSize(
            for: containerSize,
            dock: dock,
            safeAreaInsets: safeAreaInsets,
            naturalWidth: newNaturalWidth
        )
        return ToolbarDockGeometry.centerPreservingLeadingEdge(
            center: center,
            visibleSize: visibleSize,
            container: containerSize,
            dock: dock,
            safeAreaInsets: safeAreaInsets,
            newVisibleSize: visible
        )
    }

    func center(
        for newContainer: CGSize,
        safeAreaInsets requestedInsets: UIEdgeInsets? = nil
    ) -> CGPoint {
        let insets = requestedInsets ?? safeAreaInsets
        let visible = ToolbarDockGeometry.visibleSize(
            for: newContainer,
            dock: dock,
            safeAreaInsets: insets,
            naturalWidth: naturalWidth
        )
        return ToolbarDockGeometry.center(
            forTravelRatio: travelRatio,
            dock: dock,
            in: newContainer,
            visibleSize: visible,
            safeAreaInsets: insets
        )
    }
}
