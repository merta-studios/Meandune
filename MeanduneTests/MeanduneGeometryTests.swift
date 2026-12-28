import XCTest
import UIKit
import SceneKit
import simd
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

    func testGripperHasSixDotsAndExtendedIndependentBackdrop() {
        XCTAssertEqual(ToolbarLayout.gripperDotCount, 6)
        XCTAssertEqual(ToolbarLayout.gripperWidth, 40)
        XCTAssertEqual(ToolbarLayout.sectionHeight, 96)
        XCTAssertGreaterThan(ToolbarLayout.gripperDotHorizontalOffset, 0)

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
        // The lower extension is intentional. It is clipped by the bar shape,
        // while the dot offset has no effect on this backdrop frame.
        XCTAssertGreaterThan(backdropMaxY, ToolbarLayout.naturalHeight - ToolbarLayout.borderInset)
        XCTAssertEqual(ToolbarLayout.gripperBackdropOffset.width, -ToolbarLayout.gripperBackdropLeftExtension)
        XCTAssertEqual(ToolbarLayout.gripperBackdropOffset.height, -ToolbarLayout.gripperBackdropTopExtension)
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

    func testDockTrianglesAndMandatoryEdgeSnap() {
        let container = CGSize(width: 1000, height: 600)
        let leadingPoint = CGPoint(x: 100, y: 300)
        XCTAssertTrue(ToolbarDockGeometry.triangleContains(
            leadingPoint,
            in: container,
            side: .leading
        ))
        XCTAssertFalse(ToolbarDockGeometry.triangleContains(
            CGPoint(x: 500, y: 300),
            in: container,
            side: .leading
        ))
        XCTAssertEqual(
            ToolbarDockGeometry.dockSide(for: leadingPoint, in: container),
            .leading
        )

        let visible = ToolbarDockGeometry.visibleSize(for: container, dock: .leading)
        let bounds = ToolbarDockGeometry.boundsSize(
            for: visible,
            dock: .leading,
            in: container
        )
        XCTAssertTrue(ToolbarDockGeometry.shouldRotate(for: .leading, in: container))
        XCTAssertEqual(bounds.width, visible.height)
        XCTAssertEqual(bounds.height, visible.width)
        let settled = ToolbarDockGeometry.settledCenter(
            CGPoint(x: -900, y: 300),
            for: container,
            visibleSize: visible,
            dock: .leading
        )
        XCTAssertEqual(settled.x, ToolbarLayout.edgeMargin + bounds.width / 2, accuracy: 0.01)
        XCTAssertEqual(settled.y, 300, accuracy: 0.01)

        let topVisible = ToolbarDockGeometry.visibleSize(for: container, dock: .top)
        let top = ToolbarDockGeometry.settledCenter(
            CGPoint(x: 500, y: 300),
            for: container,
            visibleSize: topVisible,
            dock: .top
        )
        XCTAssertEqual(top.y, ToolbarLayout.edgeMargin + topVisible.height / 2, accuracy: 0.01)

        // Active drag is deliberately unrestricted, including beyond an edge.
        let outside = CGPoint(x: -900, y: 900)
        XCTAssertEqual(ToolbarLayout.dragCenter(outside, for: container), outside)
    }

    func testDockPositionMemoryRetainsRotatedEdge() {
        let container = CGSize(width: 1000, height: 600)
        let visible = ToolbarDockGeometry.visibleSize(for: container, dock: .leading)
        let center = ToolbarDockGeometry.settledCenter(
            CGPoint(x: 20, y: 250),
            for: container,
            visibleSize: visible,
            dock: .leading
        )
        let memory = ToolbarPositionMemory(
            containerSize: container,
            center: center,
            requestedCenter: CGPoint(x: 20, y: 250),
            dockSide: .leading
        )
        let resized = CGSize(width: 1200, height: 800)
        let resizedVisible = ToolbarDockGeometry.visibleSize(for: resized, dock: .leading)
        let resizedBounds = ToolbarDockGeometry.boundsSize(
            for: resizedVisible,
            dock: .leading,
            in: resized
        )
        let resizedCenter = memory.center(for: resized)
        XCTAssertEqual(
            resizedCenter.x,
            ToolbarLayout.edgeMargin + resizedBounds.width / 2,
            accuracy: 0.01
        )
    }

    func testFloatingWindowAnimationStartsSmallerAndFinishesFaster() {
        XCTAssertLessThan(FloatingWindowAnimation.duration, 0.22)
        XCTAssertLessThan(FloatingWindowAnimation.openingScale, 0.88)
        XCTAssertEqual(FloatingWindowAnimation.openingScale, 0.72)
    }

    func testPencilReflectionMeshesMatchSuppliedGuide() {
        let tip = PencilReflectionModel.tip
        let shaft = PencilReflectionModel.shaft
        XCTAssertEqual(tip.vertices.count, 183)
        XCTAssertEqual(tip.indices.count, 996)
        XCTAssertEqual(shaft.vertices.count, 745)
        XCTAssertEqual(shaft.indices.count, 4_368)
        XCTAssertEqual(tip.indices.count / 3, 332)
        XCTAssertEqual(shaft.indices.count / 3, 1_456)
        XCTAssertEqual(tip.vertices.map { $0.position.z }.min() ?? 0, -83, accuracy: 0.001)
        XCTAssertEqual(shaft.vertices.map { $0.position.z }.max() ?? 0, 83, accuracy: 0.001)
    }

    func testPencilReflectionGlassInvariantAndRollIndependence() {
        let viewSize = CGSize(width: 800, height: 600)
        let pose = PencilHoverPoseData(
            location: CGPoint(x: 400, y: 300),
            altitude: .pi / 2,
            azimuth: 0,
            hoverDistance: 0,
            roll: 0
        )
        let sample = PencilReflectionTransform.sample(
            for: pose,
            viewSize: viewSize,
            nativeScale: 2,
            pixelSize: CGSize(width: 1600, height: 1200)
        )
        let world = PencilReflectionTransform.worldFromModel(for: sample)
        let projection = PencilReflectionTransform.projection(
            for: sample,
            viewSize: viewSize,
            millimetersPerPoint: 0.1
        )
        let tipWorld = PencilReflectionTransform.worldPoint(
            SIMD3<Float>(x: 0, y: 0, z: -83),
            worldFromModel: world
        )
        let clip = PencilReflectionTransform.clipPoint(tipWorld, projection: projection)
        let screen = PencilReflectionTransform.screenPoint(for: clip, viewSize: viewSize)
        assertPoint(screen, pose.location, accuracy: 0.5)

        var rolledPose = pose
        rolledPose = PencilHoverPoseData(
            location: pose.location,
            altitude: pose.altitude,
            azimuth: pose.azimuth,
            hoverDistance: pose.hoverDistance,
            roll: 1.7
        )
        let rolledSample = PencilReflectionTransform.sample(
            for: rolledPose,
            viewSize: viewSize,
            nativeScale: 2,
            pixelSize: CGSize(width: 1600, height: 1200)
        )
        let rolledWorld = PencilReflectionTransform.worldFromModel(for: rolledSample)
        let originalPoint = PencilReflectionTransform.worldPoint(
            SIMD3<Float>(x: 1, y: 2, z: 3),
            worldFromModel: world
        )
        let rolledPoint = PencilReflectionTransform.worldPoint(
            SIMD3<Float>(x: 1, y: 2, z: 3),
            worldFromModel: rolledWorld
        )
        XCTAssertEqual(originalPoint.x, rolledPoint.x, accuracy: 0.0001)
        XCTAssertEqual(originalPoint.y, rolledPoint.y, accuracy: 0.0001)
        XCTAssertEqual(originalPoint.z, rolledPoint.z, accuracy: 0.0001)
    }

    func testPencilReflectionFogAndConstants() {
        XCTAssertEqual(PencilReflectionTransform.modelScale, 1.045)
        XCTAssertEqual(PencilReflectionTransform.eyeHeight, 1000)
        XCTAssertEqual(PencilReflectionTransform.sessionJumpMillimeters, 45)
        XCTAssertEqual(PencilReflectionTransform.hidden(for: 0), 0)
        XCTAssertEqual(PencilReflectionTransform.hidden(for: 20), 0)
        XCTAssertEqual(PencilReflectionTransform.hidden(for: 90), 0.5, accuracy: 0.0001)
        XCTAssertEqual(PencilReflectionTransform.hidden(for: 160), 1)
        XCTAssertEqual(PencilReflectionTransform.hidden(for: 300), 1)
    }

    func testPencilReflectionSmoothingRateLimit() {
        var component = PencilReflectionSmoothingComponent(0)
        let shown = component.step(
            to: 10,
            dt: 0.1,
            calm: 0.15,
            slack: 0.032,
            patience: 0.08,
            softness: 0.001,
            maximumRate: 3
        )
        XCTAssertEqual(shown, 0.3, accuracy: 0.0001)
        XCTAssertEqual(component.value, shown, accuracy: 0.0001)
    }
}
