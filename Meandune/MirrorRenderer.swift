import Foundation
import ImageIO
import MetalKit
import simd

// Aus dem Paket PencilSpiegel22 (MeanduneAssets/PencilShadowModul),
// für Meandune angepasst (0.0.0.43): Meshes und Schriftzug kommen aus
// PencilMirrorData (eingebettet) statt aus Bundle-Ressourcen, es gibt
// kein Hintergrund-Pass (transparentes Overlay), der Pencil-Pass
// blendet per Alpha, und eine geteilte Instanz kompiliert den Shader
// nur einmal pro App-Start statt pro Hover-Sitzung.

/// Entspricht `Uniforms` im Shader.
struct Uniforms {
    var clipFromModel = matrix_identity_float4x4
    var worldFromModel = matrix_identity_float4x4
    /// Am Glas gespiegeltes Auge; w = 0 zeichnet nichts.
    var eye = SIMD4<Float>.zero
    /// Farbe der Überlagerung und ihr Anteil.
    var tint = SIMD4<Float>.zero
    /// Beginn und Ende des Nebels.
    var fog = SIMD2<Float>.zero
    var opacity: Float = 0
    var viewport = SIMD2<Float>.zero
    /// Früher sichtbarer Anteil des Hintergrundfotos; im Overlay ungenutzt.
    var photo = SIMD2<Float>.zero
    /// x: 1 = Modell schwarz, y: 1 = rund, ohne flache Seite.
    var variant = SIMD2<Float>.zero
    /// Früher: Hintergrund weiß; im Overlay ungenutzt.
    var paper = SIMD2<Float>.zero
}

enum MirrorError: LocalizedError {
    case metalUnavailable
    case missingResource(String)
    case damagedModel

    var errorDescription: String? {
        switch self {
        case .metalUnavailable: "Metal steht auf diesem Gerät nicht zur Verfügung."
        case .missingResource(let name): "Die Datei „\(name)“ fehlt."
        case .damagedModel: "Das 3D-Modell ist beschädigt."
        }
    }
}

/// Zeichnet das 3D-Modell des Apple Pencil Pro (flach und rund).
///
/// Einen Tiefenpuffer braucht es nicht: Bis auf den Spalt hinter der Spitze ist das Modell nach außen gewölbt, und seine
/// Dreiecke liegen von hinten nach vorn. So verdeckt die Spitze, was vom Spalt hinter ihr liegt.
@MainActor
final class MirrorRenderer {
    private let queue: MTLCommandQueue
    private let pencilPipeline: MTLRenderPipelineState
    /// Depth test/write state for the depth pipeline (0.0.0.47);
    /// nil when the painter fallback pipeline is in use.
    private let depthStencilState: MTLDepthStencilState?
    /// Mit der flachen Seite und ganz rund; der Schriftzug sitzt nur auf der flachen.
    private let flatMesh: Mesh
    private let roundMesh: Mesh
    private let lettering: MTLTexture

    private struct Mesh {
        let vertices: MTLBuffer
        let indices: MTLBuffer
        let indexCount: Int
    }

    /// Ein Renderer für alle Oberflächen: Shader-Kompilierung und Meshes
    /// einmal pro App-Start, nicht pro Hover-Sitzung.
    private static var sharedRenderer: MirrorRenderer?

    static func shared() -> MirrorRenderer? {
        if let sharedRenderer { return sharedRenderer }
        guard let device = MTLCreateSystemDefaultDevice() else { return nil }
        sharedRenderer = try? MirrorRenderer(
            device: device,
            pixelFormat: .bgra8Unorm_srgb,
            sampleCount: 4
        )
        return sharedRenderer
    }

    init(device: MTLDevice, pixelFormat: MTLPixelFormat, sampleCount: Int) throws {
        guard let queue = device.makeCommandQueue() else { throw MirrorError.metalUnavailable }
        self.queue = queue

        guard let flatData = PencilMirrorData.flatMeshData,
              let roundData = PencilMirrorData.roundMeshData else {
            throw MirrorError.missingResource("PencilMirrorData")
        }
        flatMesh = try Self.mesh(device, flatData)
        roundMesh = try Self.mesh(device, roundData)

        guard let letteringData = PencilMirrorData.letteringData,
              let source = CGImageSourceCreateWithData(letteringData as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw MirrorError.missingResource("PencilProLettering")
        }
        lettering = try MTKTextureLoader(device: device).newTexture(
            cgImage: image,
            options: [.SRGB: true, .generateMipmaps: true]
        )

        let library = try device.makeLibrary(source: shaderSource, options: nil)
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "pencilVertex")
        descriptor.fragmentFunction = library.makeFunction(name: "pencilFragment")
        descriptor.colorAttachments[0].pixelFormat = pixelFormat
        descriptor.rasterSampleCount = sampleCount
        // Transparentes Overlay mit premultiplizierter Ausgabe des
        // Shaders (0.0.0.44): klassisches "over" mit Faktoren
        // one/oneMinusSourceAlpha für Farbe UND Alpha. Die früheren
        // sourceAlpha-Faktoren speicherten alpha² bei bereits
        // skalierter Farbe — jeder Teil-Alpha-Pixel (Nebel, Fade-in)
        // wirkte weiß statt durchsichtig.
        descriptor.colorAttachments[0].isBlendingEnabled = true
        descriptor.colorAttachments[0].rgbBlendOperation = .add
        descriptor.colorAttachments[0].alphaBlendOperation = .add
        descriptor.colorAttachments[0].sourceRGBBlendFactor = .one
        descriptor.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        descriptor.colorAttachments[0].sourceAlphaBlendFactor = .one
        descriptor.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha
        // Depth buffer (0.0.0.47): with depth test/write the NEAREST
        // fragment owns each pixel, so per-fragment fog alpha becomes
        // final-image transparency. Before, painter-order blending let
        // fogged far-side fragments tint over the front surface — the
        // model looked hollow instead of fading as one image (owner).
        // Falls back to the painter pipeline if depth creation fails.
        descriptor.depthAttachmentPixelFormat = .depth32Float
        // Compare/write live on the depth-stencil descriptor, not the
        // pipeline descriptor (0.0.0.47 compile fix).
        let depthDescriptor = MTLDepthStencilDescriptor()
        depthDescriptor.depthCompareFunction = .lessEqual
        depthDescriptor.isDepthWriteEnabled = true
        do {
            pencilPipeline = try device.makeRenderPipelineState(descriptor: descriptor)
            depthStencilState = device.makeDepthStencilState(descriptor: depthDescriptor)
        } catch {
            descriptor.depthAttachmentPixelFormat = .invalid
            pencilPipeline = try device.makeRenderPipelineState(descriptor: descriptor)
            depthStencilState = nil
        }
    }

    /// - Returns: `false`, wenn die Ansicht gerade keine Zeichenfläche hat.
    func draw(in view: MTKView, uniforms: Uniforms) -> Bool {
        guard uniforms.eye.w > 0,
              let pass = view.currentRenderPassDescriptor,
              let drawable = view.currentDrawable,
              let commands = queue.makeCommandBuffer(),
              let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else { return uniforms.eye.w <= 0 }
        var uniforms = uniforms
        uniforms.viewport = SIMD2(Float(view.drawableSize.width), Float(view.drawableSize.height))
        let length = MemoryLayout<Uniforms>.stride
        encoder.setFragmentBytes(&uniforms, length: length, index: 0)
        encoder.setFragmentTexture(lettering, index: 0)

        let mesh = uniforms.variant.y > 0.5 ? roundMesh : flatMesh
        encoder.setRenderPipelineState(pencilPipeline)
        if let depthStencilState {
            encoder.setDepthStencilState(depthStencilState)
        }
        encoder.setCullMode(.back)
        encoder.setVertexBuffer(mesh.vertices, offset: 0, index: 0)
        encoder.setVertexBytes(&uniforms, length: length, index: 1)
        encoder.drawIndexedPrimitives(type: .triangle, indexCount: mesh.indexCount, indexType: .uint16,
                                      indexBuffer: mesh.indices, indexBufferOffset: 0)
        encoder.endEncoding()
        commands.present(drawable)
        commands.commit()
        return true
    }

    /// Netz: Kopf "PNC2", Anzahl Ecken und Indizes; danach je Ecke Ort (mm) und Normale, dann die Indizes.
    private static func mesh(_ device: MTLDevice, _ data: Data) throws -> Mesh {
        guard data.count > 8, data.prefix(4) == Data("PNC2".utf8) else { throw MirrorError.damagedModel }
        let counts = data.withUnsafeBytes { bytes in
            [4, 6].map { Int(bytes.loadUnaligned(fromByteOffset: $0, as: UInt16.self)) }
        }
        let vertexBytes = counts[0] * 24
        let indexBytes = counts[1] * 2
        guard data.count == 8 + vertexBytes + indexBytes else { throw MirrorError.damagedModel }
        let buffers = data.withUnsafeBytes { bytes in
            (device.makeBuffer(bytes: bytes.baseAddress! + 8, length: vertexBytes),
             device.makeBuffer(bytes: bytes.baseAddress! + 8 + vertexBytes, length: indexBytes))
        }
        guard let vertices = buffers.0, let indices = buffers.1 else { throw MirrorError.metalUnavailable }
        return Mesh(vertices: vertices, indices: indices, indexCount: counts[1])
    }
}
