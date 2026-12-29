import SwiftUI

/// The four edges on which the toolbar can settle. Leading/trailing are the
/// vertical screen edges; top/bottom are the horizontal screen edges.
enum ToolbarDockSide: String, CaseIterable, Equatable {
    case leading
    case trailing
    case top
    case bottom
}

/// Environment value used to keep button artwork upright while the toolbar's
/// layout and its dividers rotate as one piece.
struct ToolbarContentRotationKey: EnvironmentKey {
    static let defaultValue = Angle.zero
}

struct ToolbarDockSideKey: EnvironmentKey {
    static let defaultValue: ToolbarDockSide? = nil
}

extension EnvironmentValues {
    var toolbarContentRotation: Angle {
        get { self[ToolbarContentRotationKey.self] }
        set { self[ToolbarContentRotationKey.self] = newValue }
    }

    var toolbarDockSide: ToolbarDockSide? {
        get { self[ToolbarDockSideKey.self] }
        set { self[ToolbarDockSideKey.self] = newValue }
    }
}

/// Geometry for the invisible right-isosceles docking triangles and for the
/// settled toolbar bounds. The triangle hypotenuse is the complete screen
/// edge. For example, on the leading edge its right-angle point is
/// (height / 2, height / 2), so every cross-section is a 45-degree line.
enum ToolbarDockGeometry {
    static func isLandscape(_ container: CGSize) -> Bool {
        container.width > container.height
    }

    static func shouldRotate(
        for side: ToolbarDockSide?,
        in container: CGSize
    ) -> Bool {
        // Dock side, not the current aspect ratio, determines orientation.
        // In particular, a portrait resize must not turn a left/right docked
        // bar back into a horizontal bar.
        guard let side else { return false }
        _ = container
        return side == .leading || side == .trailing
    }

    static func rotation(
        for side: ToolbarDockSide?,
        in container: CGSize
    ) -> Angle {
        shouldRotate(for: side, in: container) ? .degrees(90) : .zero
    }

    /// The size passed to ToolbarLayout is in the toolbar's unrotated
    /// coordinate system. Swapping the container makes the horizontal scroll
    /// axis become the visual vertical axis after the 90-degree rotation.
    static func visibleSize(
        for container: CGSize,
        dock: ToolbarDockSide?
    ) -> CGSize {
        let rotated = shouldRotate(for: dock, in: container)
        let layoutContainer = rotated
            ? CGSize(width: container.height, height: container.width)
            : container
        var visible = ToolbarLayout.visibleSize(for: layoutContainer)
        if rotated {
            // The gripper and its two history buttons need a little more
            // cross-section when they are placed side by side on screen.
            let requiredHeight = ToolbarLayout.gripperSectionWidth
                + (2 * ToolbarLayout.outerPadding)
            visible.height = min(
                layoutContainer.height,
                max(visible.height, requiredHeight)
            )
        }
        return visible
    }

    static func boundsSize(
        for visibleSize: CGSize,
        dock: ToolbarDockSide?,
        in container: CGSize
    ) -> CGSize {
        shouldRotate(for: dock, in: container)
            ? CGSize(width: visibleSize.height, height: visibleSize.width)
            : visibleSize
    }

    /// Tests the invisible triangle, not a visible overlay. Points just outside
    /// the screen are deliberately excluded; nearest-edge snapping still works
    /// for those points during an unrestricted drag.
    static func triangleContains(
        _ point: CGPoint,
        in container: CGSize,
        side: ToolbarDockSide
    ) -> Bool {
        let width = container.width
        let height = container.height
        guard width > 0, height > 0,
              point.x >= 0, point.x <= width,
              point.y >= 0, point.y <= height else { return false }

        let horizontalDepth = min(point.y, height - point.y)
        let verticalDepth = min(point.x, width - point.x)
        switch side {
        case .leading:
            return point.x <= horizontalDepth
        case .trailing:
            return width - point.x <= horizontalDepth
        case .top:
            return point.y <= verticalDepth
        case .bottom:
            return height - point.y <= verticalDepth
        }
    }

    private static func distanceToEdge(
        _ point: CGPoint,
        side: ToolbarDockSide,
        in container: CGSize
    ) -> CGFloat {
        switch side {
        case .leading: return max(0, point.x)
        case .trailing: return max(0, container.width - point.x)
        case .top: return max(0, point.y)
        case .bottom: return max(0, container.height - point.y)
        }
    }

    /// Chooses a triangle first, then falls back to the nearest screen edge.
    /// The fallback is important for a finger/pencil released beyond the screen:
    /// such a point is outside every triangle but must still dock, never remain
    /// in the middle of the display.
    static func dockSide(
        for point: CGPoint,
        in container: CGSize
    ) -> ToolbarDockSide {
        guard container.width > 0, container.height > 0,
              point.x.isFinite, point.y.isFinite else { return .top }

        // All four triangles are candidates in every orientation. This keeps
        // the same dock side stable when the app is resized or rotated.
        let containing = ToolbarDockSide.allCases.filter {
            triangleContains(point, in: container, side: $0)
        }
        if let side = containing.min(by: {
            distanceToEdge(point, side: $0, in: container)
                < distanceToEdge(point, side: $1, in: container)
        }) {
            return side
        }

        return ToolbarDockSide.allCases.min(by: {
            distanceToEdge(point, side: $0, in: container)
                < distanceToEdge(point, side: $1, in: container)
        }) ?? .top
    }

    /// Offset from the toolbar's visible-frame center to the center of the
    /// six-dot gripper. The rotated layout uses a VStack so the history pair
    /// can remain horizontal on screen; its gripper is centered in that VStack.
    static func gripperOffset(
        for visibleSize: CGSize,
        dock: ToolbarDockSide?,
        in container: CGSize
    ) -> CGSize {
        let rotated = shouldRotate(for: dock, in: container)
        let localX = rotated
            ? ToolbarLayout.outerPadding + ToolbarLayout.gripperSectionWidth / 2
            : ToolbarLayout.outerPadding + ToolbarLayout.gripperPadding
                + ToolbarLayout.gripperWidth / 2
        let localY = ToolbarLayout.outerPadding + ToolbarLayout.sectionHeight / 2
        let offset = CGSize(
            width: localX - visibleSize.width / 2,
            height: localY - visibleSize.height / 2
        )
        guard rotated else { return offset }
        // SwiftUI's positive quarter-turn in a top-left coordinate system.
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

    /// The six actual dot centers, used instead of the toolbar center when a
    /// drag crosses a docking triangle. A 2×3 grid is symmetric under a
    /// half-turn, so either quarter-turn direction gives the same point set.
    static func gripperPoints(
        center: CGPoint,
        rotated: Bool
    ) -> [CGPoint] {
        let columnOffset = (ToolbarLayout.gripperDotSize + 4) / 2
        let rowOffset = ToolbarLayout.gripperDotSize + 4
        var points: [CGPoint] = []
        points.reserveCapacity(ToolbarLayout.gripperDotCount)
        for row in -1...1 {
            for column in [-1, 1] {
                let x = CGFloat(column) * columnOffset
                let y = CGFloat(row) * rowOffset
                let rotatedPoint = rotated
                    ? CGPoint(x: -y, y: x)
                    : CGPoint(x: x, y: y)
                points.append(CGPoint(
                    x: center.x + rotatedPoint.x,
                    y: center.y + rotatedPoint.y
                ))
            }
        }
        return points
    }

    /// Chooses a dock from the dot positions. If several triangles contain
    /// dots, the side containing most dots wins; distance breaks the tie.
    static func dockSide(
        forGripperPoints points: [CGPoint],
        in container: CGSize
    ) -> ToolbarDockSide {
        guard !points.isEmpty, container.width > 0, container.height > 0 else {
            return .top
        }
        let centroid = CGPoint(
            x: points.reduce(0) { $0 + $1.x } / CGFloat(points.count),
            y: points.reduce(0) { $0 + $1.y } / CGFloat(points.count)
        )
        let scored = ToolbarDockSide.allCases.map { side -> (side: ToolbarDockSide, count: Int, distance: CGFloat) in
            let count = points.filter { triangleContains($0, in: container, side: side) }.count
            return (side, count, distanceToEdge(centroid, side: side, in: container))
        }
        let best = scored.min { first, second in
            if first.count != second.count { return first.count > second.count }
            return first.distance < second.distance
        }
        if let best, best.count > 0 { return best.side }
        return dockSide(for: centroid, in: container)
    }

    private static func margins(
        for bounds: CGSize,
        in container: CGSize
    ) -> (horizontal: CGFloat, vertical: CGFloat) {
        let horizontal = min(
            ToolbarLayout.edgeMargin,
            max(0, (container.width - bounds.width) / 2)
        )
        let vertical = min(
            ToolbarLayout.edgeMargin,
            max(0, (container.height - bounds.height) / 2)
        )
        return (horizontal, vertical)
    }

    private static func horizontalRange(
        for bounds: CGSize,
        in container: CGSize
    ) -> ClosedRange<CGFloat> {
        let margin = margins(for: bounds, in: container).horizontal
        let lower = margin + bounds.width / 2
        let upper = max(lower, container.width - margin - bounds.width / 2)
        return lower...upper
    }

    private static func verticalRange(
        for bounds: CGSize,
        in container: CGSize
    ) -> ClosedRange<CGFloat> {
        let margin = margins(for: bounds, in: container).vertical
        let lower = margin + bounds.height / 2
        let upper = max(lower, container.height - margin - bounds.height / 2)
        return lower...upper
    }

    private static func clamp(
        _ value: CGFloat,
        in range: ClosedRange<CGFloat>
    ) -> CGFloat {
        min(max(value, range.lowerBound), range.upperBound)
    }

    /// Always returns an edge-docked center. The non-docked axis retains the
    /// requested position, clamped to the visible bounds.
    static func settledCenter(
        _ requested: CGPoint,
        for container: CGSize,
        visibleSize: CGSize,
        dock: ToolbarDockSide
    ) -> CGPoint {
        guard container.width > 0, container.height > 0,
              requested.x.isFinite, requested.y.isFinite else { return .zero }
        let bounds = boundsSize(
            for: visibleSize,
            dock: dock,
            in: container
        )
        let xRange = horizontalRange(for: bounds, in: container)
        let yRange = verticalRange(for: bounds, in: container)
        var center = CGPoint(
            x: clamp(requested.x, in: xRange),
            y: clamp(requested.y, in: yRange)
        )
        switch dock {
        case .leading:
            center.x = xRange.lowerBound
        case .trailing:
            center.x = xRange.upperBound
        case .top:
            center.y = yRange.lowerBound
        case .bottom:
            center.y = yRange.upperBound
        }
        return center
    }

    static func travelRatio(
        for center: CGPoint,
        in container: CGSize,
        visibleSize: CGSize,
        dock: ToolbarDockSide
    ) -> CGFloat {
        let bounds = boundsSize(for: visibleSize, dock: dock, in: container)
        let range: ClosedRange<CGFloat>
        let value: CGFloat
        switch dock {
        case .leading, .trailing:
            range = verticalRange(for: bounds, in: container)
            value = center.y
        case .top, .bottom:
            range = horizontalRange(for: bounds, in: container)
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
        visibleSize: CGSize
    ) -> CGPoint {
        let bounds = boundsSize(for: visibleSize, dock: dock, in: container)
        let requested = CGPoint(x: container.width / 2, y: container.height / 2)
        var center = settledCenter(
            requested,
            for: container,
            visibleSize: visibleSize,
            dock: dock
        )
        let boundedRatio = min(max(ratio, 0), 1)
        switch dock {
        case .leading, .trailing:
            let range = verticalRange(for: bounds, in: container)
            center.y = range.lowerBound + boundedRatio * (range.upperBound - range.lowerBound)
        case .top, .bottom:
            let range = horizontalRange(for: bounds, in: container)
            center.x = range.lowerBound + boundedRatio * (range.upperBound - range.lowerBound)
        }
        return center
    }
}
