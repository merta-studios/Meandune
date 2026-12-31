import SwiftUI
import Foundation
import UIKit
import QuartzCore
import Metal
import MetalKit
import simd

/// FBX-derived, centered millimeter meshes for the mirror reflection.
/// The resources are rebuilt from the supplied Apple Pencil Pro FBX, not from
/// the former SceneKit binary or the older procedural reflection assets.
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
            // Keep the two mutating reads in separate statements. Swift does
            // not guarantee operand evaluation order here.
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
    static let shaft = load("PencilReflectionShaft", isTip: false)
    // The rasterizer uses a depth buffer across both meshes. The array order is
    // only a deterministic fallback for degenerate fragments.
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
    /// A small physical separation between the touch point and reflected tip.
    /// Keep this subtle; the reflection should not look detached from the Pencil.
    static let tipGapMillimeters: Float = 0.35
    // Keep the complete pencil visible throughout the canvas. Fog is only a
    // safeguard beyond the useful reflection range, not a reason for the
    // shaft or tip to disappear at ordinary hover heights.
    static let fogStart: Float = 1000
    static let fogEnd: Float = 1200
    /// Body color is lighting-independent. Shadows are rendered separately;
    /// do not multiply the white albedo by a global gray tint.
    static let reflectionColorScale: Float = 1.0
    static let tipContactCenter: Float = -83.0
    static let collarCenter: Float = -74.5
    static let sessionJumpMillimeters: Float = 45

    static func ppi(for pixelSize: CGSize) -> CGFloat {
        min(pixelSize.width, pixelSize.height) < 1600 ? 326 : 264
    }

    static func millimetersPerPoint(
        nativeScale: CGFloat,
        pixelSize: CGSize
    ) -> CGFloat {
        guard nativeScale.isFinite, nativeScale > 0,
              pixelSize.width.isFinite, pixelSize.height.isFinite,
              pixelSize.width > 0, pixelSize.height > 0 else { return 1 }
        let value = 25.4 * nativeScale / ppi(for: pixelSize)
        return value.isFinite && value > 0 ? value : 1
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
        let viewWidth = viewSize.width.isFinite && viewSize.width > 0 ? viewSize.width : 0
        let viewHeight = viewSize.height.isFinite && viewSize.height > 0 ? viewSize.height : 0
        let mmPerPoint = millimetersPerPoint(
            nativeScale: nativeScale,
            pixelSize: pixelSize
        )
        func finiteFloat(_ value: CGFloat, fallback: Float = 0) -> Float {
            guard value.isFinite else { return fallback }
            let converted = Float(value)
            return converted.isFinite ? converted : fallback
        }

        // A missing sensor value must not become a NaN matrix or a NaN
        // SwiftUI offset. The location fallback is the center of the canvas.
        let locationX = pose.location.x.isFinite ? pose.location.x : viewWidth / 2
        let locationY = pose.location.y.isFinite ? pose.location.y : viewHeight / 2
        let centeredX = (locationX - viewWidth / 2) * mmPerPoint
        let centeredY = (viewHeight / 2 - locationY) * mmPerPoint
        // Finite but enormous values can still overflow a Float during the
        // conversion. Keep malformed input bounded without affecting normal
        // canvas coordinates.
        let coordinateLimit: Float = 1_000_000
        let tipX = min(max(finiteFloat(centeredX), -coordinateLimit), coordinateLimit)
        let tipY = min(max(finiteFloat(centeredY), -coordinateLimit), coordinateLimit)

        let hoverValue = Float(pose.hoverDistance)
        let normalizedHeight = hoverValue.isFinite
            ? min(max(hoverValue, 0), 1)
            : 0
        let hoverHeight = normalizedHeight * maximumHoverHeight
        let altitudeValue = Float(pose.altitude)
        let altitude = altitudeValue.isFinite
            ? min(max(altitudeValue, 0), Float.pi / 2)
            : Float.pi / 3
        let azimuthValue = Float(pose.azimuth)
        let azimuth = azimuthValue.isFinite ? azimuthValue : 0
        // UIKit altitude is measured from the screen plane. lean.length is
        // sin(90° - altitude), hence cos(altitude), and is zero perpendicular.
        let leanLength = cos(altitude)
        // UIKit's azimuth is clockwise in view coordinates. World y points
        // up, so the calibrated pose's signed angle gives the cap direction;
        // this transform applies no additional quarter-turn.
        let leanX = leanLength * cos(azimuth)
        let leanY = -leanLength * sin(azimuth)
        var lean = SIMD3<Float>(
            x: leanX.isFinite ? leanX : 0,
            y: leanY.isFinite ? leanY : 0,
            z: 0
        )
        let leanLengthSquared = lean.x * lean.x + lean.y * lean.y
        if leanLengthSquared.isFinite, leanLengthSquared > 0.999 * 0.999 {
            let factor = 0.999 / sqrt(leanLengthSquared)
            lean.x *= factor
            lean.y *= factor
        } else if !leanLengthSquared.isFinite {
            lean = SIMD3<Float>(x: 0, y: 0, z: 1)
        }
        let remainingLean = 1 - (lean.x * lean.x + lean.y * lean.y)
        lean.z = remainingLean.isFinite ? sqrt(max(0, remainingLean)) : 1
        return PencilReflectionSample(
            tip: SIMD3<Float>(x: tipX, y: tipY, z: hoverHeight),
            lean: lean,
            height: hoverHeight
        )
    }

    /// Build a stable orthonormal basis without searching for a heading. The
    /// model's flat side is local -x. Project screen-up onto the plane normal
    /// to the pencil and negate it for local +x, keeping -x toward screen-up.
    /// Do not tilt this basis toward the eye: doing so can turn the flat side
    /// away from screen-up. The singular screen-vertical case uses the eye
    /// direction only because screen-up has no perpendicular projection there.
    private static func modelXAxis(for axis: SIMD3<Float>) -> SIMD3<Float> {
        let screenUp = SIMD3<Float>(x: 0, y: 1, z: 0)
        let towardEye = SIMD3<Float>(x: 0, y: 0, z: -1)
        var flatUp = screenUp - simd_dot(screenUp, axis) * axis
        if simd_length(flatUp) < 0.0001 {
            flatUp = towardEye - simd_dot(towardEye, axis) * axis
        }
        guard simd_length(flatUp) > 0.0001 else {
            return SIMD3<Float>(x: -1, y: 0, z: 0)
        }
        return normalized(-flatUp)
    }

    /// Columns are (S*x, S*y, S*a, origin), with the model's original z axis
    /// running from -83 to +83 and its flat side on -x.
    static func worldFromModel(for sample: PencilReflectionSample) -> simd_float4x4 {
        let axis = normalized(sample.lean)
        let x = modelXAxis(for: axis)
        let y = normalized(simd_cross(axis, x))
        let center = sample.tip + axis * tipGapMillimeters + SIMD3<Float>(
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
        guard sx.isFinite, sy.isFinite, sx > 0, sy > 0,
              sample.tip.x.isFinite, sample.tip.y.isFinite, sample.tip.z.isFinite,
              sample.lean.x.isFinite, sample.lean.y.isFinite, sample.lean.z.isFinite,
              sample.height.isFinite else { return simd_float4x4() }
        // eyeHeight is a positive distance. The actual eye used by both
        // renderers is at z = -eyeHeight; this sign is easy to lose in the
        // perspective divide, so keep the distance explicit here.
        let eye = SIMD3<Float>(x: sample.tip.x, y: sample.tip.y, z: -eyeHeight)
        let shiftX = (2 / eyeHeight) * eye.x / sx
        let shiftY = (2 / eyeHeight) * eye.y / sy
        let depth = (1 + 300 / eyeHeight) / 320
        var matrix = simd_float4x4()
        matrix.columns.0 = SIMD4<Float>(x: 2 / sx, y: 0, z: 0, w: 0)
        matrix.columns.1 = SIMD4<Float>(x: 0, y: 2 / sy, z: 0, w: 0)
        matrix.columns.2 = SIMD4<Float>(
            x: shiftX,
            y: shiftY,
            z: depth,
            w: 1 / eyeHeight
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
        guard clip.x.isFinite, clip.y.isFinite, clip.z.isFinite,
              clip.w.isFinite, abs(clip.w) > 0.000001 else { return .zero }
        let ndcX = CGFloat(clip.x / clip.w)
        let ndcY = CGFloat(clip.y / clip.w)
        guard ndcX.isFinite, ndcY.isFinite else { return .zero }
        let point = CGPoint(
            x: (ndcX * 0.5 + 0.5) * viewSize.width,
            y: (0.5 - ndcY * 0.5) * viewSize.height
        )
        guard point.x.isFinite, point.y.isFinite else { return .zero }
        return point
    }

    static func hidden(for worldHeight: Float) -> Float {
        // Fog is evaluated per final fragment, never accumulated per triangle.
        let start = fogStart
        let end = max(start + 5, fogEnd)
        return smoothstep(start, end, worldHeight)
    }

    private static func baseColor(for modelPosition: SIMD3<Float>, isTip: Bool) -> SIMD3<Float> {
        // Clean white/light-gray albedo. Lighting, rather than a gray material
        // tint, creates the form and keeps the pencil readable on light canvas.
        if isTip || modelPosition.z < -74.48 {
            return SIMD3<Float>(x: 0.84, y: 0.87, z: 0.92)
        }
        return SIMD3<Float>(x: 0.94, y: 0.95, z: 0.97)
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
        let transformedNormal = worldFromModel * SIMD4<Float>(
            x: normal.x, y: normal.y, z: normal.z, w: 0
        )
        let worldNormal = normalized(SIMD3<Float>(
            x: transformedNormal.x,
            y: transformedNormal.y,
            z: transformedNormal.z
        ))
        let eye = SIMD3<Float>(
            x: sample.tip.x,
            y: sample.tip.y,
            z: -eyeHeight
        )
        let viewDirection = normalized(eye - worldPosition)
        let axis = normalized(SIMD3<Float>(
            x: worldFromModel.columns.2.x,
            y: worldFromModel.columns.2.y,
            z: worldFromModel.columns.2.z
        ))
        // Above/front key light with a broad fill and a separate rim term.
        // A small orientation/hover-dependent component keeps the highlight
        // attached to the moving Pencil instead of looking glued to the canvas.
        let hover = clamp(sample.height / maximumHoverHeight, lower: 0, upper: 1)
        let keyDirection = normalized(SIMD3<Float>(
            x: -0.35 + 0.10 * axis.x,
            y: 0.82 + 0.10 * axis.y,
            z: -0.45 - 0.10 * hover
        ))
        let fillDirection = normalized(SIMD3<Float>(x: 0.65, y: 0.25, z: -0.72))
        let keyDiffuse = clamp(simd_dot(worldNormal, keyDirection), lower: 0, upper: 1)
        let fillDiffuse = clamp(simd_dot(worldNormal, fillDirection), lower: 0, upper: 1)
        let ambient: Float = 0.32
        let diffuse = 0.58 * keyDiffuse + 0.16 * fillDiffuse
        let halfVector = normalized(viewDirection + keyDirection)
        let specular = 0.20 * pow(
            clamp(simd_dot(worldNormal, halfVector), lower: 0, upper: 1),
            48.0
        )
        let rim = 0.10 * pow(
            1 - clamp(simd_dot(worldNormal, viewDirection), lower: 0, upper: 1),
            3.0
        )
        // A restrained anisotropic term keeps a soft highlight running along
        // the pencil instead of producing a round specular blob.
        let acrossAxis = normalized(simd_cross(axis, keyDirection))
        let longitudinal = 0.08 * pow(
            clamp(1 - abs(simd_dot(worldNormal, acrossAxis)), lower: 0, upper: 1),
            24.0
        )
        let albedo = baseColor(for: modelPosition, isTip: isTip)
        let modelNormal = normalized(normal)
        let flatFace = pow(clamp(-modelNormal.x, lower: 0, upper: 1), 12.0)
        let flatShade = 1 - 0.08 * flatFace
        var color = albedo * (ambient + diffuse) * flatShade
        color += SIMD3<Float>(
            x: specular + longitudinal,
            y: specular + longitudinal,
            z: specular + longitudinal
        )
        color += albedo * rim
        // Darken only the physical contact gap and collar. Smoothstep keeps
        // these transitions free of hard pixel steps or dark end blobs.
        let collarDistance = abs(modelPosition.z - collarCenter)
        let collar = 1 - smoothstep(0.04, 0.42, collarDistance)
        let tipDistance = abs(modelPosition.z - tipContactCenter)
        let tipContact = 1 - smoothstep(0.0, 0.65, tipDistance)
        let contactShade = max(collar * 0.55, tipContact * 0.22)
        color *= 1 - contactShade
        return color * reflectionColorScale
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
        softness: Float,
        isTouching: Bool = false
    ) -> PencilHoverPoseData {
        // Keep contact stable, but shorten the sensor/filter delay for both
        // hover and touch so the reflection does not trail the input noticeably.
        let locationPatience: Float = isTouching ? 0.008 : 0.002
        let heightPatience: Float = isTouching ? 0.05 : 0.015
        let leanPatience: Float = isTouching ? 0.05 : 0.015
        let rollPatience: Float = isTouching ? 0.05 : 0.015
        let x = locationX.step(
            to: Float(pose.location.x), dt: dt, calm: 0.2, slack: 0.7,
            patience: locationPatience, softness: softness
        )
        let y = locationY.step(
            to: Float(pose.location.y), dt: dt, calm: 0.2, slack: 0.7,
            patience: locationPatience, softness: softness
        )
        let h = height.step(
            to: Float(pose.hoverDistance) * 20, dt: dt, calm: 0.15, slack: 1.2,
            patience: heightPatience, softness: softness
        )
        let oldLeanLength = sqrt(leanX.value * leanX.value + leanY.value * leanY.value)
        let targetLeanLength = cos(Float(pose.altitude))
        let nearPerpendicular = oldLeanLength < sin(7 * Float.pi / 180)
        let movingTowardPerpendicular = targetLeanLength < oldLeanLength
        let leanRate: Float
        if nearPerpendicular && movingTowardPerpendicular {
            leanRate = 0.06
        } else {
            leanRate = isTouching ? 3 : 12
        }
        let lx = leanX.step(
            to: cos(Float(pose.altitude)) * cos(Float(pose.azimuth)), dt: dt,
            calm: 0.15, slack: 0.032, patience: leanPatience,
            softness: softness, maximumRate: leanRate
        )
        let ly = leanY.step(
            to: -cos(Float(pose.altitude)) * sin(Float(pose.azimuth)), dt: dt,
            calm: 0.15, slack: 0.032, patience: leanPatience,
            softness: softness, maximumRate: leanRate
        )
        let smoothedRoll = roll.step(
            to: Float(pose.roll), dt: dt, calm: 0.15, slack: 0.08,
            patience: rollPatience, softness: softness,
            maximumRate: isTouching ? 12 : 24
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


/// UIKit view for the single FBX-derived reflection. A display link smooths
/// sensor samples; the rasterizer itself does not smooth or animate the pose.
final class PencilReflectionView: UIView, MTKViewDelegate {
    var pose: PencilHoverPoseData? {
        didSet { updatePose(oldValue: oldValue) }
    }

    var isTouching: Bool = false {
        didSet {
            // Change only the filter response. Resetting smoothing or the
            // displayed pose here causes a visible jump when the Pencil is
            // released; the existing filter must continue through that boundary.
            softness = Float(isTouching ? 0.10 : 0.08) * 0.001
            requestRender()
        }
    }

    private var displayedPose: PencilHoverPoseData?
    private var smoothing: PencilReflectionSmoothingState?
    private var displayLink: CADisplayLink?
    private let rasterizer = PencilReflectionRasterizer()
    private var metalView: MTKView?
    private var metalRenderer: PencilReflectionMetalRenderer?
    private var previousTimestamp: CFTimeInterval = 0
    private var contactTransitionPending = false
    private var softness: Float = 0.00025
    private var renderScheduled = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
        contentMode = .redraw

        // Metal keeps the reflection smooth at native resolution. The CPU
        // rasterizer remains a fallback for devices without a Metal device.
        if let device = MTLCreateSystemDefaultDevice(),
           let renderer = PencilReflectionMetalRenderer(device: device) {
            let view = MTKView(frame: bounds, device: device)
            view.colorPixelFormat = .bgra8Unorm
            // Depth belongs to the offscreen scene pass, not the final pass.
            view.depthStencilPixelFormat = .invalid
            view.sampleCount = PencilReflectionMetalRenderer.sampleCount
            view.autoResizeDrawable = true
            view.contentScaleFactor = UIScreen.main.scale
            view.preferredFramesPerSecond = 60
            // Render explicitly through MTKView's draw cycle. Rendering outside
            // it can reuse currentDrawable and present the same drawable twice.
            view.isPaused = true
            view.enableSetNeedsDisplay = false
            view.delegate = self
            view.isOpaque = false
            view.backgroundColor = .clear
            view.isUserInteractionEnabled = false
            view.isAccessibilityElement = false
            view.accessibilityElementsHidden = true
            view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            view.isHidden = true
            metalView = view
            metalRenderer = renderer
            addSubview(view)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        metalView?.contentScaleFactor = window?.screen.scale ?? UIScreen.main.scale
        metalView?.frame = bounds
        requestRender()
    }

    deinit {
        displayLink?.invalidate()
        metalView?.delegate = nil
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            stopDisplayLink()
            metalView?.isHidden = true
        } else {
            metalView?.contentScaleFactor = window?.screen.scale ?? UIScreen.main.scale
            metalView?.isHidden = pose == nil
            startDisplayLinkIfNeeded()
            requestRender()
        }
    }

    func invalidate() {
        stopDisplayLink()
        smoothing = nil
        displayedPose = nil
        previousTimestamp = 0
        contactTransitionPending = false
        metalView?.isHidden = true
    }

    /// Apply pose and contact mode as one transition. Entering contact starts
    /// a new reflection session even when the Pencil has not moved; leaving
    /// contact keeps the filter alive for the release fade.
    func update(pose newPose: PencilHoverPoseData, isTouching newIsTouching: Bool) {
        // Never initialize the smoothing state or Metal renderer with an
        // invalid sensor sample. The overlay normally supplies sanitized
        // values; this guard also covers direct UIKit/SwiftUI callers.
        guard newPose.location.x.isFinite, newPose.location.y.isFinite,
              newPose.altitude.isFinite, newPose.azimuth.isFinite,
              newPose.hoverDistance.isFinite, newPose.roll.isFinite else { return }
        if newIsTouching && !isTouching {
            contactTransitionPending = true
        }
        isTouching = newIsTouching
        pose = newPose
        if contactTransitionPending {
            // If the pose value was unchanged, its didSet could not perform
            // the reset. Always finish the contact transition here.
            smoothing = PencilReflectionSmoothingState(newPose)
            displayedPose = newPose
            previousTimestamp = 0
            contactTransitionPending = false
        }
        requestRender()
        startDisplayLinkIfNeeded()
    }

    private var millimetersPerPoint: CGFloat {
        let screen = window?.screen ?? UIScreen.main
        return PencilReflectionTransform.millimetersPerPoint(
            nativeScale: screen.nativeScale,
            pixelSize: screen.nativeBounds.size
        )
    }

    private func updatePose(oldValue: PencilHoverPoseData?) {
        // invalidate() deliberately leaves the last pose value in place. A
        // subsequent update with the same value must still rebuild the
        // displayed pose and make the Metal view visible again.
        guard pose != oldValue || smoothing == nil || displayedPose == nil else {
            startDisplayLinkIfNeeded()
            return
        }
        guard let pose else {
            stopDisplayLink()
            smoothing = nil
            displayedPose = nil
            previousTimestamp = 0
            contactTransitionPending = false
            metalView?.isHidden = true
            requestRender()
            return
        }

        let beginsNewSession: Bool
        if contactTransitionPending {
            beginsNewSession = true
        } else if let oldValue {
            // A large hover movement is still one continuous session. Only a
            // new contact may start at a distant touch point; resetting on every
            // large hover delta makes the shadow disappear and lag behind.
            let dx = pose.location.x - oldValue.location.x
            let dy = pose.location.y - oldValue.location.y
            beginsNewSession = isTouching && sqrt(dx * dx + dy * dy) * millimetersPerPoint
                >= CGFloat(PencilReflectionTransform.sessionJumpMillimeters)
        } else {
            beginsNewSession = true
        }
        if beginsNewSession || smoothing == nil || displayedPose == nil {
            smoothing = PencilReflectionSmoothingState(pose)
            displayedPose = pose
            previousTimestamp = 0
            if contactTransitionPending {
                contactTransitionPending = false
            }
        }
        metalView?.isHidden = false
        requestRender()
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
            deltaTime = min(max(Float(link.timestamp - previousTimestamp), 0), 0.05)
        } else {
            deltaTime = 1.0 / 60.0
        }
        previousTimestamp = link.timestamp
        if smoothing == nil {
            smoothing = PencilReflectionSmoothingState(targetPose)
        }
        if var state = smoothing {
            displayedPose = state.step(
                to: targetPose,
                dt: deltaTime,
                softness: softness,
                isTouching: isTouching
            )
            smoothing = state
        }
        requestRender()
    }

    private func requestRender() {
        guard metalRenderer != nil, metalView != nil else {
            setNeedsDisplay()
            return
        }
        // Coalesce pose, layout and display-link requests. Each explicit MTKView
        // draw gets a fresh drawable; calling the renderer outside that cycle
        // could present the same drawable more than once.
        guard !renderScheduled else { return }
        renderScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.renderScheduled = false
            self.metalView?.draw()
        }
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        // The renderer lazily recreates its offscreen textures from the new
        // drawable dimensions, so no additional resize work is required here.
    }

    func draw(in view: MTKView) {
        guard let ownView = metalView, view === ownView,
              let renderer = metalRenderer, window != nil,
              let displayedPose, !view.isHidden,
              bounds.width > 0, bounds.height > 0 else { return }
        let screen = window?.screen ?? UIScreen.main
        let sample = PencilReflectionTransform.sample(
            for: displayedPose,
            viewSize: bounds.size,
            nativeScale: screen.nativeScale,
            pixelSize: screen.nativeBounds.size
        )
        let world = PencilReflectionTransform.worldFromModel(for: sample)
        let projection = PencilReflectionTransform.projection(
            for: sample,
            viewSize: bounds.size,
            millimetersPerPoint: PencilReflectionTransform.millimetersPerPoint(
                nativeScale: screen.nativeScale,
                pixelSize: screen.nativeBounds.size
            )
        )
        renderer.render(
            in: view,
            worldFromModel: world,
            projection: projection,
            sample: sample
        )
    }

    override func draw(_ rect: CGRect) {
        guard metalRenderer == nil else { return }
        guard let displayedPose, bounds.width > 0, bounds.height > 0,
              let context = UIGraphicsGetCurrentContext() else { return }
        let screen = window?.screen ?? UIScreen.main
        let pixelScale = min(max(screen.scale, 1), 2)
        let sample = PencilReflectionTransform.sample(
            for: displayedPose,
            viewSize: bounds.size,
            nativeScale: screen.nativeScale,
            pixelSize: screen.nativeBounds.size
        )
        let world = PencilReflectionTransform.worldFromModel(for: sample)
        let projection = PencilReflectionTransform.projection(
            for: sample,
            viewSize: bounds.size,
            millimetersPerPoint: PencilReflectionTransform.millimetersPerPoint(
                nativeScale: screen.nativeScale,
                pixelSize: screen.nativeBounds.size
            )
        )
        // A transparent UIView does not reliably erase custom drawing between
        // frames. Clear the whole view to prevent reflection trails.
        context.clear(bounds)
        context.saveGState()
        defer { context.restoreGState() }
        context.setBlendMode(.normal)
        context.interpolationQuality = .high
        guard let image = rasterizer.render(
            meshes: PencilReflectionModel.backToFrontMeshes,
            worldFromModel: world,
            projection: projection,
            sample: sample,
            viewSize: bounds.size,
            pixelScale: pixelScale
        ) else { return }
        context.draw(image, in: CGRect(origin: .zero, size: bounds.size))
    }
}

struct PencilReflectionRepresentable: UIViewRepresentable {
    let pose: PencilHoverPoseData
    let isTouching: Bool

    func makeUIView(context: Context) -> PencilReflectionView {
        PencilReflectionView(frame: .zero)
    }

    func updateUIView(_ view: PencilReflectionView, context: Context) {
        view.update(pose: pose, isTouching: isTouching)
    }

    static func dismantleUIView(_ view: PencilReflectionView, coordinator: Coordinator) {
        view.invalidate()
    }
}
