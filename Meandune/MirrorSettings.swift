// Aus dem Paket PencilSpiegel22 (MeanduneAssets/PencilShadowModul) übernommen (0.0.0.43).
import Foundation

/// Alles, was sich in den Einstellungen ändern lässt. Längen in Millimetern, Anteile von 0 bis 1.
struct MirrorSettings: Codable, Equatable {
    /// Hintergrundfoto statt des dunklen Glases.
    var showsPhoto = false
    /// Weißer Hintergrund statt des dunklen Glases oder eines Fotos.
    var showsWhite = false

    /// 0 = zeigt jeden Messwert, wie er kommt, 1 = gleitet sehr ruhig.
    var smoothing = 0.0

    /// Durchsichtigkeit des fertigen Spiegelbilds.
    var transparency = 0.0
    /// Anteil der einfarbigen Überblendung am Modell.
    var tint = 0.0
    /// Farbe der Überblendung: Weiß statt Schwarz. Das Modell selbst hat seine eigene Farbe, siehe `modelIsWhite`.
    var tintIsWhite = false

    /// Das Modell in Weiß wie das Original, oder in Schwarz: dann sind alle Texturen umgekehrt.
    var modelIsWhite = true
    /// Mit der flachen Seite oder ganz rund.
    var showsFlatSide = true
    /// Ob die Drehung des Stifts zählt. Aus: die flache Seite bleibt immer oben.
    var countsRotation = true
    /// Ob der Schatten ausgeblendet wird, wenn der Stift gerade gehalten wird.
    var hidesStraightShadow = false

    /// Nebel, wenn der Stift aus maximaler Höhe zu schweben beginnt: Tiefe, in der er beginnt, und Tiefe, ab der er alles
    /// verdeckt.
    var fogStart = 20.0 {
        didSet { if fogEnd < fogStart + Self.fogMinimum { fogEnd = fogStart + Self.fogMinimum } }
    }
    var fogEnd = 160.0 {
        didSet { if fogStart > fogEnd - Self.fogMinimum { fogStart = fogEnd - Self.fogMinimum } }
    }
    /// Nebel beim Berühren des Bildschirms oder bei der letzten Hoverhöhe: dieselben beiden Werte.
    var fogTouchStart = 20.0 {
        didSet { if fogTouchEnd < fogTouchStart + Self.fogMinimum { fogTouchEnd = fogTouchStart + Self.fogMinimum } }
    }
    var fogTouchEnd = 160.0 {
        didSet { if fogTouchStart > fogTouchEnd - Self.fogMinimum { fogTouchStart = fogTouchEnd - Self.fogMinimum } }
    }
    private static let fogMinimum = 5.0

    private static let key = "settings8"

    private enum CodingKeys: String, CodingKey {
        case showsPhoto, showsWhite, smoothing, transparency, tint, tintIsWhite, modelIsWhite, showsFlatSide, countsRotation, hidesStraightShadow
        case fogStart, fogEnd, fogTouchStart, fogTouchEnd
    }

    /// Fehlende Werte bekommen ihren Standard, damit ältere Einstellungen weiter lesbar bleiben.
    init() {}

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        showsPhoto = try values.decodeIfPresent(Bool.self, forKey: .showsPhoto) ?? showsPhoto
        showsWhite = try values.decodeIfPresent(Bool.self, forKey: .showsWhite) ?? showsWhite
        smoothing = try values.decodeIfPresent(Double.self, forKey: .smoothing) ?? smoothing
        transparency = try values.decodeIfPresent(Double.self, forKey: .transparency) ?? transparency
        tint = try values.decodeIfPresent(Double.self, forKey: .tint) ?? tint
        tintIsWhite = try values.decodeIfPresent(Bool.self, forKey: .tintIsWhite) ?? tintIsWhite
        modelIsWhite = try values.decodeIfPresent(Bool.self, forKey: .modelIsWhite) ?? modelIsWhite
        showsFlatSide = try values.decodeIfPresent(Bool.self, forKey: .showsFlatSide) ?? showsFlatSide
        hidesStraightShadow = try values.decodeIfPresent(Bool.self, forKey: .hidesStraightShadow) ?? hidesStraightShadow
        countsRotation = try values.decodeIfPresent(Bool.self, forKey: .countsRotation) ?? countsRotation
        fogStart = try values.decodeIfPresent(Double.self, forKey: .fogStart) ?? fogStart
        fogEnd = try values.decodeIfPresent(Double.self, forKey: .fogEnd) ?? fogEnd
        fogTouchStart = try values.decodeIfPresent(Double.self, forKey: .fogTouchStart) ?? fogTouchStart
        fogTouchEnd = try values.decodeIfPresent(Double.self, forKey: .fogTouchEnd) ?? fogTouchEnd
    }

    static func load() -> MirrorSettings {
        if let data = UserDefaults.standard.object(forKey: key) as? Data,
           let settings = try? JSONDecoder().decode(MirrorSettings.self, from: data) { return settings }
        return MirrorSettings()
    }

    func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }
}
