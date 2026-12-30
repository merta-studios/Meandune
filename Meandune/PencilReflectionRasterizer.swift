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
    private static let sampleCount = 4 // 2×2 samples per internal pixel

    private var pixelWidth = 0
    private var pixelHeight = 0
    /// Resolved, premultiplied RGBA output.
    private var colorStorage: UnsafeMutablePointer<UInt8>?
    /// Unresolved display-referred RGBA samples, four per pixel.
    private var sampleColorStorage: UnsafeMutablePointer<UInt8>?
    /// One depth value per sample preserves the z-buffer at silhouette edges.
    private var depthStorage: UnsafeMutablePointer<Float>?

    deinit {
        colorStorage?.deallocate()
        sampleColorStorage?.deallocate()
        depthStorage?.deallocate()
    }

    private func ensureStorage(width: Int, height: Int) {
        guard width != pixelWidth || height != pixelHeight else { return }
        colorStorage?.deallocate()
        sampleColorStorage?.deallocate()
        depthStorage?.deallocate()
        pixelWidth = width
        pixelHeight = height
        let count = width * height
        colorStorage = UnsafeMutablePointer<UInt8>.allocate(capacity: count * 4)
        sampleColorStorage = UnsafeMutablePointer<UInt8>.allocate(
            capacity: count * Self.sampleCount * 4
        )
        depthStorage = UnsafeMutablePointer<Float>.allocate(
            capacity: count * Self.sampleCount
        )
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
        guard let colors = colorStorage, let sampleColors = sampleColorStorage,
              let depths = depthStorage else { return nil }
        let count = width * height
        memset(colors, 0, count * 4)
        memset(sampleColors, 0, count * Self.sampleCount * 4)
        // A large finite value is safer than infinity with fast-math settings.
        memset(
            depths,
            0x7f,
            count * Self.sampleCount * MemoryLayout<Float>.size
        )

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
                guard a.worldHeight.isFinite, b.worldHeight.isFinite,
                      c.worldHeight.isFinite else { continue }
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
                colors: sampleColors,
                depths: depths
            )
        }
        resolveSamples(
            samples: sampleColors,
            depths: depths,
            colors: colors,
            count: count
        )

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
        func finiteVertex(_ vertex: Vertex) -> Bool {
            vertex.point.x.isFinite && vertex.point.y.isFinite
                && vertex.inverseW.isFinite
                && vertex.color.x.isFinite && vertex.color.y.isFinite
                && vertex.color.z.isFinite && vertex.worldHeight.isFinite
        }
        guard finiteVertex(a), finiteVertex(b), finiteVertex(c) else { return }
        let area = edge(a.point, b.point, c.point)
        guard area.isFinite, abs(area) > 0.0001 else { return }
        // Never convert an unbounded floating-point coordinate to Int. The
        // rasterizer only needs bounds in the destination image; clamping here
        // also prevents huge offscreen triangles from causing a trap.
        let minXValue = min(a.point.x, min(b.point.x, c.point.x))
        let maxXValue = max(a.point.x, max(b.point.x, c.point.x))
        let minYValue = min(a.point.y, min(b.point.y, c.point.y))
        let maxYValue = max(a.point.y, max(b.point.y, c.point.y))
        let safeMinX = min(max(minXValue, -1), Float(width))
        let safeMaxX = min(max(maxXValue, -1), Float(width))
        let safeMinY = min(max(minYValue, -1), Float(height))
        let safeMaxY = min(max(maxYValue, -1), Float(height))
        let minX = max(0, Int(floor(safeMinX)))
        let maxX = min(width - 1, Int(ceil(safeMaxX)))
        let minY = max(0, Int(floor(safeMinY)))
        let maxY = min(height - 1, Int(ceil(safeMaxY)))
        guard minX <= maxX, minY <= maxY else { return }

        for y in minY...maxY {
            for x in minX...maxX {
                let pixel = y * width + x
                // Four subpixel samples give smooth tip, collar and lower-end
                // silhouettes while retaining an independent depth per sample.
                for sampleY in 0..<2 {
                    for sampleX in 0..<2 {
                        let p = SIMD2<Float>(
                            x: Float(x) + (sampleX == 0 ? 0.25 : 0.75),
                            y: Float(y) + (sampleY == 0 ? 0.25 : 0.75)
                        )
                        let wa = edge(b.point, c.point, p) / area
                        let wb = edge(c.point, a.point, p) / area
                        let wc = edge(a.point, b.point, p) / area
                        guard wa >= -0.0001, wb >= -0.0001, wc >= -0.0001 else { continue }

                        // Perspective-correct interpolation is important for
                        // the mirror projection: clip.w varies along the axis.
                        let denominator = wa * a.inverseW + wb * b.inverseW + wc * c.inverseW
                        guard denominator > 0.000001, denominator.isFinite else { continue }
                        let pa = wa * a.inverseW / denominator
                        let pb = wb * b.inverseW / denominator
                        let pc = wc * c.inverseW / denominator
                        let worldHeight = pa * a.worldHeight + pb * b.worldHeight + pc * c.worldHeight
                        let sample = sampleY * 2 + sampleX
                        let sampleIndex = pixel * Self.sampleCount + sample
                        // The virtual eye is at negative z. Smaller world z is nearer.
                        guard worldHeight < depths[sampleIndex] else { continue }
                        depths[sampleIndex] = worldHeight

                        // Fog is resolved only after the nearest visible sample
                        // wins, so internal surfaces cannot show through.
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
                        let colorIndex = sampleIndex * 4
                        colors[colorIndex] = Self.byte(display.x)
                        colors[colorIndex + 1] = Self.byte(display.y)
                        colors[colorIndex + 2] = Self.byte(display.z)
                        colors[colorIndex + 3] = 255
                    }
                }
            }
        }
    }

    /// Resolve 2×2 samples into coverage-aware, premultiplied RGBA. Averaging
    /// only covered samples avoids dark fringes at the tip and collar.
    private func resolveSamples(
        samples: UnsafeMutablePointer<UInt8>,
        depths: UnsafeMutablePointer<Float>,
        colors: UnsafeMutablePointer<UInt8>,
        count: Int
    ) {
        for pixel in 0..<count {
            var red: Float = 0
            var green: Float = 0
            var blue: Float = 0
            var covered = 0
            var nearest = Float.greatestFiniteMagnitude
            for sample in 0..<Self.sampleCount {
                let sampleIndex = pixel * Self.sampleCount + sample
                nearest = min(nearest, depths[sampleIndex])
                let colorIndex = sampleIndex * 4
                guard samples[colorIndex + 3] != 0 else { continue }
                red += Float(samples[colorIndex])
                green += Float(samples[colorIndex + 1])
                blue += Float(samples[colorIndex + 2])
                covered += 1
            }
            guard covered > 0 else {
                for channel in 0..<4 { colors[pixel * 4 + channel] = 0 }
                continue
            }
            let coverage = Float(covered) / Float(Self.sampleCount)
            let fogAlpha = Self.clamp(
                1 - PencilReflectionTransform.hidden(for: nearest)
            )
            let alpha = coverage * fogAlpha
            let divisor = Float(covered) * 255
            colors[pixel * 4] = Self.byte((red / divisor) * alpha)
            colors[pixel * 4 + 1] = Self.byte((green / divisor) * alpha)
            colors[pixel * 4 + 2] = Self.byte((blue / divisor) * alpha)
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
    /// The final drawable does not need another multisample pass. The
    /// offscreen scene uses 4× MSAA and resolves before the post shader.
    static let sampleCount = 1
    private static let sceneSampleCount = 4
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
    private var sceneMultisampleColorTexture: MTLTexture?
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
        pipelineDescriptor.rasterSampleCount = Self.sceneSampleCount
        pipelineDescriptor.depthAttachmentPixelFormat = .depth32Float
        pipelineDescriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        // The scene writes premultiplied color and coverage into an offscreen
        // texture. Resolve combines both before the final full-screen pass.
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
        postDescriptor.rasterSampleCount = Self.sampleCount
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
        if let color = sceneColorTexture, let multisampleColor = sceneMultisampleColorTexture,
           let depth = sceneDepthTexture,
           color.width == width, color.height == height,
           multisampleColor.width == width, multisampleColor.height == height,
           depth.width == width, depth.height == height {
            return true
        }
        let colorDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        colorDescriptor.usage = [.renderTarget, .shaderRead]
        colorDescriptor.storageMode = .private
        guard let color = device.makeTexture(descriptor: colorDescriptor) else { return false }

        let multisampleColorDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        // A render-pass attachment with multiple samples must use a
        // multisample texture type, not the default single-sample 2D type.
        // The single-sample resolve texture remains `.type2D`.
        multisampleColorDescriptor.textureType = .type2DMultisample
        multisampleColorDescriptor.sampleCount = Self.sceneSampleCount
        multisampleColorDescriptor.usage = .renderTarget
        multisampleColorDescriptor.storageMode = .private
        guard let multisampleColor = device.makeTexture(
            descriptor: multisampleColorDescriptor
        ) else { return false }

        let depthDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .depth32Float,
            width: width,
            height: height,
            mipmapped: false
        )
        depthDescriptor.textureType = .type2DMultisample
        depthDescriptor.sampleCount = Self.sceneSampleCount
        depthDescriptor.usage = .renderTarget
        depthDescriptor.storageMode = .private
        guard let depth = device.makeTexture(descriptor: depthDescriptor) else { return false }
        sceneColorTexture = color
        sceneMultisampleColorTexture = multisampleColor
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
              ensureSceneTextures(
                width: drawable.texture.width,
                height: drawable.texture.height
              ),
              let sceneColor = sceneColorTexture,
              let sceneMultisampleColor = sceneMultisampleColorTexture,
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
        let hover = sample.height / PencilReflectionTransform.maximumHoverHeight
        copy(
            SIMD4<Float>(x: axis.x, y: axis.y, z: axis.z, w: hover),
            into: axisBuffer
        )
        copy(
            SIMD4<Float>(
                x: PencilReflectionTransform.fogStart,
                y: PencilReflectionTransform.fogEnd,
                z: Self.baseOpacity,
                w: PencilReflectionTransform.reflectionColorScale
            ),
            into: settingsBuffer
        )

        let scenePass = MTLRenderPassDescriptor()
        scenePass.colorAttachments[0].texture = sceneMultisampleColor
        scenePass.colorAttachments[0].resolveTexture = sceneColor
        scenePass.colorAttachments[0].loadAction = .clear
        scenePass.colorAttachments[0].clearColor = MTLClearColor(
            red: 0, green: 0, blue: 0, alpha: 0
        )
        scenePass.colorAttachments[0].storeAction = .multisampleResolve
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

        // The offscreen scene contains premultiplied color and the coverage of
        // the final visible fragment. MSAA resolve has already combined both;
        // this pass only presents the resolved image without blending surfaces.
        guard let finalEncoder = commandBuffer.makeRenderCommandEncoder(descriptor: finalPass) else {
            return
        }
        finalEncoder.setRenderPipelineState(postPipelineState)
        finalEncoder.setFragmentTexture(sceneColor, index: 0)
        finalEncoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        finalEncoder.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
}
