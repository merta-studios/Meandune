import XCTest
import UIKit
import SceneKit
@testable import Meandune

final class MeanduneGeometryTests: XCTestCase {
    private func assertPoint(
        _ actual: CGPoint,
        _ expected: CGPoint,
        accuracy: CGFloat = 0.01,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertEqual(actual.x, expected.x, accuracy: accuracy, file: file, line: line)
        XCTAssertEqual(actual.y, expected.y, accuracy: accuracy, file: file, line: line)
    }

    func testToolbarLayoutAndVisibleViewport() {
        XCTAssertEqual(ToolbarLayout.naturalWidth, 845)
        XCTAssertEqual(ToolbarLayout.naturalHeight, 104)

        let wide = CGSize(width: 1000, height: 600)
        let narrow = CGSize(width: 400, height: 600)
        XCTAssertEqual(ToolbarLayout.visibleSize(for: wide), CGSize(width: 845, height: 104))
        XCTAssertEqual(ToolbarLayout.visibleSize(for: narrow), CGSize(width: 376, height: 104))
        XCTAssertFalse(ToolbarLayout.canScroll(for: wide))
        XCTAssertTrue(ToolbarLayout.canScroll(for: narrow))
    }

    func testPositionMemoryKeepsCenterAndEdgeAnchors() {
        let container = CGSize(width: 1000, height: 200)
        let resized = CGSize(width: 1200, height: 300)
        let centered = ToolbarPositionMemory(
            containerSize: container,
            center: CGPoint(x: 500, y: 100)
        )
        assertPoint(centered.center(for: resized), CGPoint(x: 600, y: 150))

        let leadingRequest = CGPoint(x: 0, y: 100)
        let leading = ToolbarPositionMemory(
            containerSize: container,
            center: ToolbarLayout.dragCenter(leadingRequest, for: container),
            requestedCenter: leadingRequest
        )
        XCTAssertEqual(leading.horizontalAnchor, .leading)
        XCTAssertEqual(leading.center(for: resized).x, 434.5, accuracy: 0.01)

        let trailingRequest = CGPoint(x: 1000, y: 100)
        let trailing = ToolbarPositionMemory(
            containerSize: container,
            center: ToolbarLayout.dragCenter(trailingRequest, for: container),
            requestedCenter: trailingRequest
        )
        XCTAssertEqual(trailing.horizontalAnchor, .trailing)
        XCTAssertEqual(trailing.center(for: resized).x, 765.5, accuracy: 0.01)
    }

    func testPositionMemoryHandlesNarrowAndZeroContainers() {
        let narrow = CGSize(width: 400, height: 200)
        let request = CGPoint(x: 220, y: 100)
        let memory = ToolbarPositionMemory(
            containerSize: narrow,
            center: ToolbarLayout.dragCenter(request, for: narrow),
            requestedCenter: request
        )
        XCTAssertNil(memory.horizontalAnchor)
        XCTAssertEqual(memory.center(for: narrow).x, 200, accuracy: 0.01)

        let empty = ToolbarPositionMemory(containerSize: .zero, center: .zero)
        XCTAssertNil(empty.horizontalAnchor)
        XCTAssertNil(empty.verticalAnchor)
        assertPoint(empty.center(for: .zero), .zero)
        XCTAssertTrue(empty.center(for: .zero).x.isFinite)
        XCTAssertTrue(empty.center(for: .zero).y.isFinite)
    }

    func testGripperHasSixDotsAndBackdropStaysInsideBar() {
        XCTAssertEqual(ToolbarLayout.gripperDotCount, 6)
        XCTAssertEqual(ToolbarLayout.gripperWidth, 40)
        XCTAssertEqual(ToolbarLayout.sectionHeight, 96)

        // The gripper starts inside the toolbar's outer and section padding.
        // Its backdrop may use the gap on the right, but must not cross the
        // outer bar rectangle or its inset rim.
        let sectionOrigin = CGPoint(
            x: ToolbarLayout.outerPadding + ToolbarLayout.gripperPadding,
            y: ToolbarLayout.outerPadding
        )
        let backdropMinX = sectionOrigin.x + ToolbarLayout.gripperBackdropOffset.width
        let backdropMinY = sectionOrigin.y + ToolbarLayout.gripperBackdropOffset.height
        let backdropMaxX = backdropMinX + ToolbarLayout.gripperBackdropSize.width
        let backdropMaxY = backdropMinY + ToolbarLayout.gripperBackdropSize.height
        XCTAssertGreaterThanOrEqual(backdropMinX, ToolbarLayout.borderInset)
        XCTAssertGreaterThanOrEqual(backdropMinY, ToolbarLayout.borderInset)
        XCTAssertLessThanOrEqual(backdropMaxX, ToolbarLayout.naturalWidth - ToolbarLayout.borderInset)
        XCTAssertLessThanOrEqual(backdropMaxY, ToolbarLayout.naturalHeight - ToolbarLayout.borderInset)
    }

    func testFloatingWindowGeometryClampsToVisibleContainer() {
        let configuration = FloatingWindowConfiguration(
            identifier: "geometry-test",
            title: "Test",
            size: FloatingWindowConfiguration.defaultSize,
            direction: .bottom
        )
        let anchor = CGRect(x: 100, y: 100, width: 40, height: 40)
        let frame = FloatingWindowGeometry.frame(
            for: configuration,
            anchor: anchor,
            container: CGSize(width: 800, height: 600)
        )
        XCTAssertEqual(frame.minY, anchor.maxY + FloatingWindowGeometry.gap, accuracy: 0.01)
        XCTAssertGreaterThanOrEqual(frame.minX, FloatingWindowGeometry.margin)
        XCTAssertLessThanOrEqual(frame.maxX, 800 - FloatingWindowGeometry.margin)
        XCTAssertLessThanOrEqual(frame.maxY, 600 - FloatingWindowGeometry.margin)

        let tiny = FloatingWindowGeometry.frame(
            for: configuration,
            anchor: CGRect(x: 20, y: 20, width: 10, height: 10),
            container: CGSize(width: 100, height: 80)
        )
        XCTAssertEqual(tiny.size, CGSize(width: 84, height: 64))
        XCTAssertGreaterThanOrEqual(tiny.minX, 0)
        XCTAssertGreaterThanOrEqual(tiny.minY, 0)
        XCTAssertLessThanOrEqual(tiny.maxX, 100)
        XCTAssertLessThanOrEqual(tiny.maxY, 80)
    }

    func testFloatingWindowTailDirection() {
        let anchor = CGRect(x: 40, y: 100, width: 20, height: 20)
        XCTAssertEqual(
            FloatingWindowGeometry.tailDirection(
                for: CGRect(x: 0, y: 0, width: 100, height: 50),
                anchor: anchor
            ),
            .bottom
        )
        XCTAssertEqual(
            FloatingWindowGeometry.tailDirection(
                for: CGRect(x: 0, y: 200, width: 100, height: 50),
                anchor: anchor
            ),
            .top
        )
    }

    func testFloatingWindowTailUsesBubbleEdgeAndOutwardTip() {
        let rect = CGRect(x: 10, y: 20, width: 18, height: 9)
        let bottom = floatingTailPoints(
            direction: .bottom,
            in: rect
        )
        assertPoint(bottom.0, CGPoint(x: 10, y: 20))
        assertPoint(bottom.1, CGPoint(x: 19, y: 29))
        assertPoint(bottom.2, CGPoint(x: 28, y: 20))

        let top = floatingTailPoints(
            direction: .top,
            in: rect
        )
        assertPoint(top.0, CGPoint(x: 10, y: 29))
        assertPoint(top.1, CGPoint(x: 19, y: 20))
        assertPoint(top.2, CGPoint(x: 28, y: 29))

        let verticalRect = CGRect(x: 10, y: 20, width: 9, height: 18)
        let trailing = floatingTailPoints(
            direction: .trailing,
            in: verticalRect
        )
        assertPoint(trailing.0, CGPoint(x: 10, y: 20))
        assertPoint(trailing.1, CGPoint(x: 19, y: 29))
        assertPoint(trailing.2, CGPoint(x: 10, y: 38))

        let leading = floatingTailPoints(
            direction: .leading,
            in: verticalRect
        )
        assertPoint(leading.0, CGPoint(x: 19, y: 20))
        assertPoint(leading.1, CGPoint(x: 10, y: 29))
        assertPoint(leading.2, CGPoint(x: 19, y: 38))

        for points in [bottom, top, trailing, leading] {
            let firstDx = points.1.x - points.0.x
            let firstDy = points.1.y - points.0.y
            let secondDx = points.1.x - points.2.x
            let secondDy = points.1.y - points.2.y
            let firstLeg = sqrt((firstDx * firstDx) + (firstDy * firstDy))
            let secondLeg = sqrt((secondDx * secondDx) + (secondDy * secondDy))
            XCTAssertEqual(firstLeg, secondLeg, accuracy: 0.001)
        }
    }

    func testFloatingWindowTailHitAreaFollowsTriangle() {
        let bubble = CGRect(x: 0, y: 0, width: 100, height: 50)
        let anchor = CGRect(x: 40, y: 100, width: 20, height: 20)
        let direction = FloatingWindowGeometry.tailDirection(
            for: bubble,
            anchor: anchor
        )
        XCTAssertEqual(direction, .bottom)
        XCTAssertTrue(FloatingWindowTailGeometry.contains(
            CGPoint(x: 50, y: 55),
            for: bubble,
            anchor: anchor,
            direction: direction
        ))
        XCTAssertFalse(FloatingWindowTailGeometry.contains(
            CGPoint(x: 42, y: 58),
            for: bubble,
            anchor: anchor,
            direction: direction
        ))
    }

    func testPencilMeshesHaveCompleteValidGeometry() {
        let tip = PencilModelGeometry.tip()
        let shaft = PencilModelGeometry.shaft()
        XCTAssertEqual(tip.vertices.count, 7_520)
        XCTAssertEqual(tip.normals.count, 7_520)
        XCTAssertEqual(tip.textureCoordinates.count, 7_520)
        XCTAssertEqual(tip.indices.count, 42_714)
        XCTAssertEqual(shaft.vertices.count, 28_495)
        XCTAssertEqual(shaft.normals.count, 28_495)
        XCTAssertEqual(shaft.textureCoordinates.count, 28_495)
        XCTAssertEqual(shaft.indices.count, 167_514)
        XCTAssertEqual(PencilModelGeometry.allVertices.count, 36_015)

        for mesh in [tip, shaft] {
            XCTAssertEqual(mesh.vertices.count, mesh.normals.count)
            XCTAssertEqual(mesh.vertices.count, mesh.textureCoordinates.count)
            XCTAssertEqual(mesh.indices.count % 3, 0)
            XCTAssertTrue(mesh.indices.allSatisfy { $0 < mesh.vertices.count })
            for normal in mesh.normals {
                let length = sqrt(normal.x * normal.x + normal.y * normal.y + normal.z * normal.z)
                XCTAssertEqual(length, 1, accuracy: 0.0001)
            }
            for point in mesh.textureCoordinates {
                XCTAssertTrue(point.x.isFinite && point.y.isFinite)
                XCTAssertGreaterThanOrEqual(point.x, 0)
                XCTAssertLessThanOrEqual(point.x, 1)
                XCTAssertGreaterThanOrEqual(point.y, 0)
                XCTAssertLessThanOrEqual(point.y, 1)
            }
        }
        XCTAssertEqual(tip.indices.count / 3 + shaft.indices.count / 3, 70_076)
        XCTAssertNil(tip.material.textureName)
        XCTAssertEqual(shaft.material.textureName, "apple_pencil_pro_albedo")
        XCTAssertNotNil(shaft.texture)
    }

    func testPencilAssetUsesMillimeterScaleAndSceneKitUVOrigin() {
        let vertices = PencilModelGeometry.allVertices
        XCTAssertEqual(vertices.count, 36_015)
        let maximumZ = vertices.map { $0.z }.max() ?? 0
        XCTAssertEqual(maximumZ, 165.997997, accuracy: 0.01)
        XCTAssertTrue(vertices.allSatisfy {
            abs($0.x) <= 4.46 && abs($0.y) <= 4.46 && $0.z >= 0 && $0.z <= 166.01
        })

        // FBX UVs start at the bottom left. The conversion stores SceneKit's
        // top-left coordinates, so the tip's original V=0.5 becomes V=0.5 and
        // its original V=0 becomes V=1.
        let tipUVs = PencilModelGeometry.tip().textureCoordinates
        XCTAssertTrue(tipUVs.contains { abs($0.y - 1) < 0.0001 })
        XCTAssertTrue(tipUVs.contains { abs($0.y - 0.5) < 0.0001 })
    }

    func testPencilPoseProjectionAndConvexHull() {
        let flat = PencilHoverPoseData(
            location: .zero,
            altitude: 0,
            azimuth: 0,
            hoverDistance: 0.5,
            roll: 1
        )
        let end = PencilPoseTransform.modelPoint(
            SCNVector3(x: 0, y: 0, z: Float(PencilPoseTransform.modelLength)),
            for: flat
        )
        XCTAssertEqual(end.x, 0, accuracy: 0.001)
        XCTAssertEqual(end.y, 166, accuracy: 0.01)
        let direction = PencilPoseTransform.shaftVector(for: flat)
        XCTAssertEqual(direction.dx, 0, accuracy: 0.001)
        XCTAssertEqual(direction.dy, -1, accuracy: 0.001)

        let perpendicular = PencilHoverPoseData(
            location: .zero,
            altitude: .pi / 2,
            azimuth: 0,
            hoverDistance: 0,
            roll: 0
        )
        let perpendicularEnd = PencilPoseTransform.modelPoint(
            SCNVector3(x: 0, y: 0, z: 166),
            for: perpendicular
        )
        XCTAssertEqual(perpendicularEnd.z, 166, accuracy: 0.01)

        let hull = PencilPoseTransform.convexHull([
            CGPoint(x: 0, y: 0),
            CGPoint(x: 10, y: 0),
            CGPoint(x: 10, y: 10),
            CGPoint(x: 0, y: 10),
            CGPoint(x: 5, y: 5)
        ])
        XCTAssertEqual(hull.count, 4)
    }

    func testSceneKitOrthographicProjectionMatchesDeclaredScale() {
        let view = SCNView(frame: CGRect(
            x: 0,
            y: 0,
            width: PencilPoseTransform.viewSize.width,
            height: PencilPoseTransform.viewSize.height
        ))
        let scene = SCNScene()
        let camera = SCNCamera()
        camera.usesOrthographicProjection = true
        camera.orthographicScale = Double(PencilPoseTransform.orthographicSize / 2)
        let cameraNode = SCNNode()
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(x: 0, y: 0, z: 250)
        scene.rootNode.addChildNode(cameraNode)
        cameraNode.look(at: SCNVector3(x: 0, y: 0, z: 0))
        view.scene = scene
        view.pointOfView = cameraNode

        let origin = view.projectPoint(SCNVector3(x: 0, y: 0, z: 0))
        let unit = view.projectPoint(SCNVector3(x: 1, y: 0, z: 0))
        let dx = unit.x - origin.x
        let dy = unit.y - origin.y
        let projectedUnitLength = CGFloat(sqrt(dx * dx + dy * dy))
        XCTAssertEqual(
            projectedUnitLength,
            PencilPoseTransform.pixelsPerUnit,
            accuracy: 0.05
        )
    }

    func testMagneticHoverLimitsAndTopBarContentHeight() {
        let size = CGSize(width: 40, height: 40)
        XCTAssertEqual(
            MagneticHover.offset(for: CGPoint(x: 20, y: 20), velocity: .zero, in: size),
            .zero
        )
        let labelOffset = MagneticHover.offset(
            for: CGPoint(x: 40, y: 20),
            velocity: .zero,
            in: size
        )
        XCTAssertLessThanOrEqual(abs(labelOffset.width), MagneticHover.maximumOffset)
        XCTAssertLessThanOrEqual(abs(labelOffset.height), MagneticHover.maximumOffset)
        let backgroundOffset = MagneticHover.offset(
            for: CGPoint(x: 40, y: 20),
            velocity: .zero,
            in: size,
            maximumOffset: MagneticHover.backgroundMaximumOffset
        )
        XCTAssertLessThanOrEqual(abs(backgroundOffset.width), MagneticHover.backgroundMaximumOffset)
        XCTAssertEqual(
            MagneticHover.offset(for: CGPoint(x: 100, y: 20), velocity: .zero, in: size),
            .zero
        )

        let insets = UIEdgeInsets(top: 20, left: 0, bottom: 34, right: 0)
        XCTAssertEqual(AppTopBarLayout.contentHeight(for: 800, systemInsets: insets), 698)
        XCTAssertEqual(AppTopBarLayout.contentHeight(for: 100, systemInsets: insets), 0)
    }

    func testTopBarBorderIsOpenWithTwoCubicCorners() {
        let rect = CGRect(x: 0, y: 0, width: 400, height: 48)
        let border = AppTopBarBorderShape(cornerRadius: 20).path(in: rect)
        var cubicCorners = 0
        for element in border.elements {
            switch element {
            case .curve(_, _, _):
                cubicCorners += 1
            case .closeSubpath:
                XCTFail("The top-bar border must not close across the top or sides")
            default:
                break
            }
        }
        XCTAssertEqual(cubicCorners, 2)

        let fill = AppTopBarShape(cornerRadius: 20).path(in: rect)
        var fillClosed = false
        for element in fill.elements {
            if case .closeSubpath = element {
                fillClosed = true
            }
        }
        XCTAssertTrue(fillClosed)
    }

    func testDockTrianglesAreRightIsoscelesAndInsideContainer() {
        func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
            sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y))
        }
        let containers = [
            CGSize(width: 1000, height: 600),
            CGSize(width: 600, height: 1000),
            CGSize(width: 200, height: 1000),
            CGSize(width: 1000, height: 200)
        ]
        for container in containers {
            for side in ToolbarDockSide.allCases {
                let vertices = ToolbarDockGeometry.triangleVertices(in: container, side: side)
                XCTAssertEqual(vertices.count, 3)
                guard vertices.count == 3 else { continue }
                let hypotenuse = distance(vertices[0], vertices[1])
                let firstLeg = distance(vertices[0], vertices[2])
                let secondLeg = distance(vertices[1], vertices[2])
                XCTAssertEqual(hypotenuse, min(container.width, container.height), accuracy: 0.01)
                XCTAssertEqual(firstLeg, secondLeg, accuracy: 0.01)
                XCTAssertEqual(hypotenuse, sqrt(2) * firstLeg, accuracy: 0.01)
                let centroid = CGPoint(
                    x: (vertices[0].x + vertices[1].x + vertices[2].x) / 3,
                    y: (vertices[0].y + vertices[1].y + vertices[2].y) / 3
                )
                XCTAssertTrue(ToolbarDockGeometry.triangleContains(centroid, in: container, side: side))
                for vertex in vertices {
                    XCTAssertGreaterThanOrEqual(vertex.x, 0)
                    XCTAssertLessThanOrEqual(vertex.x, container.width)
                    XCTAssertGreaterThanOrEqual(vertex.y, 0)
                    XCTAssertLessThanOrEqual(vertex.y, container.height)
                }
            }
        }
    }

    func testUnrestrictedDragAndReleaseAlwaysSettlesOnEdge() {
        let container = CGSize(width: 1000, height: 600)
        let requested = CGPoint(x: -80, y: 900)
        assertPoint(ToolbarDockGeometry.dragCenter(requested, for: container), requested)

        let points = ToolbarDockGeometry.gripperPoints(center: requested)
        let side = ToolbarDockGeometry.dockSide(forGripperPoints: points, in: container)
        let visible = ToolbarDockGeometry.visibleSize(for: container, dock: side)
        let settled = ToolbarDockGeometry.settledCenter(
            requested,
            for: container,
            visibleSize: visible,
            dock: side
        )
        let bounds = ToolbarDockGeometry.boundsSize(for: visible, dock: side, in: container)
        switch side {
        case .leading:
            XCTAssertEqual(settled.x, ToolbarLayout.edgeMargin + bounds.width / 2, accuracy: 0.01)
        case .trailing:
            XCTAssertEqual(settled.x, container.width - ToolbarLayout.edgeMargin - bounds.width / 2, accuracy: 0.01)
        case .top:
            XCTAssertEqual(settled.y, ToolbarLayout.edgeMargin + bounds.height / 2, accuracy: 0.01)
        case .bottom:
            XCTAssertEqual(settled.y, container.height - ToolbarLayout.edgeMargin - bounds.height / 2, accuracy: 0.01)
        }
        XCTAssertNotEqual(settled, requested)

        let middle = CGPoint(x: 500, y: 300)
        let middleSide = ToolbarDockGeometry.dockSide(for: middle, in: container)
        let middleVisible = ToolbarDockGeometry.visibleSize(for: container, dock: middleSide)
        let middleSettled = ToolbarDockGeometry.settledCenter(
            middle,
            for: container,
            visibleSize: middleVisible,
            dock: middleSide
        )
        XCTAssertNotEqual(middleSettled, middle)
    }

    func testOffscreenReleaseUsesTheCrossedEdge() {
        let container = CGSize(width: 1000, height: 600)
        XCTAssertEqual(
            ToolbarDockGeometry.dockSide(for: CGPoint(x: -100, y: 300), in: container),
            .leading
        )
        XCTAssertEqual(
            ToolbarDockGeometry.dockSide(for: CGPoint(x: 1100, y: 300), in: container),
            .trailing
        )
        XCTAssertEqual(
            ToolbarDockGeometry.dockSide(for: CGPoint(x: 500, y: -100), in: container),
            .top
        )
        XCTAssertEqual(
            ToolbarDockGeometry.dockSide(for: CGPoint(x: 500, y: 700), in: container),
            .bottom
        )
    }

    func testSideDockRotationAndPositionMemory() {
        let container = CGSize(width: 1000, height: 600)
        XCTAssertEqual(ToolbarDockGeometry.rotation(for: .leading, in: container).degrees, 90, accuracy: 0.001)
        XCTAssertEqual(ToolbarDockGeometry.rotation(for: .top, in: container).degrees, 0, accuracy: 0.001)
        let visible = ToolbarDockGeometry.visibleSize(for: container, dock: .leading)
        let center = ToolbarDockGeometry.settledCenter(
            CGPoint(x: 500, y: 300),
            for: container,
            visibleSize: visible,
            dock: .leading
        )
        let bounds = ToolbarDockGeometry.boundsSize(for: visible, dock: .leading, in: container)
        XCTAssertEqual(center.x, ToolbarLayout.edgeMargin + bounds.width / 2, accuracy: 0.01)
        let memory = ToolbarDockPositionMemory(
            containerSize: container,
            center: center,
            visibleSize: visible,
            dock: .leading
        )
        let resized = CGSize(width: 800, height: 1000)
        let resizedCenter = memory.center(for: resized)
        let resizedBounds = ToolbarDockGeometry.boundsSize(
            for: ToolbarDockGeometry.visibleSize(for: resized, dock: .leading),
            dock: .leading,
            in: resized
        )
        XCTAssertEqual(resizedCenter.x, ToolbarLayout.edgeMargin + resizedBounds.width / 2, accuracy: 0.01)
    }

    func testGripperPointsAreSixAndVerticallyCentered() {
        let center = CGPoint(x: 120, y: 240)
        let points = ToolbarDockGeometry.gripperPoints(center: center)
        XCTAssertEqual(points.count, 6)
        let meanX = points.reduce(CGFloat(0)) { $0 + $1.x } / CGFloat(points.count)
        let meanY = points.reduce(CGFloat(0)) { $0 + $1.y } / CGFloat(points.count)
        XCTAssertEqual(meanX, center.x + ToolbarLayout.gripperDotHorizontalOffset, accuracy: 0.01)
        XCTAssertEqual(meanY, center.y, accuracy: 0.01)
        XCTAssertEqual(ToolbarLayout.gripperGridHeight, 21.5, accuracy: 0.01)
    }

    func testVerticalScrollingAndMiniWindowAnimationConstants() {
        let short = CGSize(width: 1000, height: 100)
        XCTAssertTrue(ToolbarLayout.canScroll(for: short))
        XCTAssertEqual(ToolbarLayout.visibleSize(for: short).height, 76, accuracy: 0.01)
        XCTAssertLessThan(FloatingWindowAnimation.duration, 0.22)
        XCTAssertLessThan(FloatingWindowAnimation.openingScale, 0.88)
    }

}
