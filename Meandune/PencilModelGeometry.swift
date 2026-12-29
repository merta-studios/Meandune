import Foundation
import UIKit
import SceneKit

// The supplied Apple Pencil Pro FBX contains indexed positions, per-corner
// normals and UVs. The conversion bakes its root rotation and meter-to-mm
// scale into a compact asset, then splits vertices by (position, normal, UV)
// so SceneKit can use one index buffer for all three geometry sources.
struct PencilMeshMaterial {
    let diffuseColor: SCNVector3
    let specularColor: SCNVector3
    let specularIntensity: CGFloat
    let shininess: CGFloat
    let textureName: String?
}

struct PencilMesh {
    let vertices: [SCNVector3]
    let normals: [SCNVector3]
    let textureCoordinates: [CGPoint]
    let indices: [UInt32]
    let material: PencilMeshMaterial

    var texture: UIImage? {
        guard let name = material.textureName,
              let url = Bundle.main.url(forResource: name, withExtension: "png") else {
            return nil
        }
        return UIImage(contentsOfFile: url.path)
    }

    func makeGeometry() -> SCNGeometry {
        precondition(vertices.count == normals.count,
                     "Pencil normals must match its vertices")
        precondition(vertices.count == textureCoordinates.count,
                     "Pencil UVs must match its vertices")
        let sources = [
            SCNGeometrySource(vertices: vertices),
            SCNGeometrySource(normals: normals),
            SCNGeometrySource(textureCoordinates: textureCoordinates)
        ]
        return SCNGeometry(
            sources: sources,
            elements: [
                SCNGeometryElement(indices: indices, primitiveType: .triangles)
            ]
        )
    }
}

enum PencilModelGeometry {
    // Values are read from the two FBX material objects. The FBX connects the
    // albedo texture only to the body material; the tip keeps its own color.
    private static let bodyMaterial = PencilMeshMaterial(
        diffuseColor: SCNVector3(
            x: 0.9130986332893372,
            y: 0.9215818643569946,
            z: 0.9386857151985168
        ),
        specularColor: SCNVector3(
            x: 0.9130986332893372,
            y: 0.9215818643569946,
            z: 0.9386857151985168
        ),
        specularIntensity: 0.25,
        shininess: 44.889998242855086,
        textureName: "apple_pencil_pro_albedo"
    )

    private static let tipMaterial = PencilMeshMaterial(
        diffuseColor: SCNVector3(
            x: 0.8796223998069763,
            y: 0.8879231214523315,
            z: 0.9130986332893372
        ),
        specularColor: SCNVector3(
            x: 0.8796223998069763,
            y: 0.8879231214523315,
            z: 0.9130986332893372
        ),
        specularIntensity: 0.25,
        shininess: 50.41000118494034,
        textureName: nil
    )

    private struct LoadedMeshes {
        let tip: PencilMesh
        let body: PencilMesh
    }

    // Asset layout (little endian):
    //   8-byte "MDPGEOM1" magic
    //   for tip, then body:
    //     UInt32 vertexCount, UInt32 indexCount
    //     vertexCount * (3 position floats + 3 normal floats + 2 UV floats)
    //     indexCount * UInt32 triangle indices
    // Keeping the asset binary avoids a huge Swift literal and keeps the type
    // checker away from thousands of nested array expressions.
    private struct GeometryReader {
        let data: Data
        var offset = 0

        var isAtEnd: Bool {
            offset == data.count
        }

        mutating func readUInt32() -> UInt32 {
            precondition(offset + 4 <= data.count, "Truncated Pencil geometry asset")
            let value = UInt32(data[offset])
                | (UInt32(data[offset + 1]) << 8)
                | (UInt32(data[offset + 2]) << 16)
                | (UInt32(data[offset + 3]) << 24)
            offset += 4
            return value
        }

        mutating func readFloat() -> Float {
            Float(bitPattern: readUInt32())
        }

        mutating func readVector3() -> SCNVector3 {
            // Read in asset order explicitly. Swift does not guarantee the
            // evaluation order of function arguments, and these reads mutate
            // the reader offset.
            let x = readFloat()
            let y = readFloat()
            let z = readFloat()
            return SCNVector3(x: x, y: y, z: z)
        }

        mutating func readTextureCoordinate() -> CGPoint {
            let u = readFloat()
            let v = readFloat()
            return CGPoint(x: CGFloat(u), y: CGFloat(v))
        }

        mutating func readMagic() -> Bool {
            let magic = Array("MDPGEOM1".utf8)
            guard offset + magic.count <= data.count else { return false }
            for (index, byte) in magic.enumerated() where data[offset + index] != byte {
                return false
            }
            offset += magic.count
            return true
        }

        mutating func readMesh(material: PencilMeshMaterial) -> PencilMesh {
            let vertexCount = Int(readUInt32())
            let indexCount = Int(readUInt32())
            guard vertexCount > 0, indexCount > 0, indexCount % 3 == 0 else {
                fatalError("Invalid Pencil mesh counts")
            }
            // Each vertex occupies 32 bytes and each index four bytes. These
            // checks also prevent corrupt input from causing huge allocations.
            guard vertexCount <= data.count / 32,
                  indexCount <= data.count / 4 else {
                fatalError("Invalid Pencil mesh asset size")
            }

            var vertices: [SCNVector3] = []
            vertices.reserveCapacity(vertexCount)
            for _ in 0..<vertexCount {
                vertices.append(readVector3())
            }

            var normals: [SCNVector3] = []
            normals.reserveCapacity(vertexCount)
            for _ in 0..<vertexCount {
                normals.append(readVector3())
            }

            var textureCoordinates: [CGPoint] = []
            textureCoordinates.reserveCapacity(vertexCount)
            for _ in 0..<vertexCount {
                textureCoordinates.append(readTextureCoordinate())
            }

            var indices: [UInt32] = []
            indices.reserveCapacity(indexCount)
            for _ in 0..<indexCount {
                indices.append(readUInt32())
            }
            guard indices.allSatisfy({ $0 < UInt32(vertexCount) }) else {
                fatalError("Pencil geometry index is out of range")
            }
            return PencilMesh(
                vertices: vertices,
                normals: normals,
                textureCoordinates: textureCoordinates,
                indices: indices,
                material: material
            )
        }
    }

    private static func loadMeshes() -> LoadedMeshes {
        guard let url = Bundle.main.url(
            forResource: "PencilProGeometry",
            withExtension: "bin"
        ) else {
            fatalError("Missing bundled PencilProGeometry.bin resource")
        }
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            fatalError("Unable to read PencilProGeometry.bin: \(error)")
        }

        var reader = GeometryReader(data: data)
        guard reader.readMagic() else {
            fatalError("Invalid PencilProGeometry.bin header")
        }
        let tip = reader.readMesh(material: tipMaterial)
        let body = reader.readMesh(material: bodyMaterial)
        guard reader.isAtEnd else {
            fatalError("Unexpected trailing data in PencilProGeometry.bin")
        }
        return LoadedMeshes(tip: tip, body: body)
    }

    private static let loadedMeshes = loadMeshes()

    static func tip() -> PencilMesh {
        loadedMeshes.tip
    }

    // Keep the existing API name for the overlay and geometry tests. In the
    // supplied FBX this mesh is named Apple_Pencil_Pro_Body_Mesh.
    static func shaft() -> PencilMesh {
        loadedMeshes.body
    }

    private static let allVerticesCache = loadedMeshes.tip.vertices + loadedMeshes.body.vertices

    static var allVertices: [SCNVector3] {
        allVerticesCache
    }
}
