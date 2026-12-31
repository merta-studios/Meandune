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
    private static let maximumPixelCount = 900_000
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
    ) -> (image: CGImage, rect: CGRect, scale: CGFloat)? {
        guard viewSize.width.isFinite, viewSize.height.isFinite,
              viewSize.width > 0, viewSize.height > 0 else { return nil }

        // Project every vertex once in point coordinates and find the
        // pencil's bounding box. Only that box is rasterized, at native
        // resolution: rasterizing the whole screen every frame (with the
        // scale then reduced to fit the pixel cap) is what made the
        // reflection laggy and blocky.
        struct RawVertex {
            var point: SIMD2<Float>
            var inverseW: Float
            var color: SIMD3<Float>
            var worldHeight: Float
        }
        var rawMeshes: [[RawVertex?]] = []
        rawMeshes.reserveCapacity(meshes.count)
        var minPoint = SIMD2<Float>(x: .infinity, y: .infinity)
        var maxPoint = SIMD2<Float>(x: -.infinity, y: -.infinity)
        for mesh in meshes {
            var raw: [RawVertex?] = []
            raw.reserveCapacity(mesh.vertices.count)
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
                    raw.append(nil)
                    continue
                }
                let point = PencilReflectionTransform.screenPoint(
                    for: clip,
                    viewSize: viewSize
                )
                let p = SIMD2<Float>(x: Float(point.x), y: Float(point.y))
                raw.append(RawVertex(
                    point: p,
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
                minPoint.x = min(minPoint.x, p.x)
                minPoint.y = min(minPoint.y, p.y)
                maxPoint.x = max(maxPoint.x, p.x)
                maxPoint.y = max(maxPoint.y, p.y)
            }
            rawMeshes.append(raw)
        }
        guard minPoint.x.isFinite, maxPoint.x.isFinite else { return nil }

        let padding: Float = 6
        let boxMin = SIMD2<Float>(
            x: max(0, minPoint.x - padding),
            y: max(0, minPoint.y - padding)
        )
        let boxMax = SIMD2<Float>(
            x: min(Float(viewSize.width), maxPoint.x + padding),
            y: min(Float(viewSize.height), maxPoint.y + padding)
        )
        let boxWidth = boxMax.x - boxMin.x
        let boxHeight = boxMax.y - boxMin.y
        guard boxWidth > 0, boxHeight > 0 else { return nil }

        var scale = Float(min(max(pixelScale, 1), 3))
        var width = 1
        var height = 1
        for _ in 0..<12 {
            width = max(1, Int((boxWidth * scale).rounded()))
            height = max(1, Int((boxHeight * scale).rounded()))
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
        for (meshIndex, mesh) in meshes.enumerated() {
            var vertices: [Vertex?] = []
            vertices.reserveCapacity(mesh.vertices.count)
            for rawVertex in rawMeshes[meshIndex] {
                guard let rawVertex else {
                    vertices.append(nil)
                    continue
                }
                vertices.append(Vertex(
                    point: (rawVertex.point - boxMin) * scale,
                    inverseW: rawVertex.inverseW,
                    color: rawVertex.color,
                    worldHeight: rawVertex.worldHeight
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
        applyFinalTransparency(colors: colors, depths: depths, count: count)

        guard let context = CGContext(
            data: colors,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        guard let image = context.makeImage() else { return nil }
        return (
            image,
            // The rect MUST match the image's pixel aspect exactly:
            // width/height are rounded pixel counts, so returning the
            // unrounded box size made the layer stretch/squash the image
            // by the rounding delta (worst on small boxes at steep angles).
            CGRect(
                x: CGFloat(boxMin.x),
                y: CGFloat(boxMin.y),
                width: CGFloat(width) / CGFloat(scale),
                height: CGFloat(height) / CGFloat(scale)
            ),
            // The scale actually used after the pixel cap: the layer's
            // contentsScale must match the image's pixel density exactly,
            // otherwise the reflection is resampled (blurry/stretched).
            CGFloat(scale)
        )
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

                // Rasterize opaque color first. Fog is applied only after
                // the nearest visible fragment has won the depth test, so
                // internal surfaces cannot show through the model.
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
                colors[pixel * 4] = Self.byte(display.x)
                colors[pixel * 4 + 1] = Self.byte(display.y)
                colors[pixel * 4 + 2] = Self.byte(display.z)
                colors[pixel * 4 + 3] = 255
            }
        }
    }

    /// Applies fog to the completed, depth-resolved image rather than to
    /// individual model surfaces. The color buffer is premultiplied only here.
    private func applyFinalTransparency(
        colors: UnsafeMutablePointer<UInt8>,
        depths: UnsafeMutablePointer<Float>,
        count: Int
    ) {
        for pixel in 0..<count {
            let worldHeight = depths[pixel]
            guard worldHeight < 1.0e30 else { continue }
            let alpha = Self.clamp(1 - PencilReflectionTransform.hidden(for: worldHeight))
            for channel in 0..<3 {
                let index = pixel * 4 + channel
                let opaque = Float(colors[index]) / 255
                colors[index] = Self.byte(opaque * alpha)
            }
            colors[pixel * 4 + 3] = Self.byte(alpha)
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

    private let device: MTLDevice
    private let commandQueue: MTLCommandQueue
    private let pipelineState: MTLRenderPipelineState
    private let postPipelineState: MTLRenderPipelineState
    private let depthStencilState: MTLDepthStencilState
    private var sceneColorTexture: MTLTexture?
    private var sceneResolvedTexture: MTLTexture?
    private var sceneDepthTexture: MTLTexture?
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
              let postVertexFunction = library.makeFunction(name: "pencilPostVertexShader"),
              let postFragmentFunction = library.makeFunction(name: "pencilPostFragmentShader"),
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
        // The scene is rendered opaque into an offscreen texture. Alpha is
        // applied only by the final full-screen pass.
        pipelineDescriptor.colorAttachments[0].isBlendingEnabled = false
        pipelineDescriptor.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        pipelineDescriptor.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        pipelineDescriptor.colorAttachments[0].sourceAlphaBlendFactor = .one
        pipelineDescriptor.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha
        guard let pipelineState = try? device.makeRenderPipelineState(descriptor: pipelineDescriptor) else {
            return nil
        }

        let postDescriptor = MTLRenderPipelineDescriptor()
        postDescriptor.vertexFunction = postVertexFunction
        postDescriptor.fragmentFunction = postFragmentFunction
        postDescriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        guard let postPipelineState = try? device.makeRenderPipelineState(descriptor: postDescriptor) else {
            return nil
        }

        let depthDescriptor = MTLDepthStencilDescriptor()
        depthDescriptor.depthCompareFunction = .less
        depthDescriptor.isDepthWriteEnabled = true
        guard let depthStencilState = device.makeDepthStencilState(descriptor: depthDescriptor) else {
            return nil
        }

        self.device = device
        commandQueue = queue
        self.pipelineState = pipelineState
        self.postPipelineState = postPipelineState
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

    private func ensureSceneTextures(width: Int, height: Int) -> Bool {
        guard width > 0, height > 0 else { return false }
        if let color = sceneColorTexture, let resolved = sceneResolvedTexture,
           let depth = sceneDepthTexture,
           color.width == width, color.height == height,
           resolved.width == width, resolved.height == height,
           depth.width == width, depth.height == height,
           color.sampleCount == Self.sampleCount,
           depth.sampleCount == Self.sampleCount {
            return true
        }
        // Multisampled scene targets give smooth subpixel edges at the tip,
        // collar and end caps; the single-sample resolved texture is what
        // the final pass samples.
        let colorDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        colorDescriptor.usage = [.renderTarget]
        colorDescriptor.storageMode = .private
        colorDescriptor.sampleCount = Self.sampleCount
        guard let color = device.makeTexture(descriptor: colorDescriptor) else { return false }

        let resolvedDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        resolvedDescriptor.usage = [.renderTarget, .shaderRead]
        resolvedDescriptor.storageMode = .private
        resolvedDescriptor.sampleCount = 1
        guard let resolved = device.makeTexture(descriptor: resolvedDescriptor) else { return false }

        let depthDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .depth32Float,
            width: width,
            height: height,
            mipmapped: false
        )
        depthDescriptor.usage = .renderTarget
        depthDescriptor.storageMode = .private
        depthDescriptor.sampleCount = Self.sampleCount
        guard let depth = device.makeTexture(descriptor: depthDescriptor) else { return false }
        sceneColorTexture = color
        sceneResolvedTexture = resolved
        sceneDepthTexture = depth
        return true
    }

    func render(
        in view: MTKView,
        worldFromModel: simd_float4x4,
        projection: simd_float4x4,
        sample: PencilReflectionSample
    ) {
        guard let drawable = view.currentDrawable,
              let finalPass = view.currentRenderPassDescriptor,
              drawable.texture.width > 0, drawable.texture.height > 0,
              drawable.texture.width <= 8192, drawable.texture.height <= 8192,
              ensureSceneTextures(
                width: drawable.texture.width,
                height: drawable.texture.height
              ),
              let sceneColor = sceneColorTexture,
              let sceneResolved = sceneResolvedTexture,
              let sceneDepth = sceneDepthTexture else { return }
        let width = drawable.texture.width
        let height = drawable.texture.height

        copy(worldFromModel, into: worldBuffer)
        copy(projection, into: projectionBuffer)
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
                w: PencilReflectionTransform.shadowColorScale
            ),
            into: settingsBuffer
        )

        let scenePass = MTLRenderPassDescriptor()
        scenePass.colorAttachments[0].texture = sceneColor
        scenePass.colorAttachments[0].loadAction = .clear
        scenePass.colorAttachments[0].clearColor = MTLClearColor(
            red: 0, green: 0, blue: 0, alpha: 0
        )
        scenePass.colorAttachments[0].storeAction = .multisampleResolve
        scenePass.colorAttachments[0].resolveTexture = sceneResolved
        scenePass.depthAttachment.texture = sceneDepth
        scenePass.depthAttachment.loadAction = .clear
        scenePass.depthAttachment.clearDepth = 1
        scenePass.depthAttachment.storeAction = .dontCare

        finalPass.colorAttachments[0].loadAction = .clear
        finalPass.colorAttachments[0].clearColor = MTLClearColor(
            red: 0, green: 0, blue: 0, alpha: 0
        )
        finalPass.colorAttachments[0].storeAction = .store

        guard let commandBuffer = commandQueue.makeCommandBuffer(),
              let sceneEncoder = commandBuffer.makeRenderCommandEncoder(descriptor: scenePass) else {
            return
        }
        sceneEncoder.setRenderPipelineState(pipelineState)
        sceneEncoder.setDepthStencilState(depthStencilState)
        sceneEncoder.setCullMode(.none)
        sceneEncoder.setViewport(MTLViewport(
            originX: 0,
            originY: 0,
            width: Double(width),
            height: Double(height),
            znear: 0,
            zfar: 1
        ))
        sceneEncoder.setVertexBuffer(worldBuffer, offset: 0, index: 1)
        sceneEncoder.setVertexBuffer(projectionBuffer, offset: 0, index: 2)
        sceneEncoder.setFragmentBuffer(eyeBuffer, offset: 0, index: 0)
        sceneEncoder.setFragmentBuffer(axisBuffer, offset: 0, index: 1)
        sceneEncoder.setFragmentBuffer(settingsBuffer, offset: 0, index: 2)

        for mesh in [shaft, tip] {
            sceneEncoder.setVertexBuffer(mesh.vertexBuffer, offset: 0, index: 0)
            sceneEncoder.drawIndexedPrimitives(
                type: .triangle,
                indexCount: mesh.indexCount,
                indexType: .uint16,
                indexBuffer: mesh.indexBuffer,
                indexBufferOffset: 0
            )
        }
        sceneEncoder.endEncoding()

        // The offscreen scene contains unpremultiplied color and the coverage
        // of the final visible fragment. This pass applies that coverage to
        // the completed image instead of blending individual model surfaces.
        guard let finalEncoder = commandBuffer.makeRenderCommandEncoder(descriptor: finalPass) else {
            return
        }
        finalEncoder.setRenderPipelineState(postPipelineState)
        finalEncoder.setFragmentTexture(sceneResolved, index: 0)
        finalEncoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        finalEncoder.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
}
