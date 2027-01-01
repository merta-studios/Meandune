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
    /// Physical separation between the touch point and the reflected
    /// model along the pencil axis. At model scale (pencil ≈ 165 units)
    /// this reads as a clearly visible gap on screen, so the model's
    /// tip/shaft start never merges with the real Pencil.
    static let tipGapMillimeters: Float = 6.0
    // Keep the complete pencil visible throughout the canvas. Fog is only a
    // safeguard beyond the useful reflection range, not a reason for the
    // shaft or tip to disappear at ordinary hover heights.
    static let fogStart: Float = 1000
    static let fogEnd: Float = 1200
    static let shadowColorScale: Float = 0.95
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
        // UIKit's azimuth is clockwise in view coordinates. World y points
        // up, so the calibrated pose's signed angle gives the cap direction;
        // this transform applies no additional quarter-turn.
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

    /// Build the orthonormal (x, y) basis perpendicular to the pencil axis.
    /// The model's flat side is local -x, and it ALWAYS faces the viewer
    /// (out of the screen toward the user) as much as the pencil axis
    /// allows — "up" meaning toward the viewer, never screen-up. Rotating
    /// the flat side by the raw barrel roll was tried and rejected: UIKit's
    /// roll reference does not correspond to the viewer-facing grip, so
    /// the flat side landed sideways at natural holding angles. The
    /// viewer-facing projection has no such offset and no singular
    /// sideways flip (except the axis pointing straight at the eye, which
    /// falls back to screen-up).
    private static func modelBasis(
        for axis: SIMD3<Float>
    ) -> (x: SIMD3<Float>, y: SIMD3<Float>) {
        let towardEye = SIMD3<Float>(x: 0, y: 0, z: -1)
        var flatNormal = towardEye - simd_dot(towardEye, axis) * axis
        if simd_length(flatNormal) < 0.0001 {
            let screenUp = SIMD3<Float>(x: 0, y: 1, z: 0)
            flatNormal = screenUp - simd_dot(screenUp, axis) * axis
        }
        if simd_length(flatNormal) < 0.0001 {
            flatNormal = SIMD3<Float>(x: 1, y: 0, z: 0)
        }
        // Local +x points opposite the flat side; y completes the frame.
        let x = normalized(-flatNormal)
        let y = normalized(simd_cross(axis, x))
        return (x, y)
    }

    static func worldFromModel(for sample: PencilReflectionSample) -> simd_float4x4 {
        let axis = normalized(sample.lean)
        let basis = modelBasis(for: axis)
        let x = basis.x
        let y = basis.y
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
        guard sx > 0, sy > 0 else { return simd_float4x4() }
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
        guard abs(clip.w) > 0.000001 else { return .zero }
        let ndcX = CGFloat(clip.x / clip.w)
        let ndcY = CGFloat(clip.y / clip.w)
        return CGPoint(
            x: (ndcX * 0.5 + 0.5) * viewSize.width,
            y: (0.5 - ndcY * 0.5) * viewSize.height
        )
    }

    static func hidden(for worldHeight: Float) -> Float {
        // Fog is evaluated per final fragment, never accumulated per triangle.
        let start = fogStart
        let end = max(start + 5, fogEnd)
        return smoothstep(start, end, abs(worldHeight)) // sign-safe (0.0.0.46, see MirrorShaders)
    }

    private static func baseColor(for modelPosition: SIMD3<Float>, isTip: Bool) -> SIMD3<Float> {
        // Neutral white-studio materials. The tip remains slightly darker,
        // but neither material carries the old warm/yellow cast.
        if isTip {
            return SIMD3<Float>(x: 0.95, y: 0.96, z: 0.98)
        }
        if modelPosition.z < -74.48 {
            // Tip-cone side of the seam (verified against the bundled
            // meshes: the tip mesh occupies z in [-83, -74.6]). Kept
            // bright like the tip itself.
            return SIMD3<Float>(x: 0.95, y: 0.96, z: 0.98)
        }
        // Shaft (verified: shaft mesh occupies z in [-74.3, +83], the
        // long body): product-white plastic — nearly as bright as the
        // tip (Agent4, 0.0.0.39: the old 0.78 gray-blue still read as
        // "grau und dunkel"). Separation lives ONLY in the seam + cuff
        // below, not in a darker body; the shaft also no longer reads
        // as a dark mass tinting its surroundings.
        return SIMD3<Float>(x: 0.94, y: 0.96, z: 0.99)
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
        // The key light comes from the screen itself (the viewer's side):
        // mostly along -z toward the eye with a slight up-left tilt, so
        // the front and top of the white plastic are always well lit and
        // only the silhouette edges fall off into shadow as the model
        // turns with the pencil's orientation.
        let keyDirection = normalized(SIMD3<Float>(x: -0.18, y: 0.30, z: -0.94))
        let fillDirection = normalized(SIMD3<Float>(x: 0.55, y: 0.10, z: -0.83))
        let key = pow(
            clamp((simd_dot(worldNormal, keyDirection) + 0.30) / 1.30, lower: 0, upper: 1),
            1.25
        )
        let fill = clamp(simd_dot(worldNormal, fillDirection), lower: 0, upper: 1)
        // High ambient floor (0.0.0.42): bright white product look from
        // the front light. The key term now only adds a soft ramp
        // toward the silhouette edges (front ~1.2, edges ~0.85 of the
        // near-white base) instead of graying the whole shaft — the
        // owner still read the shaft as dark/grey and as darkening its
        // surroundings after the .40 rebalance. Separation from the tip
        // lives only in the slot + cuff below.
        let light = 0.80 + 0.32 * key + 0.08 * fill
        // The supplied model's flat side is local -x. A separate, narrow
        // flat-face term keeps that plane visibly shaded instead of letting
        // the ambient term flatten the whole silhouette to white.
        let modelNormal = normalized(normal)
        let flatFace = pow(clamp(-modelNormal.x, lower: 0, upper: 1), 12)
        let flatShade = 1 - 0.10 * flatFace
        var color = baseColor(for: modelPosition, isTip: isTip) * light * flatShade
        // Two-term studio specular: a broad sheen running along the shaft
        // plus a tighter highlight. Both are neutral white.
        let halfVector = normalized(viewDirection + keyDirection)
        let halfDot = clamp(simd_dot(worldNormal, halfVector), lower: 0, upper: 1)
        let sheen = 0.10 * pow(halfDot, 24) + 0.14 * pow(halfDot, 96)
        color += SIMD3<Float>(x: sheen, y: sheen, z: sheen)
        // The gap between tip and shaft stays a clearly dark seam.
        let slotDistance = abs(modelPosition.z + 74.48)
        let slot = 1 - smoothstep(0.03, 0.55, slotDistance)
        color *= 1 - 0.68 * slot
        // Dark cuff at the shaft end next to the seam: together with the
        // seam and the physical tip gap this makes the separation between
        // model tip, shaft end and the real Pencil unmistakable.
        if !isTip, modelPosition.z > -74.48 {
            // Shaft side of the seam (z > -74.48): cuff distance grows
            // from the seam into the shaft.
            let cuffDistance = modelPosition.z + 74.48
            let cuff = 1 - smoothstep(0.0, 7.0, cuffDistance)
            color *= 1 - 0.38 * cuff
        }
        // Match the Metal shader's near-neutral scale (kept only so both
        // renderers share one constant; it must not gray the whole pencil).
        return color * shadowColorScale
    }
}

/// First-order exponential pose smoothing with explicit time constants.
/// The previous tension/pull filter ran with an effectively unit step at
/// this app's softness values, so sensor noise passed straight through
/// (visible jitter), and the raw barrel roll was stepped linearly, which
/// explodes whenever the roll crosses the +/-pi wrap. Location, height
/// and lean are now plain exponentials (no overshoot/oscillation) and the
/// roll always takes the shortest arc.
struct PencilReflectionSmoothingState {
    private var locationX: Float
    private var locationY: Float
    private var height: Float
    private var leanX: Float
    private var leanY: Float
    private var roll: Float

    init(_ pose: PencilHoverPoseData) {
        let altitude = Float(pose.altitude)
        let azimuth = Float(pose.azimuth)
        let sampleLeanLength = cos(altitude)
        locationX = Float(pose.location.x)
        locationY = Float(pose.location.y)
        height = Float(pose.hoverDistance) * 20
        leanX = sampleLeanLength * cos(azimuth)
        leanY = -sampleLeanLength * sin(azimuth)
        roll = Float(pose.roll)
    }

    private func exponential(
        _ value: Float,
        toward target: Float,
        dt: Float,
        tau: Float,
        maximumRate: Float? = nil,
        snapThreshold: Float? = nil
    ) -> Float {
        // Snap the last sub-perceptual remainder so the filter settles
        // exactly instead of creeping (and re-triggering renders).
        if let snapThreshold, abs(target - value) < snapThreshold {
            return target
        }
        let clampedTau = max(tau, 0.0001)
        let alpha = 1 - exp(-max(dt, 0) / clampedTau)
        var next = value + alpha * (target - value)
        if let maximumRate {
            let limit = maximumRate * max(dt, 0)
            next = min(max(next, value - limit), value + limit)
        }
        return next
    }

    mutating func step(
        to pose: PencilHoverPoseData,
        dt: Float,
        softness: Float,
        isTouching: Bool = false
    ) -> PencilHoverPoseData {
        _ = softness // kept for call-site compatibility; the taus below replace it
        // Hover samples jitter by several tenths of a point at rest; the
        // taus below are heavy enough that the jitter never reaches the
        // rendered model, and the snap thresholds swallow whatever is
        // left. The slight lag (~40ms) is far less noticeable than tremble.
        // Hover taus raised again in 0.0.0.42: at rest the multi-source
        // pose chatter (feed + recognizers + hitTest feed) still reached
        // the model as tremble. ~100-120ms lag at hover reads smoother
        // than any tremble; contact keeps its fast response.
        let locationTau: Float = isTouching ? 0.030 : 0.100
        let heightTau: Float = isTouching ? 0.05 : 0.11
        let leanTau: Float = isTouching ? 0.05 : 0.12
        let rollTau: Float = isTouching ? 0.05 : 0.11

        locationX = exponential(
            locationX, toward: Float(pose.location.x), dt: dt, tau: locationTau,
            snapThreshold: isTouching ? 0.7 : 0.35
        )
        locationY = exponential(
            locationY, toward: Float(pose.location.y), dt: dt, tau: locationTau,
            snapThreshold: isTouching ? 0.7 : 0.35
        )
        height = exponential(
            height, toward: Float(pose.hoverDistance) * 20, dt: dt, tau: heightTau,
            snapThreshold: 0.12
        )

        let oldLeanLength = sqrt(leanX * leanX + leanY * leanY)
        let targetLeanLength = cos(Float(pose.altitude))
        let nearPerpendicular = oldLeanLength < sin(7 * Float.pi / 180)
        let movingTowardPerpendicular = targetLeanLength < oldLeanLength
        // Near-perpendicular the azimuth is meaningless; creep instead of
        // snapping the lean vector around.
        let leanRate: Float =
            (nearPerpendicular && movingTowardPerpendicular)
            ? 0.06
            : (isTouching ? 3 : 12)
        leanX = exponential(
            leanX,
            toward: cos(Float(pose.altitude)) * cos(Float(pose.azimuth)),
            dt: dt, tau: leanTau, maximumRate: leanRate, snapThreshold: 0.004
        )
        leanY = exponential(
            leanY,
            toward: -cos(Float(pose.altitude)) * sin(Float(pose.azimuth)),
            dt: dt, tau: leanTau, maximumRate: leanRate, snapThreshold: 0.004
        )

        // Barrel roll: shortest arc, so wrapping past +/-pi never spins.
        var rollDelta = Float(pose.roll) - roll
        rollDelta = atan2(sin(rollDelta), cos(rollDelta))
        roll = exponential(
            roll,
            toward: roll + rollDelta,
            dt: dt, tau: rollTau,
            maximumRate: isTouching ? 12 : 24,
            snapThreshold: 0.005
        )

        let leanLength = min(sqrt(leanX * leanX + leanY * leanY), 0.999)
        let altitude = atan2(sqrt(max(0, 1 - leanLength * leanLength)), leanLength)
        let azimuth = atan2(-leanY, leanX)
        return PencilHoverPoseData(
            location: CGPoint(x: CGFloat(locationX), y: CGFloat(locationY)),
            altitude: CGFloat(altitude),
            azimuth: CGFloat(azimuth),
            hoverDistance: CGFloat(height / 20),
            roll: CGFloat(roll)
        )
    }
}


/// UIKit view for the single FBX-derived reflection. A display link smooths
/// sensor samples; the rasterizer itself does not smooth or animate the pose.
final class PencilReflectionView: UIView {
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
    /// Tiny subview carrying the rasterized pencil as a CALayer image.
    /// Rendering into a small layer (instead of drawing into this
    /// full-window view) keeps the backing store pencil-sized, so
    /// compositing stays cheap and the app never lags behind the Pencil.
    private let drawingView = UIView()
    private var lastRenderedPose: PencilHoverPoseData?
    /// Exact frame of the last published raster. Between raster
    /// completions the drawing layer is translated by the pose delta so
    /// motion stays smooth at display rate instead of jumping at the
    /// (irregular) raster publish cadence.
    private var lastRenderedRect: CGRect = .zero
    /// Raster scale of the last published image (reduced while moving,
    /// native when settled). The converged resting pose always re-renders
    /// at native scale so the final image is exact-aspect, never an
    /// upscaled motion raster.
    private var lastRenderedScale: CGFloat = 0
    private var pendingRender = false
    /// Rasterization runs on this serial background queue: per-vertex
    /// lighting and per-pixel barycentric tests took tens of milliseconds
    /// on the main thread and made the whole app lag behind the Pencil.
    /// Latest pose wins; stale results are discarded on arrival.
    private let rasterQueue = DispatchQueue(label: "meandune.pencil-rasterizer", qos: .userInitiated)
    private var renderToken = 0
    private var rasterInFlight = false
    private var renderAgainAfterFlight = false
    private var lastRenderedBoundsSize: CGSize = .zero
    private var previousTimestamp: CFTimeInterval = 0
    private var contactTransitionPending = false
    private var softness: Float = 0.00025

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

        drawingView.backgroundColor = .clear
        drawingView.isOpaque = false
        drawingView.isUserInteractionEnabled = false
        // Belt and braces against any residual aspect mismatch: never
        // stretch the raster to fill the frame.
        drawingView.layer.contentsGravity = .resizeAspect
        addSubview(drawingView)

        // Rendering deliberately stays on the CPU rasterizer into the
        // small drawingView layer: the earlier MTKView/Metal path aborted
        // on device while entering the window (texture-descriptor
        // validation), and a full-window drawable backing store was the
        // visible lag source. The bounding-box raster plus a
        // GPU-composited subview layer is both crash-free and smooth.
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        requestRender()
    }

    deinit {
        displayLink?.invalidate()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            stopDisplayLink()
            drawingView.layer.contents = nil
        } else {
            drawingView.layer.contentsScale = window?.screen.scale ?? UIScreen.main.scale
            startDisplayLinkIfNeeded()
            requestRender()
        }
    }

    func invalidate() {
        renderToken += 1
        stopDisplayLink()
        smoothing = nil
        displayedPose = nil
        previousTimestamp = 0
        contactTransitionPending = false
        drawingView.layer.contents = nil
        lastRenderedPose = nil
        lastRenderedRect = .zero
        lastRenderedBoundsSize = .zero
    }

    /// Apply pose and contact mode as one transition. Entering contact starts
    /// a new reflection session even when the Pencil has not moved; leaving
    /// contact keeps the filter alive for the release fade.
    func update(pose newPose: PencilHoverPoseData, isTouching newIsTouching: Bool) {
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
            drawingView.layer.contents = nil
            lastRenderedPose = nil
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
            renderNow()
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
        // Between background-raster completions, translate the published
        // layer by the smoothed pose delta so the reflection tracks the
        // display rate instead of juddering at the irregular raster
        // publish cadence. The next completion replaces the frame with
        // its exact rect (the residual snap is tiny: that raster was
        // rendered for a near-current pose).
        // Translation compensation only while the ORIENTATION is unchanged:
        // a pure location offset cannot represent a tilt/roll change, and
        // applying it then made the image shear/stretch until the next
        // raster landed.
        if rasterInFlight, let last = lastRenderedPose, let displayed = displayedPose,
           lastRenderedRect != .zero,
           abs(displayed.altitude - last.altitude) < 0.01,
           abs(((displayed.azimuth - last.azimuth + .pi)
               .truncatingRemainder(dividingBy: 2 * .pi) - .pi)) < 0.02,
           abs(((displayed.roll - last.roll + .pi)
               .truncatingRemainder(dividingBy: 2 * .pi) - .pi)) < 0.02 {
            drawingView.frame = lastRenderedRect.offsetBy(
                dx: displayed.location.x - last.location.x,
                dy: displayed.location.y - last.location.y
            )
        }
        if let displayedPose {
            // Once the smoothed pose matches the target, stop the link:
            // idle re-rendering every tick only costs battery and can make
            // a resting pencil look like it is trembling. The next pose
            // change restarts the link via updatePose/show.
            let azimuthDelta = ((targetPose.azimuth - displayedPose.azimuth + .pi)
                .truncatingRemainder(dividingBy: 2 * .pi) - .pi)
            let rollDelta = ((targetPose.roll - displayedPose.roll + .pi)
                .truncatingRemainder(dividingBy: 2 * .pi) - .pi)
            let converged = abs(displayedPose.location.x - targetPose.location.x) < 0.7
                && abs(displayedPose.location.y - targetPose.location.y) < 0.7
                && abs(displayedPose.altitude - targetPose.altitude) < 0.008
                && abs(azimuthDelta) < 0.02
                && abs(displayedPose.hoverDistance - targetPose.hoverDistance) < 0.01
                && abs(rollDelta) < 0.02
            if converged {
                renderNow()
                stopDisplayLink()
                return
            }
        }
        renderNow()
    }

    private func requestRender() {
        // While the display link is smoothing toward the newest pose, it
        // owns rendering (one raster per tick). Immediate renders from
        // SwiftUI updates would rasterize the same movement twice and
        // block the main thread during layout.
        if displayLink != nil {
            pendingRender = true
            return
        }
        renderNow()
    }

    /// Rasterizes the pencil into its bounding box and publishes the image
    /// to the small drawing subview's layer. The container stays a clear,
    /// full-window, hit-transparent shell; all pixels (and the backing
    /// store) live in the pencil-sized subview layer, which the GPU
    /// composites — no full-screen redraw, no manual clearing, no trails.
    private func renderNow() {
        pendingRender = false
        guard let displayedPose, bounds.width > 0, bounds.height > 0 else {
            drawingView.layer.contents = nil
            lastRenderedPose = nil
            return
        }
        let screen = window?.screen ?? UIScreen.main
        let settledOnTarget = self.pose.map { posesClose($0, displayedPose) } ?? true
        if bounds.size == lastRenderedBoundsSize,
           let lastRenderedPose, posesClose(lastRenderedPose, displayedPose),
           !settledOnTarget || lastRenderedScale >= max(screen.scale, 1) - 0.01 {
            return
        }
        // The expensive raster (per-vertex lighting + per-pixel tests)
        // runs on the background queue so the UI thread never stalls
        // behind it. Only one job is ever in flight; poses requested
        // during a flight collapse into one follow-up render, and stale
        // results are discarded by token.
        if rasterInFlight {
            renderAgainAfterFlight = true
            renderToken += 1
            return
        }
        renderToken += 1
        let pose = displayedPose
        let viewSize = bounds.size
        let sample = PencilReflectionTransform.sample(
            for: pose,
            viewSize: viewSize,
            nativeScale: screen.nativeScale,
            pixelSize: screen.nativeBounds.size
        )
        let world = PencilReflectionTransform.worldFromModel(for: sample)
        let projection = PencilReflectionTransform.projection(
            for: sample,
            viewSize: viewSize,
            millimetersPerPoint: PencilReflectionTransform.millimetersPerPoint(
                nativeScale: screen.nativeScale,
                pixelSize: screen.nativeBounds.size
            )
        )
        // While the smoothed pose is still travelling toward the target,
        // rasterize at reduced scale so publishes land more often (less
        // cadence judder); the converged resting pose renders at full
        // native scale with the exact-aspect rect.
        let targetReached = self.pose.map { posesClose($0, displayedPose) } ?? true
        let nativeScale = max(screen.scale, 1)
        // Scale hysteresis: resting hover noise flaps posesClose in and
        // out, which flipped the raster between native and reduced
        // scale — read as a pulsing, trembling size. Once rendered at
        // native scale, stay there until the pose has moved
        // substantially away from the last rendered pose.
        let nearLastRendered: Bool = {
            guard lastRenderedScale >= nativeScale - 0.01,
                  let last = lastRenderedPose else { return false }
            let azimuth = ((pose.azimuth - last.azimuth + .pi)
                .truncatingRemainder(dividingBy: 2 * .pi) - .pi)
            let roll = ((pose.roll - last.roll + .pi)
                .truncatingRemainder(dividingBy: 2 * .pi) - .pi)
            return abs(pose.location.x - last.location.x) < 5
                && abs(pose.location.y - last.location.y) < 5
                && abs(pose.altitude - last.altitude) < 0.05
                && abs(azimuth) < 0.08
                && abs(roll) < 0.08
                && abs(pose.hoverDistance - last.hoverDistance) < 0.05
        }()
        let rasterScale = (targetReached || nearLastRendered)
            ? nativeScale
            : min(nativeScale, 1.5)
        let meshes = PencilReflectionModel.backToFrontMeshes
        rasterInFlight = true
        rasterQueue.async { [weak self] in
            guard let self else { return }
            let rendered = self.rasterizer.render(
                meshes: meshes,
                worldFromModel: world,
                projection: projection,
                sample: sample,
                viewSize: viewSize,
                pixelScale: rasterScale
            )
            DispatchQueue.main.async {
                self.rasterInFlight = false
                // Always publish the just-finished raster (at most one
                // pose behind), then immediately render the newest pose
                // if one was requested during the flight. Discarding
                // results here could leave the view permanently empty.
                if let rendered {
                    self.drawingView.frame = rendered.rect
                    self.drawingView.layer.contentsScale = rendered.scale
                    self.drawingView.layer.contents = rendered.image
                    self.lastRenderedPose = pose
                    self.lastRenderedRect = rendered.rect
                    self.lastRenderedScale = rendered.scale
                    self.lastRenderedBoundsSize = viewSize
                } else {
                    // Degenerate raster: clear rather than leave a
                    // frozen ghost pencil at the previous pose. The
                    // next pose request retries the render.
                    self.drawingView.layer.contents = nil
                    self.lastRenderedPose = nil
                    self.lastRenderedRect = .zero
                    self.lastRenderedScale = 0
                }
                if self.renderAgainAfterFlight {
                    self.renderAgainAfterFlight = false
                    self.renderNow()
                }
            }
        }
    }


    private func posesClose(_ a: PencilHoverPoseData, _ b: PencilHoverPoseData) -> Bool {
        let azimuthDelta = ((b.azimuth - a.azimuth + .pi)
            .truncatingRemainder(dividingBy: 2 * .pi) - .pi)
        let rollDelta = ((b.roll - a.roll + .pi)
            .truncatingRemainder(dividingBy: 2 * .pi) - .pi)
        return abs(a.location.x - b.location.x) < 0.4
            && abs(a.location.y - b.location.y) < 0.4
            && abs(a.altitude - b.altitude) < 0.008
            && abs(azimuthDelta) < 0.02
            && abs(a.hoverDistance - b.hoverDistance) < 0.01
            && abs(rollDelta) < 0.02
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
