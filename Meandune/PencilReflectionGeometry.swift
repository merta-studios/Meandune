import SwiftUI
import Foundation
import UIKit
import QuartzCore
import simd

/// The original, centered millimeter model used by BESCHREIBUNG_Schatten.md.
/// The two PNC2 resources were generated from the supplied Apple Pencil Pro
/// FBX; unlike the high-resolution display mesh, these are the exact low-poly
/// reflection meshes described by the document.
struct PencilReflectionVertex {
    let position: SIMD3<Float>
    let normal: SIMD3<Float>
}

struct PencilReflectionMesh {
    let vertices: [PencilReflectionVertex]
    let indices: [UInt16]
    let isTip: Bool
}

enum PencilReflectionModel {
    private struct Reader {
        let data: Data
        var offset = 0

        mutating func readUInt16() -> UInt16 {
            precondition(offset + 2 <= data.count, "Truncated PNC2 asset")
            let value = UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
            offset += 2
            return value
        }

        mutating func readFloat() -> Float {
            // Read each half separately. Two mutating reads in one expression
            // must not depend on operand evaluation order.
            let low = readUInt16()
            let high = readUInt16()
            let bits = UInt32(low) | (UInt32(high) << 16)
            return Float(bitPattern: bits)
        }

        mutating func readVector() -> SIMD3<Float> {
            // Keep each read separate: Swift does not guarantee evaluation
            // order for mutating function arguments.
            let x = readFloat()
            let y = readFloat()
            let z = readFloat()
            return SIMD3<Float>(x: x, y: y, z: z)
        }

        mutating func readMagic() -> Bool {
            let magic = Array("PNC2".utf8)
            guard offset + magic.count <= data.count else { return false }
            for (index, byte) in magic.enumerated() where data[offset + index] != byte {
                return false
            }
            offset += magic.count
            return true
        }

        mutating func readMesh(isTip: Bool) -> PencilReflectionMesh {
            let vertexCount = Int(readUInt16())
            let indexCount = Int(readUInt16())
            guard vertexCount > 0, indexCount > 0, indexCount % 3 == 0 else {
                fatalError("Invalid PNC2 mesh counts")
            }
            guard vertexCount <= data.count / 24, indexCount <= data.count / 2 else {
                fatalError("Invalid PNC2 asset size")
            }
            var vertices: [PencilReflectionVertex] = []
            vertices.reserveCapacity(vertexCount)
            for _ in 0..<vertexCount {
                let position = readVector()
                let normal = readVector()
                vertices.append(PencilReflectionVertex(position: position, normal: normal))
            }
            var indices: [UInt16] = []
            indices.reserveCapacity(indexCount)
            for _ in 0..<indexCount {
                indices.append(readUInt16())
            }
            guard indices.allSatisfy({ Int($0) < vertexCount }) else {
                fatalError("PNC2 index is out of range")
            }
            return PencilReflectionMesh(vertices: vertices, indices: indices, isTip: isTip)
        }

        var isAtEnd: Bool { offset == data.count }
    }

    private static func load(_ name: String, isTip: Bool) -> PencilReflectionMesh {
        guard let url = Bundle.main.url(forResource: name, withExtension: "bin") else {
            fatalError("Missing bundled \(name).bin resource")
        }
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            fatalError("Unable to read \(name).bin: \(error)")
        }
        var reader = Reader(data: data)
        guard reader.readMagic() else {
            fatalError("Invalid \(name).bin header")
        }
        let mesh = reader.readMesh(isTip: isTip)
        guard reader.isAtEnd else {
            fatalError("Unexpected trailing data in \(name).bin")
        }
        return mesh
    }

    static let tip = load("PencilReflectionTip", isTip: true)
    // The FBX triangles are ordered back-to-front. Drawing the shaft first and
    // then the tip preserves that order without a depth buffer, as specified.
    static let shaft = load("PencilReflectionShaft", isTip: false)
    static var backToFrontMeshes: [PencilReflectionMesh] { [shaft, tip] }
}

struct PencilReflectionSample {
    /// World millimeters relative to the center of the content view. World y
    /// points up; UIKit's location y points down.
    let tip: SIMD3<Float>
    let lean: SIMD3<Float>
    let height: Float
}

enum PencilReflectionTransform {
    static let modelScale: Float = 1.045
    static let eyeHeight: Float = 1000
    static let maximumHoverHeight: Float = 20
    static let sphereCenterZ: Float = -82.32
    static let sphereRadius: Float = 0.68
    static let fogStart: Float = 20
    static let fogEnd: Float = 160
    static let sessionJumpMillimeters: Float = 45

    static func ppi(for pixelSize: CGSize) -> CGFloat {
        min(pixelSize.width, pixelSize.height) < 1600 ? 326 : 264
    }

    static func millimetersPerPoint(
        nativeScale: CGFloat,
        pixelSize: CGSize
    ) -> CGFloat {
        25.4 * nativeScale / ppi(for: pixelSize)
    }

    private static func clamp(_ value: Float, lower: Float, upper: Float) -> Float {
        min(max(value, lower), upper)
    }

    private static func normalized(_ vector: SIMD3<Float>) -> SIMD3<Float> {
        let length = simd_length(vector)
        guard length > 0.000001 else { return SIMD3<Float>(x: 0, y: 0, z: 1) }
        return vector / length
    }

    static func smoothstep(
        _ edge0: Float,
        _ edge1: Float,
        _ value: Float
    ) -> Float {
        guard edge1 > edge0 else { return value >= edge1 ? 1 : 0 }
        let t = clamp((value - edge0) / (edge1 - edge0), lower: 0, upper: 1)
        return t * t * (3 - 2 * t)
    }

    static func sample(
        for pose: PencilHoverPoseData,
        viewSize: CGSize,
        nativeScale: CGFloat,
        pixelSize: CGSize
    ) -> PencilReflectionSample {
        let mmPerPoint = millimetersPerPoint(
            nativeScale: nativeScale,
            pixelSize: pixelSize
        )
        let height = clamp(Float(pose.hoverDistance), lower: 0, upper: 1) * maximumHoverHeight
        let centeredX = (pose.location.x - viewSize.width / 2) * mmPerPoint
        let centeredY = (viewSize.height / 2 - pose.location.y) * mmPerPoint
        let altitude = min(max(Float(pose.altitude), 0), Float.pi / 2)
        let azimuth = pose.azimuth.isFinite ? Float(pose.azimuth) : 0
        // UIKit altitude is measured from the screen plane. lean.length is
        // sin(90° - altitude), hence cos(altitude), and is zero perpendicular.
        let leanLength = cos(altitude)
        var lean = SIMD3<Float>(
            x: leanLength * cos(azimuth),
            y: -leanLength * sin(azimuth),
            z: 0
        )
        let leanLengthSquared = lean.x * lean.x + lean.y * lean.y
        if leanLengthSquared > 0.999 * 0.999 {
            let factor = 0.999 / sqrt(leanLengthSquared)
            lean.x *= factor
            lean.y *= factor
        }
        lean.z = sqrt(max(0, 1 - (lean.x * lean.x + lean.y * lean.y)))
        return PencilReflectionSample(
            tip: SIMD3<Float>(x: Float(centeredX), y: Float(centeredY), z: height),
            lean: lean,
            height: height
        )
    }

    /// Searches the 360 one-degree headings exactly as specified. Strictly
    /// greater scores keep the first heading when two scores tie.
    private static func bestHeading(for axis: SIMD3<Float>) -> SIMD3<Float> {
        var bestScore = -Float.infinity
        var bestTwist: Float = 0
        for degree in 0..<360 {
            let phi = Float(degree) * Float.pi / 180
            let heading = SIMD3<Float>(x: cos(phi), y: -sin(phi), z: 0)
            let fold = simd_dot(heading, axis) / (1 + axis.z)
            let x = heading - fold * (axis + SIMD3<Float>(x: 0, y: 0, z: 1))
            let score = -simd_dot(heading, axis) + 0.0001 * (-x.y)
            if score > bestScore {
                bestScore = score
                bestTwist = phi
            }
        }
        return SIMD3<Float>(x: cos(bestTwist), y: -sin(bestTwist), z: 0)
    }

    /// Columns are (S*x, S*y, S*a, origin), with the model's original z axis
    /// running from -83 to +83 and its flat side on -x.
    static func worldFromModel(for sample: PencilReflectionSample) -> simd_float4x4 {
        let axis = normalized(sample.lean)
        let heading = bestHeading(for: axis)
        let fold = simd_dot(heading, axis) / (1 + axis.z)
        let x = normalized(heading - fold * (axis + SIMD3<Float>(x: 0, y: 0, z: 1)))
        let y = normalized(simd_cross(axis, x))
        let center = sample.tip + SIMD3<Float>(
            x: 0,
            y: 0,
            z: modelScale * sphereRadius
        )
        let origin = center - (modelScale * sphereCenterZ) * axis
        var matrix = simd_float4x4()
        matrix.columns.0 = SIMD4<Float>(
            x: modelScale * x.x,
            y: modelScale * x.y,
            z: modelScale * x.z,
            w: 0
        )
        matrix.columns.1 = SIMD4<Float>(
            x: modelScale * y.x,
            y: modelScale * y.y,
            z: modelScale * y.z,
            w: 0
        )
        matrix.columns.2 = SIMD4<Float>(
            x: modelScale * axis.x,
            y: modelScale * axis.y,
            z: modelScale * axis.z,
            w: 0
        )
        matrix.columns.3 = SIMD4<Float>(
            x: origin.x,
            y: origin.y,
            z: origin.z,
            w: 1
        )
        return matrix
    }

    /// Projection columns are transcribed directly from the supplied guide.
    /// With the shader eye at z=-1000, clip.w=1+z/1000 and the x/y shift give
    /// the intersection with the glass. At z=0 the projected point is exactly
    /// the original x/y point, which is the required reflection invariant.
    static func projection(
        for sample: PencilReflectionSample,
        viewSize: CGSize,
        millimetersPerPoint: CGFloat
    ) -> simd_float4x4 {
        let sx = Float(viewSize.width * millimetersPerPoint)
        let sy = Float(viewSize.height * millimetersPerPoint)
        guard sx > 0, sy > 0 else { return simd_float4x4() }
        let eye = SIMD3<Float>(x: sample.tip.x, y: sample.tip.y, z: eyeHeight)
        let shiftX = (2 / eye.z) * eye.x / sx
        let shiftY = (2 / eye.z) * eye.y / sy
        let depth = (1 + 300 / eye.z) / 320
        var matrix = simd_float4x4()
        matrix.columns.0 = SIMD4<Float>(x: 2 / sx, y: 0, z: 0, w: 0)
        matrix.columns.1 = SIMD4<Float>(x: 0, y: 2 / sy, z: 0, w: 0)
        matrix.columns.2 = SIMD4<Float>(
            x: shiftX,
            y: shiftY,
            z: depth,
            w: 1 / eye.z
        )
        matrix.columns.3 = SIMD4<Float>(x: 0, y: 0, z: 20 * depth, w: 1)
        return matrix
    }

    static func worldPoint(
        _ modelPoint: SIMD3<Float>,
        worldFromModel: simd_float4x4
    ) -> SIMD3<Float> {
        let transformed = worldFromModel * SIMD4<Float>(
            x: modelPoint.x,
            y: modelPoint.y,
            z: modelPoint.z,
            w: 1
        )
        return SIMD3<Float>(x: transformed.x, y: transformed.y, z: transformed.z)
    }

    static func clipPoint(
        _ worldPoint: SIMD3<Float>,
        projection: simd_float4x4
    ) -> SIMD4<Float> {
        projection * SIMD4<Float>(x: worldPoint.x, y: worldPoint.y, z: worldPoint.z, w: 1)
    }

    static func screenPoint(
        for clip: SIMD4<Float>,
        viewSize: CGSize
    ) -> CGPoint {
        guard abs(clip.w) > 0.000001 else { return .zero }
        let ndcX = CGFloat(clip.x / clip.w)
        let ndcY = CGFloat(clip.y / clip.w)
        return CGPoint(
            x: (ndcX * 0.5 + 0.5) * viewSize.width,
            y: (0.5 - ndcY * 0.5) * viewSize.height
        )
    }

    static func hidden(for worldHeight: Float) -> Float {
        // The guide's start/end values are constant at every hover height;
        // keep the five-millimeter minimum explicit for future adjustments.
        let h = clamp(sampleHeightForFog(worldHeight), lower: 0, upper: 1)
        let start = fogStart + (fogStart - fogStart) * h
        let end = max(start + 5, fogEnd + (fogEnd - fogEnd) * h)
        return smoothstep(start, end, worldHeight)
    }

    private static func sampleHeightForFog(_ height: Float) -> Float {
        height / maximumHoverHeight
    }

    private static func baseColor(for modelPosition: SIMD3<Float>, isTip: Bool) -> SIMD3<Float> {
        if isTip || modelPosition.z < -74.48 {
            return SIMD3<Float>(x: 0.8796, y: 0.8879, z: 0.9131)
        }
        return SIMD3<Float>(x: 0.9131, y: 0.9216, z: 0.9387)
    }

    /// Linear-light shader calculation from section 7 of the guide. The text
    /// decal is intentionally omitted, as allowed by the guide.
    static func lightColor(
        normal: SIMD3<Float>,
        modelPosition: SIMD3<Float>,
        worldPosition: SIMD3<Float>,
        worldFromModel: simd_float4x4,
        sample: PencilReflectionSample,
        isTip: Bool
    ) -> SIMD3<Float> {
        let xAxis = normalized(SIMD3<Float>(
            x: worldFromModel.columns.0.x,
            y: worldFromModel.columns.0.y,
            z: worldFromModel.columns.0.z
        ))
        let yAxis = normalized(SIMD3<Float>(
            x: worldFromModel.columns.1.x,
            y: worldFromModel.columns.1.y,
            z: worldFromModel.columns.1.z
        ))
        let axis = normalized(SIMD3<Float>(
            x: worldFromModel.columns.2.x,
            y: worldFromModel.columns.2.y,
            z: worldFromModel.columns.2.z
        ))
        let worldNormal = normalized(
            xAxis * normal.x + yAxis * normal.y + axis * normal.z
        )
        // This is the shader eye from the guide, not the positive eyeHeight
        // used by the projection matrix.
        let eye = SIMD3<Float>(x: sample.tip.x, y: sample.tip.y, z: -eyeHeight)
        let view = normalized(eye - worldPosition)
        let front = normalized(
            view - 0.9 * simd_dot(view, axis) * axis
        )
        let above = SIMD3<Float>(x: 0, y: 1, z: 0) - axis.y * axis
        let lightDirection = normalized(
            front + 1.4 * (above - simd_dot(above, front) * front)
        )
        let diffuse = pow(
            clamp((simd_dot(worldNormal, lightDirection) + 0.42) / 1.42, lower: 0, upper: 1),
            1.25
        )
        let light = 0.13 + 0.80 * diffuse
        let halfVector = normalized(view + lightDirection)
        let sheen = 0.08 * pow(clamp(simd_dot(worldNormal, halfVector), lower: 0, upper: 1), 28)
        let edge = 0.12 * pow(1 - clamp(simd_dot(worldNormal, view), lower: 0, upper: 1), 4)
        var color = baseColor(for: modelPosition, isTip: isTip) * light
        color += SIMD3<Float>(x: sheen + edge, y: sheen + edge, z: sheen + edge)

        if modelPosition.z >= -74.8 && modelPosition.z <= -74.2 {
            let xyLength = sqrt(
                modelPosition.x * modelPosition.x + modelPosition.y * modelPosition.y
            )
            let depth = 2.434 + 0.2186 * (modelPosition.z + 74.799) - xyLength
            color *= 1 - 0.85 * smoothstep(0.02, 0.12, depth)
        }
        return color
    }
}

struct PencilReflectionSmoothingComponent {
    var value: Float
    private var pull: Float = 0
    private var tension: Float = 0

    init(_ value: Float) {
        self.value = value
    }

    mutating func step(
        to target: Float,
        dt: Float,
        calm: Float,
        slack: Float,
        patience: Float,
        softness: Float,
        maximumRate: Float? = nil
    ) -> Float {
        let deltaTime = max(0, dt)
        let gap = target - value
        pull += (1 - exp(-deltaTime / max(patience, 0.0001))) * (gap - pull)
        tension = max(pull * pull, tension * exp(-2 * deltaTime / 0.3))
        let softnessValue = max(softness, 0.00001)
        let haste = 1 + tension / pow(softnessValue * slack, 2)
        let step = 1 - exp(-deltaTime * haste / (softnessValue * calm))
        var next = value + step * gap
        if let maximumRate {
            let maximumDelta = maximumRate * deltaTime
            next = min(max(next, value - maximumDelta), value + maximumDelta)
        }
        value = next
        return next
    }
}

/// Component-wise implementation of section 6. The default smoothing value is
/// intentionally very direct (0.001), while touch temporarily reduces it.
struct PencilReflectionSmoothingState {
    private var locationX: PencilReflectionSmoothingComponent
    private var locationY: PencilReflectionSmoothingComponent
    private var height: PencilReflectionSmoothingComponent
    private var leanX: PencilReflectionSmoothingComponent
    private var leanY: PencilReflectionSmoothingComponent
    private var roll: PencilReflectionSmoothingComponent

    init(_ pose: PencilHoverPoseData) {
        let altitude = Float(pose.altitude)
        let azimuth = Float(pose.azimuth)
        let sampleLeanLength = cos(altitude)
        locationX = PencilReflectionSmoothingComponent(Float(pose.location.x))
        locationY = PencilReflectionSmoothingComponent(Float(pose.location.y))
        height = PencilReflectionSmoothingComponent(Float(pose.hoverDistance) * 20)
        leanX = PencilReflectionSmoothingComponent(sampleLeanLength * cos(azimuth))
        leanY = PencilReflectionSmoothingComponent(-sampleLeanLength * sin(azimuth))
        roll = PencilReflectionSmoothingComponent(Float(pose.roll))
    }

    mutating func step(
        to pose: PencilHoverPoseData,
        dt: Float,
        softness: Float
    ) -> PencilHoverPoseData {
        let x = locationX.step(
            to: Float(pose.location.x), dt: dt, calm: 0.2, slack: 0.7,
            patience: 0.015, softness: softness
        )
        let y = locationY.step(
            to: Float(pose.location.y), dt: dt, calm: 0.2, slack: 0.7,
            patience: 0.015, softness: softness
        )
        let h = height.step(
            to: Float(pose.hoverDistance) * 20, dt: dt, calm: 0.15, slack: 1.2,
            patience: 0.08, softness: softness
        )
        let oldLeanLength = sqrt(leanX.value * leanX.value + leanY.value * leanY.value)
        let targetLeanLength = cos(Float(pose.altitude))
        let nearPerpendicular = oldLeanLength < sin(7 * Float.pi / 180)
        let movingTowardPerpendicular = targetLeanLength < oldLeanLength
        let leanRate: Float = nearPerpendicular && movingTowardPerpendicular ? 0.06 : 3
        let lx = leanX.step(
            to: Float(cos(pose.altitude) * cos(pose.azimuth)), dt: dt,
            calm: 0.15, slack: 0.032, patience: 0.08,
            softness: softness, maximumRate: leanRate
        )
        let ly = leanY.step(
            to: Float(-cos(pose.altitude) * sin(pose.azimuth)), dt: dt,
            calm: 0.15, slack: 0.032, patience: 0.08,
            softness: softness, maximumRate: leanRate
        )
        let smoothedRoll = roll.step(
            to: Float(pose.roll), dt: dt, calm: 0.15, slack: 0.08,
            patience: 0.08, softness: softness, maximumRate: 12
        )
        let leanLength = min(sqrt(lx * lx + ly * ly), 0.999)
        let altitude = atan2(sqrt(max(0, 1 - leanLength * leanLength)), leanLength)
        let azimuth = atan2(-ly, lx)
        return PencilHoverPoseData(
            location: CGPoint(x: CGFloat(x), y: CGFloat(y)),
            altitude: CGFloat(altitude),
            azimuth: CGFloat(azimuth),
            hoverDistance: CGFloat(h / 20),
            roll: CGFloat(smoothedRoll)
        )
    }
}

/// A small CPU renderer for the reflection. It uses the exact PNC2 triangles,
/// projection and per-vertex lighting/fog calculations above. CoreGraphics
/// supplies antialiasing and compositing over every app window; no Apple icon,
/// screenshot, certificate, or external renderer is involved.
final class PencilReflectionView: UIView {
    var pose: PencilHoverPoseData? {
        didSet { updatePose(oldValue: oldValue) }
    }

    var isTouching: Bool = false {
        didSet { softness = Float(isTouching ? 0.15 : 1) * 0.001 }
    }

    private var displayedPose: PencilHoverPoseData?
    private var smoothing: PencilReflectionSmoothingState?
    private var displayLink: CADisplayLink?
    private var previousTimestamp: CFTimeInterval = 0
    // The guide's default smoothing=0 maps to softness=0.001.
    private var softness: Float = 0.001

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
        contentMode = .redraw
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
        contentMode = .redraw
    }

    deinit {
        displayLink?.invalidate()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            stopDisplayLink()
        } else {
            startDisplayLinkIfNeeded()
        }
    }

    func invalidate() {
        stopDisplayLink()
        smoothing = nil
        displayedPose = nil
        previousTimestamp = 0
    }

    private var millimetersPerPoint: CGFloat {
        let screen = window?.screen ?? UIScreen.main
        return PencilReflectionTransform.millimetersPerPoint(
            nativeScale: screen.nativeScale,
            pixelSize: screen.nativeBounds.size
        )
    }

    private func updatePose(oldValue: PencilHoverPoseData?) {
        guard pose != oldValue else {
            startDisplayLinkIfNeeded()
            return
        }
        guard let pose else {
            stopDisplayLink()
            smoothing = nil
            displayedPose = nil
            previousTimestamp = 0
            setNeedsDisplay()
            return
        }

        let beginsNewSession: Bool
        if let oldValue {
            let dx = pose.location.x - oldValue.location.x
            let dy = pose.location.y - oldValue.location.y
            beginsNewSession = sqrt(dx * dx + dy * dy) * millimetersPerPoint
                >= CGFloat(PencilReflectionTransform.sessionJumpMillimeters)
        } else {
            beginsNewSession = true
        }
        if beginsNewSession || smoothing == nil {
            // A session change must appear at the new location, not glide
            // across the display from the previous session's location.
            smoothing = PencilReflectionSmoothingState(pose)
            displayedPose = pose
            previousTimestamp = 0
        }
        setNeedsDisplay()
        startDisplayLinkIfNeeded()
    }

    private func startDisplayLinkIfNeeded() {
        guard window != nil, pose != nil, displayLink == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(advanceDisplayLink(_:)))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
        previousTimestamp = 0
    }

    @objc private func advanceDisplayLink(_ link: CADisplayLink) {
        guard let targetPose = pose else {
            stopDisplayLink()
            return
        }
        let deltaTime: Float
        if previousTimestamp > 0 {
            // Clamp a background/resume gap so a resumed app does not jump.
            deltaTime = Float(min(max(link.timestamp - previousTimestamp, 0), 0.1))
        } else {
            deltaTime = 0
        }
        previousTimestamp = link.timestamp

        guard var state = smoothing else {
            smoothing = PencilReflectionSmoothingState(targetPose)
            displayedPose = targetPose
            setNeedsDisplay()
            return
        }
        displayedPose = state.step(to: targetPose, dt: deltaTime, softness: softness)
        smoothing = state
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard let pose = displayedPose ?? self.pose, bounds.width > 0, bounds.height > 0,
              let context = UIGraphicsGetCurrentContext() else { return }
        let screen = window?.screen ?? UIScreen.main
        let mmPerPoint = PencilReflectionTransform.millimetersPerPoint(
            nativeScale: screen.nativeScale,
            pixelSize: screen.nativeBounds.size
        )
        let sample = PencilReflectionTransform.sample(
            for: pose,
            viewSize: bounds.size,
            nativeScale: screen.nativeScale,
            pixelSize: screen.nativeBounds.size
        )
        let world = PencilReflectionTransform.worldFromModel(for: sample)
        let projection = PencilReflectionTransform.projection(
            for: sample,
            viewSize: bounds.size,
            millimetersPerPoint: mmPerPoint
        )
        // A transparent UIView does not reliably erase its previous custom
        // drawing between frames. Clear it explicitly to avoid pencil trails.
        context.clear(rect)
        context.saveGState()
        context.setBlendMode(.normal)
        context.setShouldAntialias(true)

        for mesh in PencilReflectionModel.backToFrontMeshes {
            for triangleStart in stride(from: 0, to: mesh.indices.count, by: 3) {
                var points: [CGPoint] = []
                points.reserveCapacity(3)
                var color = SIMD3<Float>(x: 0, y: 0, z: 0)
                var visibility: Float = 0
                var valid = true
                for corner in 0..<3 {
                    let index = Int(mesh.indices[triangleStart + corner])
                    let vertex = mesh.vertices[index]
                    let worldPosition = PencilReflectionTransform.worldPoint(
                        vertex.position,
                        worldFromModel: world
                    )
                    let clip = PencilReflectionTransform.clipPoint(
                        worldPosition,
                        projection: projection
                    )
                    guard clip.w > 0.000001 else {
                        valid = false
                        break
                    }
                    points.append(PencilReflectionTransform.screenPoint(
                        for: clip,
                        viewSize: bounds.size
                    ))
                    color += PencilReflectionTransform.lightColor(
                        normal: vertex.normal,
                        modelPosition: vertex.position,
                        worldPosition: worldPosition,
                        worldFromModel: world,
                        sample: sample,
                        isTip: mesh.isTip
                    )
                    visibility += 1 - PencilReflectionTransform.hidden(
                        for: worldPosition.z
                    )
                }
                guard valid, points.count == 3 else { continue }
                color /= 3
                visibility /= 3
                let display = PencilReflectionView.displayColor(color)
                context.setFillColor(
                    red: CGFloat(display.x),
                    green: CGFloat(display.y),
                    blue: CGFloat(display.z),
                    alpha: CGFloat(min(max(visibility, 0), 1))
                )
                let path = CGMutablePath()
                path.move(to: points[0])
                path.addLine(to: points[1])
                path.addLine(to: points[2])
                path.closeSubpath()
                context.addPath(path)
                context.fillPath()
            }
        }
        context.restoreGState()
    }

    private static func displayColor(_ linear: SIMD3<Float>) -> SIMD3<Float> {
        // The guide's blend operation works in a square-root space. Converting
        // the linear light to that space before CoreGraphics composites it
        // avoids a dark, gamma-incorrect shadow.
        func channel(_ value: Float) -> CGFloat {
            CGFloat(sqrt(min(max(value, 0), 1)))
        }
        return SIMD3<Float>(x: Float(channel(linear.x)), y: Float(channel(linear.y)), z: Float(channel(linear.z)))
    }
}

struct PencilReflectionRepresentable: UIViewRepresentable {
    let pose: PencilHoverPoseData
    let isTouching: Bool

    func makeUIView(context: Context) -> PencilReflectionView {
        PencilReflectionView(frame: .zero)
    }

    func updateUIView(_ view: PencilReflectionView, context: Context) {
        view.isTouching = isTouching
        view.pose = pose
    }

    static func dismantleUIView(_ view: PencilReflectionView, coordinator: Coordinator) {
        view.invalidate()
    }
}
