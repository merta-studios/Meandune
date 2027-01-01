// Aus dem Paket PencilSpiegel22 (MeanduneAssets/PencilShadowModul) übernommen (0.0.0.43).
import Foundation

/// Lage des Stifts über dem Glas. Längen in Millimetern, Ursprung in der Mitte der Ansicht, y nach oben.
struct PencilPose: Equatable {
    /// Unterster Punkt der Spitze; z = Abstand zum Glas.
    var tip: SIMD3<Float>
    /// Waagerechter Anteil der Stiftachse. Sie zeigt zum Stiftende und hat die Länge 1, bei null steht der Stift senkrecht.
    var lean: SIMD2<Float>
    /// Drehung um die eigene Achse, so wie man sie am senkrecht aufgerichteten Stift sieht.
    var twist: Float
}

/// Führt das Gezeigte ruhig hinter einer Messgröße her: Zittern und Messrauschen bleiben draußen, gewollte Bewegungen
/// kommen durch.
///
/// Das Gezeigte hängt wie an einem weichen Band am Stift. Zittern geht hin und her und spannt das Band kaum. Hält eine
/// Abweichung dagegen an, strafft es sich, und je straffer es ist, desto schneller kommt das Gezeigte nach. Es läuft immer
/// auf Gemessenes zu und rechnet nie voraus, darum kann es nicht über den Stift hinausschießen.
struct CalmFollower {
    /// So viele Sekunden braucht das schlaffe Band, um eine Abweichung zum größten Teil auszugleichen.
    private let calm: Double
    /// Bei dieser Abweichung folgt das Gezeigte doppelt so schnell, bei der dreifachen zehnmal so schnell.
    private let slack: Double
    /// Über so viele Sekunden wird die Abweichung gemittelt. Was sich in dieser Zeit aufhebt, war Zittern.
    private let patience: Double
    /// So viele Sekunden bleibt das Band nach einer Bewegung straff. Sonst bliebe das Gezeigte immer dort kurz hängen, wo
    /// die Hand umkehrt.
    private static let hold = 0.3
    /// Über so viele Sekunden wird das Ziel gemittelt. Kommen Messwerte seltener oder unregelmäßiger als die Bilder, liefe
    /// das Gezeigte sonst in abwechselnd großen und kleinen Schritten.
    private static let window = 1 / 30.0

    /// Was gerade zu sehen ist.
    private(set) var shown = SIMD2<Double>.zero
    /// Die letzten Ziele und wie viele Sekunden jedes galt, das neueste am Ende.
    private var recent: [(target: SIMD2<Double>, duration: Double)] = []
    private var pull = SIMD2<Double>.zero
    /// Quadrat der Spannung.
    private var tension = 0.0

    init(calm: Double, slack: Double, patience: Double) {
        self.calm = calm
        self.slack = slack
        self.patience = patience
    }

    mutating func start(at value: SIMD2<Double>) {
        shown = value
        recent = []
        pull = .zero
        tension = 0
    }

    /// Einmal je Bild aufrufen.
    /// - Parameters:
    ///   - dt: Sekunden seit dem letzten Bild.
    ///   - softness: Wie weich das Band ist. 1 = wie abgestimmt, fast 0 = starr.
    mutating func follow(_ target: SIMD2<Double>, dt: Double, softness: Double) {
        // Erst ein fast starres Band verzichtet auf das Mittel, damit weniger Glättung nicht gleich ruckelt.
        let gap = average(with: target, dt: dt, over: min(2 * softness, 1) * Self.window) - shown
        pull += (1 - exp(-dt / patience)) * (gap - pull)
        tension = max((pull * pull).sum(), tension * exp(-2 * dt / Self.hold))
        let limit = softness * slack
        let haste = 1 + tension / (limit * limit)
        shown += (1 - exp(-dt * haste / (softness * calm))) * gap
    }

    /// Mittel der Ziele aus den letzten `time` Sekunden, mindestens das neueste.
    private mutating func average(with target: SIMD2<Double>, dt: Double, over time: Double) -> SIMD2<Double> {
        recent.append((target, dt))
        var sum = SIMD2<Double>.zero
        var covered = 0.0
        var count = 0
        for entry in recent.reversed() where covered < time {
            let share = min(entry.duration, time - covered)
            sum += share * entry.target
            covered += share
            count += 1
        }
        recent.removeFirst(recent.count - count)
        return covered > 0 ? sum / covered : target
    }
}
