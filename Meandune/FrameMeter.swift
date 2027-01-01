// Aus dem Paket PencilSpiegel22 (MeanduneAssets/PencilShadowModul) übernommen (0.0.0.43).
import Combine

/// Zählt, wie viele Bilder pro Sekunde wirklich gezeichnet werden. In den Einstellungen sieht man daran, ob die App ruckelt.
@MainActor
final class FrameMeter: ObservableObject {
    /// `nil`, solange noch keine ganze Sekunde lang gezeichnet wurde.
    @Published private(set) var rate: Int?
    /// Einzige Instanz für Oberfläche und Einstellungsfenster.
    static let shared = FrameMeter()

    private var start = 0.0
    private var last = 0.0
    private var count = 0

    /// - Parameter time: Zeitpunkt des Bildes in Sekunden.
    func count(at time: Double) {
        if time - last > 0.5 {
            // Nach einer Pause zählt die Sekunde von vorn.
            start = time
            count = 0
        } else if time - start >= 1 {
            let new = Int((Double(count) / (time - start)).rounded())
            if rate != new { rate = new }
            start = time
            count = 0
        }
        last = time
        count += 1
    }
}
