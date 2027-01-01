import Foundation
import SwiftUI

// Aus dem Paket PencilSpiegel22 (MeanduneAssets/PencilShadowModul), für
// Meandune angepasst (0.0.0.43): Die Foto-Verwaltung (BackgroundPhoto)
// entfällt, weil das Spiegelbild hier transparent über der App liegt.
// Die Einstellungen selbst (MirrorSettings) bleiben unverändert und
// werden wie im Paket per UserDefaults gespeichert.

/// Was in den Einstellungen gewählt ist — als einzige Instanz geteilt
/// zwischen Schatten-Oberfläche und Einstellungsfenster.
@MainActor
final class MirrorOptions: ObservableObject {
    static let shared = MirrorOptions()

    @Published var settings = MirrorSettings.load() {
        didSet { if settings != oldValue { saveSoon() } }
    }
    private var saving: Task<Void, Never>?

    private init() {}

    /// Erst speichern, wenn der Regler zur Ruhe kommt.
    private func saveSoon() {
        saving?.cancel()
        saving = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard let self, !Task.isCancelled else { return }
            self.settings.save()
        }
    }
}
