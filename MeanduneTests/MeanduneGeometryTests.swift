import XCTest
import UIKit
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
        // The current layout keeps the complete natural-size bar and uses the
        // whole available edge when it does not fit. There is no additional
        // 24-point margin subtracted from the container in this geometry API.
        XCTAssertEqual(ToolbarLayout.naturalWidth, 837)
        XCTAssertEqual(ToolbarLayout.naturalHeight, 104)

        let wide = CGSize(width: 1000, height: 600)
        let narrow = CGSize(width: 400, height: 600)
        XCTAssertEqual(ToolbarLayout.visibleSize(for: wide), CGSize(width: 837, height: 104))
        XCTAssertEqual(ToolbarLayout.visibleSize(for: narrow), CGSize(width: 400, height: 104))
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
        XCTAssertEqual(leading.center(for: resized).x, 430.5, accuracy: 0.01)

        let trailingRequest = CGPoint(x: 1000, y: 100)
        let trailing = ToolbarPositionMemory(
            containerSize: container,
            center: ToolbarLayout.dragCenter(trailingRequest, for: container),
            requestedCenter: trailingRequest
        )
        XCTAssertEqual(trailing.horizontalAnchor, .trailing)
        XCTAssertEqual(trailing.center(for: resized).x, 769.5, accuracy: 0.01)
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

    func testGripperBackdropGeometryAllowsClippedLowerCorner() {
        XCTAssertEqual(ToolbarLayout.gripperDotCount, 6)
        XCTAssertEqual(ToolbarLayout.gripperWidth, 40)
        XCTAssertEqual(ToolbarLayout.sectionHeight, 96)

        // The raw backdrop deliberately extends below the section so the
        // parent toolbar's rounded clip can cut it at the lower corner. Its
        // horizontal bounds still stay inside the bar; the border is a separate
        // sibling and remains above the clipped backdrop.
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
        XCTAssertEqual(
            backdropMaxY,
            ToolbarLayout.naturalHeight + ToolbarLayout.gripperPadding,
            accuracy: 0.01
        )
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

    func testPencilReflectionMeshesHaveCompleteValidGeometry() {
        let tip = PencilReflectionModel.tip
        let shaft = PencilReflectionModel.shaft
        XCTAssertEqual(tip.vertices.count, 183)
        XCTAssertEqual(tip.indices.count, 996)
        XCTAssertEqual(shaft.vertices.count, 745)
        XCTAssertEqual(shaft.indices.count, 4_368)

        for mesh in [tip, shaft] {
            XCTAssertEqual(mesh.indices.count % 3, 0)
            XCTAssertTrue(mesh.indices.allSatisfy { Int($0) < mesh.vertices.count })
            for vertex in mesh.vertices {
                let length = sqrt(
                    vertex.normal.x * vertex.normal.x
                        + vertex.normal.y * vertex.normal.y
                        + vertex.normal.z * vertex.normal.z
                )
                XCTAssertEqual(length, 1, accuracy: 0.0001)
                XCTAssertTrue(vertex.position.x.isFinite)
                XCTAssertTrue(vertex.position.y.isFinite)
                XCTAssertTrue(vertex.position.z.isFinite)
            }
        }
        XCTAssertEqual(tip.indices.count / 3 + shaft.indices.count / 3, 1_788)
    }

    func testPencilReflectionUsesOriginalMillimeterCoordinates() {
        let sample = PencilReflectionSample(
            tip: SIMD3<Float>(x: 10, y: 20, z: 5),
            lean: SIMD3<Float>(x: 0, y: 0, z: 1),
            height: 5
        )
        let world = PencilReflectionTransform.worldFromModel(for: sample)
        let center = PencilReflectionTransform.worldPoint(
            SIMD3<Float>(x: 0, y: 0, z: PencilReflectionTransform.sphereCenterZ),
            worldFromModel: world
        )
        XCTAssertEqual(center.x, sample.tip.x, accuracy: 0.001)
        XCTAssertEqual(center.y, sample.tip.y, accuracy: 0.001)
        XCTAssertEqual(
            center.z,
            sample.tip.z + PencilReflectionTransform.tipGapMillimeters
                + PencilReflectionTransform.modelScale
                * PencilReflectionTransform.sphereRadius,
            accuracy: 0.001
        )

        let viewSize = CGSize(width: 400, height: 800)
        let mmPerPoint = PencilReflectionTransform.millimetersPerPoint(
            nativeScale: 2,
            pixelSize: CGSize(width: 800, height: 1600)
        )
        let projection = PencilReflectionTransform.projection(
            for: sample,
            viewSize: viewSize,
            millimetersPerPoint: mmPerPoint
        )
        let clip = PencilReflectionTransform.clipPoint(
            SIMD3<Float>(x: 10, y: 20, z: 0),
            projection: projection
        )
        XCTAssertEqual(clip.w, 1, accuracy: 0.0001)
        let point = PencilReflectionTransform.screenPoint(for: clip, viewSize: viewSize)
        XCTAssertEqual(point.x, viewSize.width / 2 + 10 / mmPerPoint, accuracy: 0.01)
        XCTAssertEqual(point.y, viewSize.height / 2 - 20 / mmPerPoint, accuracy: 0.01)
    }

    func testPencilReflectionProjectionFollowsEyeRayToGlass() {
        let sample = PencilReflectionSample(
            tip: SIMD3<Float>(x: 10, y: 20, z: 5),
            lean: SIMD3<Float>(x: 0, y: 0, z: 1),
            height: 5
        )
        let viewSize = CGSize(width: 400, height: 800)
        let millimetersPerPoint = CGFloat(0.1)
        let projection = PencilReflectionTransform.projection(
            for: sample,
            viewSize: viewSize,
            millimetersPerPoint: millimetersPerPoint
        )
        // The renderer's virtual eye is below the glass at z = -1000. For
        // every model depth, the projected screen point must be the
        // intersection of the eye-to-model ray with z = 0, not merely a point
        // that happens to look correct at z = 0.
        let eye = SIMD3<Float>(
            x: 10,
            y: 20,
            z: -PencilReflectionTransform.eyeHeight
        )
        let heights: [Float] = [5, 20, 100, -10]
        for height in heights {
            let world = SIMD3<Float>(x: 30, y: 50, z: height)
            let ray = world - eye
            let rayParameter = -eye.z / ray.z
            let glassIntersection = eye + ray * rayParameter
            let clip = PencilReflectionTransform.clipPoint(
                world,
                projection: projection
            )
            let actual = PencilReflectionTransform.screenPoint(
                for: clip,
                viewSize: viewSize
            )
            let expected = CGPoint(
                x: viewSize.width / 2 + CGFloat(glassIntersection.x) / millimetersPerPoint,
                y: viewSize.height / 2 - CGFloat(glassIntersection.y) / millimetersPerPoint
            )
            assertPoint(actual, expected, accuracy: 0.01)
        }
    }

    func testPencilReflectionFogAndRollIndependence() {
        XCTAssertEqual(PencilReflectionTransform.hidden(for: 0), 0, accuracy: 0.0001)
        XCTAssertEqual(PencilReflectionTransform.hidden(for: 20), 0, accuracy: 0.0001)
        // Ordinary pencil geometry must not disappear through distance fog.
        XCTAssertEqual(PencilReflectionTransform.hidden(for: 160), 0, accuracy: 0.0001)
        XCTAssertEqual(PencilReflectionTransform.hidden(for: 1200), 1, accuracy: 0.0001)
        let pose = PencilHoverPoseData(
            location: .zero,
            altitude: .pi / 3,
            azimuth: 0.4,
            hoverDistance: 0.5,
            roll: 0
        )
        var rolled = pose
        rolled = PencilHoverPoseData(
            location: pose.location,
            altitude: pose.altitude,
            azimuth: pose.azimuth,
            hoverDistance: pose.hoverDistance,
            roll: 2.5
        )
        let size = CGSize(width: 400, height: 800)
        let pixels = CGSize(width: 800, height: 1600)
        let first = PencilReflectionTransform.sample(
            for: pose, viewSize: size, nativeScale: 2, pixelSize: pixels
        )
        let second = PencilReflectionTransform.sample(
            for: rolled, viewSize: size, nativeScale: 2, pixelSize: pixels
        )
        XCTAssertEqual(first.lean.x, second.lean.x, accuracy: 0.0001)
        XCTAssertEqual(first.lean.y, second.lean.y, accuracy: 0.0001)
        XCTAssertEqual(first.lean.z, second.lean.z, accuracy: 0.0001)
    }

    func testPencilReflectionSampleSanitizesInvalidHoverGeometry() {
        let invalidPose = PencilHoverPoseData(
            location: CGPoint(x: .nan, y: .infinity),
            altitude: .nan,
            azimuth: .infinity,
            hoverDistance: .nan,
            roll: .infinity
        )
        let safePose = invalidPose.sanitizedForRendering
        XCTAssertTrue(safePose.altitude.isFinite)
        XCTAssertTrue(safePose.azimuth.isFinite)
        XCTAssertTrue(safePose.hoverDistance.isFinite)
        XCTAssertTrue(safePose.roll.isFinite)

        let viewSize = CGSize(width: 400, height: 800)
        let sample = PencilReflectionTransform.sample(
            for: invalidPose,
            viewSize: viewSize,
            nativeScale: 2,
            pixelSize: CGSize(width: 800, height: 1600)
        )
        XCTAssertTrue(sample.tip.x.isFinite)
        XCTAssertTrue(sample.tip.y.isFinite)
        XCTAssertTrue(sample.tip.z.isFinite)
        XCTAssertTrue(sample.lean.x.isFinite)
        XCTAssertTrue(sample.lean.y.isFinite)
        XCTAssertTrue(sample.lean.z.isFinite)
        XCTAssertEqual(sample.height, 0, accuracy: 0.0001)

        let invalidClip = SIMD4<Float>(x: .nan, y: 0, z: 0, w: 1)
        XCTAssertEqual(
            PencilReflectionTransform.screenPoint(for: invalidClip, viewSize: viewSize),
            .zero
        )
    }

    func testPencilReflectionFlatSideStaysUp() {
        let axes = [
            SIMD3<Float>(x: 0.4, y: -0.2, z: 0.8),
            SIMD3<Float>(x: -0.5, y: 0.3, z: 0.7),
            SIMD3<Float>(x: 0.2, y: 0.6, z: 0.4)
        ]
        for rawAxis in axes {
            let sample = PencilReflectionSample(
                tip: .zero,
                lean: rawAxis,
                height: 0
            )
            let world = PencilReflectionTransform.worldFromModel(for: sample)
            let x = SIMD3<Float>(
                x: world.columns.0.x,
                y: world.columns.0.y,
                z: world.columns.0.z
            )
            let length = sqrt(x.x * x.x + x.y * x.y + x.z * x.z)
            XCTAssertGreaterThan(length, 0)
            // Local -x is the model's flat side. Its screen-up component must
            // not flip when the pencil changes heading.
            let flatSideY = -x.y / length
            XCTAssertGreaterThanOrEqual(flatSideY, -0.0001)
        }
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
        // The top bar is 64 points high; safe-area insets remain subtracted.
        XCTAssertEqual(AppTopBarLayout.height, 64, accuracy: 0.01)
        XCTAssertEqual(AppTopBarLayout.contentHeight(for: 800, systemInsets: insets), 682)
        XCTAssertEqual(AppTopBarLayout.contentHeight(for: 100, systemInsets: insets), 0)
    }

    func testTopBarBorderIsOpenWithTwoCubicCorners() {
        let rect = CGRect(x: 0, y: 0, width: 400, height: AppTopBarLayout.height)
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
            XCTAssertEqual(
                settled.y,
                container.height - ToolbarLayout.bottomDockEdgeMargin - bounds.height / 2,
                accuracy: 0.01
            )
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

    func testGripperPointsRotateAndStayCenteredInSideDock() {
        let container = CGSize(width: 1000, height: 600)
        let visible = ToolbarDockGeometry.visibleSize(for: container, dock: .leading)
        let toolbarCenter = CGPoint(x: 100, y: 300)
        let gripperCenter = ToolbarDockGeometry.gripperCenter(
            forToolbarCenter: toolbarCenter,
            visibleSize: visible,
            dock: .leading,
            in: container
        )
        let points = ToolbarDockGeometry.gripperPoints(
            center: gripperCenter,
            dock: .leading,
            in: container
        )
        XCTAssertEqual(points.count, 6)
        let columnOffset = (ToolbarLayout.gripperDotSize + ToolbarLayout.gridSpacing) / 2
        let rowOffset = ToolbarLayout.gripperDotSize + ToolbarLayout.gridSpacing
        // The complete gripper rotates with the side-docked bar. Its centroid
        // remains exactly at the gripper center, including the cross axis.
        assertPoint(
            points[0],
            CGPoint(x: gripperCenter.x + rowOffset, y: gripperCenter.y - columnOffset)
        )
        assertPoint(
            points[5],
            CGPoint(x: gripperCenter.x - rowOffset, y: gripperCenter.y + columnOffset)
        )
        let mean = CGPoint(
            x: points.reduce(CGFloat(0)) { $0 + $1.x } / CGFloat(points.count),
            y: points.reduce(CGFloat(0)) { $0 + $1.y } / CGFloat(points.count)
        )
        assertPoint(mean, gripperCenter)
    }

    func testGripperInputOffsetRoundTripsThroughQuarterTurn() {
        let container = CGSize(width: 1000, height: 600)
        let localOffset = CGSize(width: 7, height: -11)
        for dock in ToolbarDockSide.allCases {
            let screenOffset = ToolbarDockGeometry.rotatedOffset(
                localOffset,
                dock: dock,
                in: container
            )
            let restored = ToolbarDockGeometry.inverseRotatedOffset(
                screenOffset,
                dock: dock,
                in: container
            )
            XCTAssertEqual(restored.width, localOffset.width, accuracy: 0.001)
            XCTAssertEqual(restored.height, localOffset.height, accuracy: 0.001)
        }
    }

    func testDockSelectionUsesMostGripperDotsInsteadOfCentroid() {
        let container = CGSize(width: 1000, height: 600)
        // Four dots are in the leading triangle and two in the trailing one.
        // Their centroid is outside both triangles; counting only the centroid
        // would incorrectly choose the top edge.
        let points = [
            CGPoint(x: 20, y: 100),
            CGPoint(x: 20, y: 200),
            CGPoint(x: 20, y: 300),
            CGPoint(x: 20, y: 400),
            CGPoint(x: 980, y: 100),
            CGPoint(x: 980, y: 500)
        ]
        XCTAssertEqual(
            ToolbarDockGeometry.dockSide(forGripperPoints: points, in: container),
            .leading
        )
    }

    func testPositionMemoryUsesNewSafeAreaInsets() {
        let container = CGSize(width: 1000, height: 600)
        let oldInsets = UIEdgeInsets(top: 20, left: 30, bottom: 40, right: 70)
        let visible = ToolbarDockGeometry.visibleSize(
            for: container,
            dock: .top,
            safeAreaInsets: oldInsets
        )
        let center = ToolbarDockGeometry.initialCenter(
            for: container,
            dock: .top,
            safeAreaInsets: oldInsets
        )
        let memory = ToolbarDockPositionMemory(
            containerSize: container,
            center: center,
            visibleSize: visible,
            dock: .top,
            safeAreaInsets: oldInsets
        )
        let resized = CGSize(width: 800, height: 700)
        let newInsets = UIEdgeInsets(top: 50, left: 10, bottom: 20, right: 90)
        let updated = memory.center(for: resized, safeAreaInsets: newInsets)
        let expectedVisible = ToolbarDockGeometry.visibleSize(
            for: resized,
            dock: .top,
            safeAreaInsets: newInsets
        )
        let expected = ToolbarDockGeometry.center(
            forTravelRatio: 0.5,
            dock: .top,
            in: resized,
            visibleSize: expectedVisible,
            safeAreaInsets: newInsets
        )
        assertPoint(updated, expected)
        assertPoint(
            updated,
            ToolbarDockGeometry.initialCenter(
                for: resized,
                dock: .top,
                safeAreaInsets: newInsets
            )
        )
        XCTAssertNotEqual(updated, memory.center(for: resized))
    }

    func testVerticalScrollingAndMiniWindowAnimationConstants() {
        let short = CGSize(width: 1000, height: 100)
        XCTAssertTrue(ToolbarLayout.canScroll(for: short))
        XCTAssertEqual(ToolbarLayout.visibleSize(for: short).height, 100, accuracy: 0.01)
        XCTAssertLessThan(FloatingWindowAnimation.duration, 0.22)
        XCTAssertLessThan(FloatingWindowAnimation.openingScale, 0.88)
    }

    func testSideDockCompactsHistoryWithoutChangingHorizontalLayout() {
        let horizontalWidth = ToolbarLayout.gripperSectionWidth(for: false)
        let sideWidth = ToolbarLayout.gripperSectionWidth(for: true)
        XCTAssertEqual(
            horizontalWidth - sideWidth,
            ToolbarLayout.historySectionWidth - ToolbarLayout.historyButtonSize
                + ToolbarLayout.sideDockHistoryDividerGap,
            accuracy: 0.01
        )
        XCTAssertEqual(ToolbarLayout.gripperSectionWidth, horizontalWidth)
    }

    func testPositionMemoryUsesUpdatedNaturalWidth() {
        let container = CGSize(width: 1000, height: 1000)
        let oldWidth = ToolbarLayout.naturalWidth
        let newWidth = ToolbarLayout.naturalWidth(
            forToolPageWidth: ToolbarLayout.emptyMainToolPageWidth,
            verticalDock: true
        )
        let oldVisible = ToolbarDockGeometry.visibleSize(
            for: container,
            dock: .leading,
            naturalWidth: oldWidth
        )
        let oldCenter = ToolbarDockGeometry.settledCenter(
            CGPoint(x: 100, y: 180),
            for: container,
            visibleSize: oldVisible,
            dock: .leading
        )
        let memory = ToolbarDockPositionMemory(
            containerSize: container,
            center: oldCenter,
            visibleSize: oldVisible,
            dock: .leading,
            naturalWidth: oldWidth
        )
        let ratio = ToolbarDockGeometry.travelRatio(
            for: oldCenter,
            in: container,
            visibleSize: oldVisible,
            dock: .leading
        )
        let newVisible = ToolbarDockGeometry.visibleSize(
            for: container,
            dock: .leading,
            naturalWidth: newWidth
        )
        let expected = ToolbarDockGeometry.center(
            forTravelRatio: ratio,
            dock: .leading,
            in: container,
            visibleSize: newVisible
        )
        assertPoint(memory.withNaturalWidth(newWidth).center(for: container), expected)
    }

    func testWidthChangesKeepGripperAnchor() {
        let container = CGSize(width: 1000, height: 1000)
        let oldNaturalWidth = ToolbarLayout.naturalWidth
        for dock in ToolbarDockSide.allCases {
            let oldVisible = ToolbarDockGeometry.visibleSize(
                for: container,
                dock: dock,
                naturalWidth: oldNaturalWidth
            )
            let oldCenter = ToolbarDockGeometry.settledCenter(
                CGPoint(x: 500, y: 500),
                for: container,
                visibleSize: oldVisible,
                dock: dock
            )
            let oldGripper = ToolbarDockGeometry.gripperCenter(
                forToolbarCenter: oldCenter,
                visibleSize: oldVisible,
                dock: dock,
                in: container
            )
            let oldBounds = ToolbarDockGeometry.boundsSize(
                for: oldVisible,
                dock: dock,
                in: container
            )
            let memory = ToolbarDockPositionMemory(
                containerSize: container,
                center: oldCenter,
                visibleSize: oldVisible,
                dock: dock,
                naturalWidth: oldNaturalWidth
            )
            for newWidth in [oldNaturalWidth - 120, oldNaturalWidth + 120] {
                let newVisible = ToolbarDockGeometry.visibleSize(
                    for: container,
                    dock: dock,
                    naturalWidth: newWidth
                )
                let newCenter = memory.centerPreservingGripper(for: newWidth)
                let newGripper = ToolbarDockGeometry.gripperCenter(
                    forToolbarCenter: newCenter,
                    visibleSize: newVisible,
                    dock: dock,
                    in: container
                )
                assertPoint(newGripper, oldGripper)
                let newBounds = ToolbarDockGeometry.boundsSize(
                    for: newVisible,
                    dock: dock,
                    in: container
                )
                // The edge containing the gripper stays fixed; only the
                // opposite/right edge changes with the variable width.
                switch dock {
                case .top, .bottom:
                    XCTAssertEqual(
                        newCenter.x - newBounds.width / 2,
                        oldCenter.x - oldBounds.width / 2,
                        accuracy: 0.01
                    )
                    XCTAssertEqual(
                        (newCenter.x + newBounds.width / 2)
                            - (oldCenter.x + oldBounds.width / 2),
                        newBounds.width - oldBounds.width,
                        accuracy: 0.01
                    )
                case .leading, .trailing:
                    XCTAssertEqual(
                        newCenter.y - newBounds.height / 2,
                        oldCenter.y - oldBounds.height / 2,
                        accuracy: 0.01
                    )
                    XCTAssertEqual(
                        (newCenter.y + newBounds.height / 2)
                            - (oldCenter.y + oldBounds.height / 2),
                        newBounds.height - oldBounds.height,
                        accuracy: 0.01
                    )
                }
            }
        }
    }

}
