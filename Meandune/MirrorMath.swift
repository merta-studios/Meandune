// Aus dem Paket PencilSpiegel22 (MeanduneAssets/PencilShadowModul) übernommen (0.0.0.43).
import Foundation
import simd

// Koordinaten: Ursprung in der Mitte der Ansicht, x nach rechts, y nach oben,
// z senkrecht aus dem Display heraus zum Betrachter. Alle Längen in Millimetern.
// Das Glas ist die Ebene z = 0 und zugleich die Spiegelebene.

extension PencilPose {
    /// So groß wie der echte Stift; am Gerät bestimmt.
    private static let scale: Float = 1.045
    /// Radius der Kugelspitze und Lage ihres Mittelpunkts auf der Stiftachse, beides aus dem 3D-Modell.
    private static let tipRadius: Float = 0.68
    private static let tipCenter: Float = -82.32

    /// Modell (Stiftachse = z, flache Seite = −x) → Lage des echten Stifts.
    /// Vergrößert wird um die Spitze herum, damit sie an ihrem Platz bleibt.
    var worldFromModel: simd_float4x4 {
        let slope = simd_length(lean)
        let flat: SIMD2<Float> = slope > 0.999 ? lean * (0.999 / slope) : lean
        let axis = SIMD3<Float>(flat, sqrt(1 - simd_length_squared(flat)))
        // Der senkrechte Stift, um seine Achse gedreht und dann auf dem kürzesten Weg in die Neigung gekippt.
        let heading = SIMD3<Float>(cos(twist), -sin(twist), 0)
        let fold: Float = simd_dot(heading, axis) / (1 + axis.z)
        let x: SIMD3<Float> = heading - fold * (axis + SIMD3<Float>(0, 0, 1))
        let y = simd_cross(axis, x)
        let center: SIMD3<Float> = tip + SIMD3<Float>(0, 0, Self.scale * Self.tipRadius)
        let origin: SIMD3<Float> = center - (Self.scale * Self.tipCenter) * axis
        return simd_float4x4(columns: (
            SIMD4<Float>(Self.scale * x, 0),
            SIMD4<Float>(Self.scale * y, 0),
            SIMD4<Float>(Self.scale * axis, 0),
            SIMD4<Float>(origin, 1)
        ))
    }
}

/// Bildet den echten Stift so ab, wie er sich im Glas spiegelt.
///
/// Ein Punkt in der Höhe z über dem Glas hat sein Spiegelbild in der Tiefe z dahinter. Das Display ist das Fenster,
/// durch das das Auge dieses Spiegelbild sieht: Gezeichnet wird dort, wo der Sehstrahl zum Spiegelbild das Glas
/// durchstößt. Bei z = 0 fallen Gegenstand und Spiegelbild deshalb immer exakt zusammen.
///
/// - Parameters:
///   - eye: Auge des Betrachters (z = Abstand zum Glas).
///   - size: Größe der Ansicht.
func mirrorProjection(eye: SIMD3<Float>, size: SIMD2<Float>) -> simd_float4x4 {
    let nearest: Float = -20
    let farthest: Float = 300
    let depth: Float = (1 + farthest / eye.z) / (farthest - nearest)
    let shift: SIMD2<Float> = 2 / eye.z * SIMD2<Float>(eye.x, eye.y) / size
    return simd_float4x4(columns: (
        SIMD4<Float>(2 / size.x, 0, 0, 0),
        SIMD4<Float>(0, 2 / size.y, 0, 0),
        SIMD4<Float>(shift.x, shift.y, depth, 1 / eye.z),
        SIMD4<Float>(0, 0, -nearest * depth, 1)
    ))
}
