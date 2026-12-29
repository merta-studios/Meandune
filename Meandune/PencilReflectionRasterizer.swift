import Foundation
import UIKit
import Metal
import MetalKit
import simd

/// A small z-buffered software rasterizer for the FBX-derived Pencil Pro
/// reflection. Each visible fragment is shaded once, so overlapping triangles
/// cannot accumulate alpha or expose their internal edges.
final class PencilReflectionRasterizer {
    private struct Vertex {
        let point: SIMD2<Float>
        let inverseW: Float
        let color: SIMD3<Float>
        let worldHeight: Float
    }

    private struct Triangle {
        let a: Vertex
        let b: Vertex
        let c: Vertex
        let depth: Float
    }

    // A full-screen 2x buffer can otherwise consume hundreds of megabytes on
    // a large iPad. The image is scaled back to the UIView's point size.
    private static let maximumPixelCount = 2_000_000
    private static let maximumDimension = 4_096

    private var pixelWidth = 0
    private var pixelHeight = 0
    private var colorStorage: UnsafeMutablePointer<UInt8>?
    private var depthStorage: UnsafeMutablePointer<Float>?

    deinit {
        colorStorage?.deallocate()
        depthStorage?.deallocate()
    }

    private func ensureStorage(width: Int, height: Int) {
        guard width != pixelWidth || height != pixelHeight else { return }
        colorStorage?.deallocate()
        depthStorage?.deallocate()
        pixelWidth = width
        pixelHeight = height
        let count = width * height
        colorStorage = UnsafeMutablePointer<UInt8>.allocate(capacity: count * 4)
        depthStorage = UnsafeMutablePointer<Float>.allocate(capacity: count)
    }

    func render(
        meshes: [PencilReflectionMesh],
        worldFromModel: simd_float4x4,
        projection: simd_float4x4,
        sample: PencilReflectionSample,
        viewSize: CGSize,
        pixelScale: CGFloat
    ) -> CGImage? {
        guard viewSize.width.isFinite, viewSize.height.isFinite,
              viewSize.width > 0, viewSize.height > 0 else { return nil }

        // Two times the point resolution is sufficient for a smooth reflection
        // and avoids the memory cost of a native-scale 3x full-screen buffer.
        var scale = Float(min(max(pixelScale, 1), 2))
        var width = 1
        var height = 1
        for _ in 0..<12 {
            width = max(1, Int((viewSize.width * CGFloat(scale)).rounded()))
            height = max(1, Int((viewSize.height * CGFloat(scale)).rounded()))
            let tooLarge = width > Self.maximumDimension
                || height > Self.maximumDimension
                || width * height > Self.maximumPixelCount
            if !tooLarge || scale <= 0.5 { break }
            scale *= 0.75
        }
        guard width > 0, height > 0,
              width <= Self.maximumDimension, height <= Self.maximumDimension,
              width * height <= Self.maximumPixelCount else { return nil }

        ensureStorage(width: width, height: height)
        guard let colors = colorStorage, let depths = depthStorage else {
            return nil
        }
        let count = width * height
        memset(colors, 0, count * 4)
        // A large finite value is safer than infinity with fast-math settings.
        memset(depths, 0x7f, count * MemoryLayout<Float>.size)

        var triangles: [Triangle] = []
        triangles.reserveCapacity(meshes.reduce(0) { $0 + $1.indices.count / 3 })
        for mesh in meshes {
            var vertices: [Vertex?] = []
            vertices.reserveCapacity(mesh.vertices.count)
            for vertex in mesh.vertices {
                let world = PencilReflectionTransform.worldPoint(
                    vertex.position,
                    worldFromModel: worldFromModel
                )
                let clip = PencilReflectionTransform.clipPoint(
                    world,
                    projection: projection
                )
                guard clip.w > 0.000001, clip.w.isFinite else {
                    vertices.append(nil)
                    continue
                }
                let point = PencilReflectionTransform.screenPoint(
                    for: clip,
                    viewSize: viewSize
                )
                vertices.append(Vertex(
                    point: SIMD2<Float>(
                        x: Float(point.x) * scale,
                        y: Float(point.y) * scale
                    ),
                    inverseW: 1 / clip.w,
                    color: PencilReflectionTransform.lightColor(
                        normal: vertex.normal,
                        modelPosition: vertex.position,
                        worldPosition: world,
                        worldFromModel: worldFromModel,
                        sample: sample,
                        isTip: mesh.isTip
                    ),
                    worldHeight: world.z
                ))
            }
            for start in stride(from: 0, to: mesh.indices.count, by: 3) {
                guard let a = vertices[Int(mesh.indices[start])],
                      let b = vertices[Int(mesh.indices[start + 1])],
                      let c = vertices[Int(mesh.indices[start + 2])] else {
                    continue
                }
                triangles.append(Triangle(
                    a: a,
                    b: b,
                    c: c,
                    depth: (a.worldHeight + b.worldHeight + c.worldHeight) / 3
                ))
            }
        }

        // The order is deterministic; the depth buffer remains authoritative.
        triangles.sort { $0.depth > $1.depth }
        for triangle in triangles {
            rasterize(
                triangle,
                width: width,
                height: height,
                colors: colors,
                depths: depths
            )
        }

        guard let context = CGContext(
            data: colors,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        return context.makeImage()
    }

    private func edge(_ a: SIMD2<Float>, _ b: SIMD2<Float>, _ p: SIMD2<Float>) -> Float {
        (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
    }

    private func rasterize(
        _ triangle: Triangle,
        width: Int,
        height: Int,
        colors: UnsafeMutablePointer<UInt8>,
        depths: UnsafeMutablePointer<Float>
    ) {
        let a = triangle.a
        let b = triangle.b
        let c = triangle.c
        let area = edge(a.point, b.point, c.point)
        guard abs(area) > 0.0001 else { return }
        let minX = max(0, Int(floor(min(a.point.x, min(b.point.x, c.point.x)))))
        let maxX = min(width - 1, Int(ceil(max(a.point.x, max(b.point.x, c.point.x)))))
        let minY = max(0, Int(floor(min(a.point.y, min(b.point.y, c.point.y)))))
        let maxY = min(height - 1, Int(ceil(max(a.point.y, max(b.point.y, c.point.y)))))
        guard minX <= maxX, minY <= maxY else { return }

        for y in minY...maxY {
            for x in minX...maxX {
                let p = SIMD2<Float>(x: Float(x) + 0.5, y: Float(y) + 0.5)
                let wa = edge(b.point, c.point, p) / area
                let wb = edge(c.point, a.point, p) / area
                let wc = edge(a.point, b.point, p) / area
                guard wa >= -0.0001, wb >= -0.0001, wc >= -0.0001 else { continue }

                // Perspective-correct interpolation is important for the
                // mirror projection: clip.w varies along the pencil axis.
                let denominator = wa * a.inverseW + wb * b.inverseW + wc * c.inverseW
                guard denominator > 0.000001, denominator.isFinite else { continue }
                let pa = wa * a.inverseW / denominator
                let pb = wb * b.inverseW / denominator
                let pc = wc * c.inverseW / denominator
                let worldHeight = pa * a.worldHeight + pb * b.worldHeight + pc * c.worldHeight
                let pixel = y * width + x
                // The virtual eye is at negative z. Smaller world z is nearer.
                guard worldHeight < depths[pixel] else { continue }
                depths[pixel] = worldHeight

                let fog = PencilReflectionTransform.hidden(for: worldHeight)
                // Distance changes only coverage. In particular, do not mix
                // the model toward a dark background color as fog increases.
                let alpha = 1 - fog
                let linear = pa * a.color + pb * b.color + pc * c.color
                func channel(_ index: Int, _ vector: SIMD3<Float>) -> Float {
                    switch index {
                    case 0: return vector.x
                    case 1: return vector.y
                    default: return vector.z
                    }
                }
                func shadedChannel(_ index: Int) -> Float {
                    sqrt(Self.clamp(channel(index, linear)))
                }
                let display = SIMD3<Float>(
                    x: shadedChannel(0),
                    y: shadedChannel(1),
                    z: shadedChannel(2)
                )
                colors[pixel * 4] = Self.byte(display.x * alpha)
                colors[pixel * 4 + 1] = Self.byte(display.y * alpha)
                colors[pixel * 4 + 2] = Self.byte(display.z * alpha)
                colors[pixel * 4 + 3] = Self.byte(alpha)
            }
        }
    }

    private static func clamp(_ value: Float) -> Float {
        min(max(value, 0), 1)
    }

    private static func byte(_ value: Float) -> UInt8 {
        UInt8(clamp(value) * 255 + 0.5)
    }
}
/// GPU renderer for the single Pencil Pro reflection. The mesh data stays in
/// the existing PNC2 resources; the compiled Metal library is bundled by Xcode.
final class PencilReflectionMetalRenderer {
    static let sampleCount = 4
    private static let baseOpacity: Float = 1

    /// Scalar floats deliberately match the Metal vertex struct byte for byte.
    private struct Vertex {
        var px: Float
        var py: Float
        var pz: Float
        var nx: Float
        var ny: Float
        var nz: Float

        init(_ vertex: PencilReflectionVertex) {
            px = vertex.position.x
            py = vertex.position.y
            pz = vertex.position.z
            nx = vertex.normal.x
            ny = vertex.normal.y
            nz = vertex.normal.z
        }
    }

    private struct Mesh {
        let vertexBuffer: MTLBuffer
        let indexBuffer: MTLBuffer
        let indexCount: Int
    }

    private let commandQueue: MTLCommandQueue
    private let pipelineState: MTLRenderPipelineState
    private let depthStencilState: MTLDepthStencilState
    private let shaft: Mesh
    private let tip: Mesh
    private let worldBuffer: MTLBuffer
    private let projectionBuffer: MTLBuffer
    private let eyeBuffer: MTLBuffer
    private let axisBuffer: MTLBuffer
    private let settingsBuffer: MTLBuffer

    init?(device: MTLDevice) {
        guard let queue = device.makeCommandQueue(),
              let library = device.makeDefaultLibrary(),
              let vertexFunction = library.makeFunction(name: "pencilVertexShader"),
              let fragmentFunction = library.makeFunction(name: "pencilFragmentShader"),
              let shaft = Self.makeMesh(device: device, mesh: PencilReflectionModel.shaft),
              let tip = Self.makeMesh(device: device, mesh: PencilReflectionModel.tip),
              let worldBuffer = device.makeBuffer(
                length: MemoryLayout<simd_float4x4>.stride,
                options: .storageModeShared
              ),
              let projectionBuffer = device.makeBuffer(
                length: MemoryLayout<simd_float4x4>.stride,
                options: .storageModeShared
              ),
              let eyeBuffer = device.makeBuffer(length: 16, options: .storageModeShared),
              let axisBuffer = device.makeBuffer(length: 16, options: .storageModeShared),
              let settingsBuffer = device.makeBuffer(length: 16, options: .storageModeShared)
        else { return nil }

        let pipelineDescriptor = MTLRenderPipelineDescriptor()
        pipelineDescriptor.vertexFunction = vertexFunction
        pipelineDescriptor.fragmentFunction = fragmentFunction
        pipelineDescriptor.rasterSampleCount = Self.sampleCount
        pipelineDescriptor.depthAttachmentPixelFormat = .depth32Float
        pipelineDescriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        pipelineDescriptor.colorAttachments[0].isBlendingEnabled = true
        pipelineDescriptor.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        pipelineDescriptor.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        pipelineDescriptor.colorAttachments[0].sourceAlphaBlendFactor = .one
        pipelineDescriptor.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha
        guard let pipelineState = try? device.makeRenderPipelineState(descriptor: pipelineDescriptor) else {
            return nil
        }

        let depthDescriptor = MTLDepthStencilDescriptor()
        depthDescriptor.depthCompareFunction = .less
        depthDescriptor.isDepthWriteEnabled = true
        guard let depthStencilState = device.makeDepthStencilState(descriptor: depthDescriptor) else {
            return nil
        }

        commandQueue = queue
        self.pipelineState = pipelineState
        self.depthStencilState = depthStencilState
        self.shaft = shaft
        self.tip = tip
        self.worldBuffer = worldBuffer
        self.projectionBuffer = projectionBuffer
        self.eyeBuffer = eyeBuffer
        self.axisBuffer = axisBuffer
        self.settingsBuffer = settingsBuffer
    }

    private static func makeBuffer<T>(
        device: MTLDevice,
        values: [T]
    ) -> MTLBuffer? {
        guard !values.isEmpty else { return nil }
        return values.withUnsafeBytes { rawBuffer in
            guard let baseAddress = rawBuffer.baseAddress else { return nil }
            return device.makeBuffer(
                bytes: baseAddress,
                length: rawBuffer.count,
                options: .storageModeShared
            )
        }
    }

    private static func makeMesh(
        device: MTLDevice,
        mesh: PencilReflectionMesh
    ) -> Mesh? {
        let vertices = mesh.vertices.map(Vertex.init)
        guard let vertexBuffer = makeBuffer(device: device, values: vertices),
              let indexBuffer = makeBuffer(device: device, values: mesh.indices) else {
            return nil
        }
        return Mesh(
            vertexBuffer: vertexBuffer,
            indexBuffer: indexBuffer,
            indexCount: mesh.indices.count
        )
    }

    private func copy<T>(_ value: T, into buffer: MTLBuffer) {
        withUnsafeBytes(of: value) { rawBuffer in
            buffer.contents().copyMemory(from: rawBuffer.baseAddress!, byteCount: rawBuffer.count)
        }
    }

    func render(
        in view: MTKView,
        worldFromModel: simd_float4x4,
        projection: simd_float4x4,
        sample: PencilReflectionSample
    ) {
        guard let drawable = view.currentDrawable,
              let renderPass = view.currentRenderPassDescriptor else { return }

        copy(worldFromModel, into: worldBuffer)
        copy(projection, into: projectionBuffer)
        // The projection uses the virtual eye below the glass. The fragment
        // shader uses the same eye position for neutral view-dependent light.
        copy(
            SIMD4<Float>(
                x: sample.tip.x,
                y: sample.tip.y,
                z: -PencilReflectionTransform.eyeHeight,
                w: 1
            ),
            into: eyeBuffer
        )
        let axis = worldFromModel.columns.2
        copy(SIMD4<Float>(x: axis.x, y: axis.y, z: axis.z, w: 0), into: axisBuffer)
        copy(
            SIMD4<Float>(
                x: PencilReflectionTransform.fogStart,
                y: PencilReflectionTransform.fogEnd,
                z: Self.baseOpacity,
                w: 0
            ),
            into: settingsBuffer
        )

        renderPass.colorAttachments[0].loadAction = .clear
        renderPass.colorAttachments[0].clearColor = MTLClearColor(
            red: 0,
            green: 0,
            blue: 0,
            alpha: 0
        )
        renderPass.colorAttachments[0].storeAction = .multisampleResolve
        renderPass.depthAttachment.loadAction = .clear
        renderPass.depthAttachment.clearDepth = 1
        renderPass.depthAttachment.storeAction = .dontCare

        guard let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPass) else {
            return
        }
        encoder.setRenderPipelineState(pipelineState)
        encoder.setDepthStencilState(depthStencilState)
        encoder.setCullMode(.none)
        encoder.setViewport(MTLViewport(
            originX: 0,
            originY: 0,
            width: Double(drawable.texture.width),
            height: Double(drawable.texture.height),
            znear: 0,
            zfar: 1
        ))
        encoder.setVertexBuffer(worldBuffer, offset: 0, index: 1)
        encoder.setVertexBuffer(projectionBuffer, offset: 0, index: 2)
        encoder.setFragmentBuffer(eyeBuffer, offset: 0, index: 0)
        encoder.setFragmentBuffer(axisBuffer, offset: 0, index: 1)
        encoder.setFragmentBuffer(settingsBuffer, offset: 0, index: 2)

        for mesh in [shaft, tip] {
            encoder.setVertexBuffer(mesh.vertexBuffer, offset: 0, index: 0)
            encoder.drawIndexedPrimitives(
                type: .triangle,
                indexCount: mesh.indexCount,
                indexType: .uint16,
                indexBuffer: mesh.indexBuffer,
                indexBufferOffset: 0
            )
        }
        encoder.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
}
