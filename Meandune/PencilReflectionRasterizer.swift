import Foundation
import UIKit
import simd

/// RGBA copy of the supplied albedo image. Keeping a plain pixel array makes
/// texture sampling independent of UIImage's color-space and orientation
/// behavior during every hover frame.
final class PencilReflectionTexture {
    let width: Int
    let height: Int
    let pixels: [UInt8]

    init() {
        var loadedWidth = 0
        var loadedHeight = 0
        var loadedPixels: [UInt8] = []
        if let url = Bundle.main.url(
            forResource: "apple_pencil_pro_albedo",
            withExtension: "png"
        ), let image = UIImage(contentsOfFile: url.path)?.cgImage {
            let w = image.width
            let h = image.height
            let count = w * h * 4
            if w > 0, h > 0, count > 0 {
                let storage = UnsafeMutablePointer<UInt8>.allocate(capacity: count)
                storage.initialize(repeating: 0, count: count)
                let colorSpace = CGColorSpaceCreateDeviceRGB()
                if let context = CGContext(
                    data: storage,
                    width: w,
                    height: h,
                    bitsPerComponent: 8,
                    bytesPerRow: w * 4,
                    space: colorSpace,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                ) {
                    context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
                    loadedWidth = w
                    loadedHeight = h
                    loadedPixels = Array(UnsafeBufferPointer(start: storage, count: count))
                }
                storage.deallocate()
            }
        }
        width = loadedWidth
        height = loadedHeight
        pixels = loadedPixels
    }

    func sample(_ uv: SIMD2<Float>) -> SIMD3<Float> {
        guard width > 0, height > 0, pixels.count == width * height * 4 else {
            return SIMD3<Float>(repeating: 1)
        }
        let u = min(max(uv.x, 0), 1)
        let v = min(max(uv.y, 0), 1)
        let x = Int((u * Float(width - 1)).rounded())
        let y = Int((v * Float(height - 1)).rounded())
        let index = (y * width + x) * 4
        return SIMD3<Float>(
            x: Float(pixels[index]) / 255,
            y: Float(pixels[index + 1]) / 255,
            z: Float(pixels[index + 2]) / 255
        )
    }
}

/// A small z-buffered software rasterizer for the single Pencil Pro model.
/// It intentionally renders one opaque fragment per pixel. Fog is resolved in
/// that final fragment, never accumulated once per overlapping triangle.
final class PencilReflectionRasterizer {
    private struct Vertex {
        let point: SIMD2<Float>
        let color: SIMD3<Float>
        let uv: SIMD2<Float>
        let depth: Float
        let fog: Float
    }

    private struct Triangle {
        let a: Vertex
        let b: Vertex
        let c: Vertex
        let depth: Float
    }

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
        colorStorage = .allocate(capacity: count * 4)
        depthStorage = .allocate(capacity: count)
    }

    func render(
        meshes: [PencilReflectionMesh],
        worldFromModel: simd_float4x4,
        projection: simd_float4x4,
        sample: PencilReflectionSample,
        viewSize: CGSize,
        pixelScale: CGFloat,
        texture: PencilReflectionTexture
    ) -> CGImage? {
        let width = Int((viewSize.width * pixelScale).rounded())
        let height = Int((viewSize.height * pixelScale).rounded())
        guard width > 0, height > 0,
              width < 4096, height < 4096,
              let colors = ensureStorageAndReturnColors(width: width, height: height),
              let depths = ensureStorageAndReturnDepths() else { return nil }
        let count = width * height
        memset(colors, 0, count * 4)
        // 0x7f7f7f7f is a large finite Float, safer than infinity for SIMD and
        // for devices with fast-math compilation settings.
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
                guard clip.w > 0.000001 else {
                    vertices.append(nil)
                    continue
                }
                let point = PencilReflectionTransform.screenPoint(
                    for: clip,
                    viewSize: viewSize
                )
                vertices.append(Vertex(
                    point: SIMD2<Float>(
                        x: Float(point.x * pixelScale),
                        y: Float(point.y * pixelScale)
                    ),
                    color: PencilReflectionTransform.lightColor(
                        normal: vertex.normal,
                        modelPosition: vertex.position,
                        worldPosition: world,
                        worldFromModel: worldFromModel,
                        sample: sample,
                        isTip: mesh.isTip
                    ),
                    uv: vertex.textureCoordinate,
                    depth: world.z,
                    fog: PencilReflectionTransform.hidden(for: world.z)
                ))
            }
            for start in stride(from: 0, to: mesh.indices.count, by: 3) {
                guard let a = vertices[Int(mesh.indices[start])],
                      let b = vertices[Int(mesh.indices[start + 1])],
                      let c = vertices[Int(mesh.indices[start + 2])] else { continue }
                triangles.append(Triangle(
                    a: a,
                    b: b,
                    c: c,
                    depth: (a.depth + b.depth + c.depth) / 3
                ))
            }
        }
        // Far to near is a useful deterministic order even though the z-buffer
        // is the authoritative visibility test.
        triangles.sort { $0.depth > $1.depth }
        for triangle in triangles {
            rasterize(
                triangle,
                width: width,
                height: height,
                colors: colors,
                depths: depths,
                texture: texture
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

    // Separate helpers keep the optional storage unwrapping out of the hot
    // rasterization loop while preserving a single allocation per size change.
    private func ensureStorageAndReturnColors(width: Int, height: Int) -> UnsafeMutablePointer<UInt8>? {
        ensureStorage(width: width, height: height)
        return colorStorage
    }

    private func ensureStorageAndReturnDepths() -> UnsafeMutablePointer<Float>? {
        depthStorage
    }

    private func edge(_ a: SIMD2<Float>, _ b: SIMD2<Float>, _ p: SIMD2<Float>) -> Float {
        (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
    }

    private func rasterize(
        _ triangle: Triangle,
        width: Int,
        height: Int,
        colors: UnsafeMutablePointer<UInt8>,
        depths: UnsafeMutablePointer<Float>,
        texture: PencilReflectionTexture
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
                let depth = wa * a.depth + wb * b.depth + wc * c.depth
                let pixel = y * width + x
                guard depth < depths[pixel] else { continue }
                depths[pixel] = depth

                let fog = min(max(wa * a.fog + wb * b.fog + wc * c.fog, 0), 1)
                let alpha = 1 - fog
                let uv = wa * a.uv + wb * b.uv + wc * c.uv
                let texel = texture.sample(uv)
                let linear = (wa * a.color + wb * b.color + wc * c.color) * texel
                // Premultiplied RGBA. There is only one fragment per pixel, so
                // translucent fog cannot accumulate between mesh triangles.
                colors[pixel * 4] = Self.byte(sqrt(Self.clamp(linear.x)) * alpha)
                colors[pixel * 4 + 1] = Self.byte(sqrt(Self.clamp(linear.y)) * alpha)
                colors[pixel * 4 + 2] = Self.byte(sqrt(Self.clamp(linear.z)) * alpha)
                colors[pixel * 4 + 3] = Self.byte(alpha)
            }
        }
    }

    private static func clamp(_ value: Float) -> Float {
        min(max(value, 0), 1)
    }

    private static func byte(_ value: Float) -> UInt8 {
        UInt8(Self.clamp(value) * 255 + 0.5)
    }
}
