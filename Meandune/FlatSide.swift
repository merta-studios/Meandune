// Aus dem Paket PencilSpiegel22 (MeanduneAssets/PencilShadowModul) übernommen (0.0.0.43).
import Foundation

/// Rechnet aus, wohin die flache Seite des Stifts zeigt.
///
/// `rollAngle` sagt, wie weit der Stift gerollt ist, aber nicht, wovon es zählt. Zählt es ab der Seite, die oben liegt, dann
/// springt es, sobald der Stift fast senkrecht steht: Beim kleinsten Zittern liegt dort eine andere Seite oben. Heraus kürzt
/// sich das nur, wenn man weiß, wo für den Sensor im Stift oben ist und um wie viel er sich verspätet. Beides verrät iPadOS
/// nicht. Deshalb laufen hier viele Annahmen nebeneinander. Schwenkt die Richtung, in die sich der Stift neigt, in einer
/// Viertelsekunde weit herum, dann hat ihn dabei niemand mitgerollt. Es gilt die Annahme, nach der sich die flache Seite in
/// solchen Augenblicken am wenigsten dreht.
struct FlatSide: Codable {
    /// Wovon `rollAngle` zählt.
    private enum Origin {
        /// Von der Seite, die oben liegt. `up` ist die Richtung, die der Sensor für oben hält, angegeben wie
        /// `PencilPose.lean`: null = senkrecht aus dem Display heraus.
        case topSide(up: SIMD2<Double>)
        /// Von einer festen Richtung des Displays.
        case display
        /// Um die eigene Achse, wie bei einem Kreisel: Kippt der Stift nur, ändert sich nichts.
        case ownAxis
    }

    private struct Guess {
        let origin: Origin
        /// So viele Sekunden nach der Neigung meldet sich der Rollwinkel, unter null: davor.
        let delay: Double
        /// Was von vornherein dagegen spricht.
        let doubt: Double
    }

    /// Alles, was infrage kommt. An erster Stelle steht, was ohne Vorwissen am wahrscheinlichsten ist.
    private static let guesses: [Guess] = {
        let degree = Double.pi / 180
        var tops = [(up: SIMD2<Double>.zero, doubt: 0.0)]
        // Der Sensor sitzt ein wenig schief.
        for tilt in [1.0, 2, 3, 4] {
            for eighth in 0..<8 {
                let direction = Double(eighth) * .pi / 4
                tops.append((sin(tilt * degree) * SIMD2(cos(direction), sin(direction)), tilt / 2))
            }
        }
        // Das iPad liegt schräg, hinten höher als vorn.
        for tilt in [8.0, 12, 18, 25] {
            tops.append((SIMD2(0, sin(tilt * degree)), 2))
        }
        var guesses: [Guess] = []
        for delay in [0, -0.03, 0.03, 0.06, 0.1] {
            for top in tops {
                guesses.append(Guess(origin: .topSide(up: top.up), delay: delay, doubt: top.doubt + (delay == 0 ? 0 : 0.2)))
            }
        }
        // Bei den anderen fällt eine Verspätung nicht ins Gewicht.
        guesses.append(Guess(origin: .display, delay: 0, doubt: 1))
        guesses.append(Guess(origin: .ownAxis, delay: 0, doubt: 1.2))
        return guesses
    }()

    /// Ein Messwert, oder was zwischen zweien lag.
    private struct Sample {
        let time: Double
        let lean: SIMD2<Double>
        /// Ohne Sprünge bei einer vollen Umdrehung.
        let roll: Double
        /// So weit hat das Kippen die flache Seite seit `home` mitgenommen, wenn niemand rollt.
        let carried: Double
    }

    /// Was inzwischen gegen jede der `guesses` spricht.
    private var doubts = FlatSide.guesses.map(\.doubt)
    private var best = 0
    /// So ungenau zeigt der Sensor, wo oben ist; Anteil der Stiftachse wie in `PencilPose.lean`.
    private var blur = 0.009
    /// Bei dieser Neigung und `rollAngle` 0 ist der Stift um `zero` gedreht, gleich nach welcher Annahme. Am Anfang ist es
    /// die Neigung, in der man ihn meistens hält.
    private var home = SIMD2(0.45, -0.45)
    private var zero = -15 * Double.pi / 180

    /// Messwerte der letzten Zeit, der neueste am Ende.
    private var samples: [Sample] = []
    /// Richtung der Neigung beim letzten Messwert, ohne Sprung bei ±180° fortgeschrieben (siehe `turn`).
    private var lastDirection: Double? = nil
    /// Die Drehung, die zuletzt gezeigt wurde. Wechselt die Annahme, bleibt sie gleich, sonst würde das Spiegelbild springen.
    private var shownAngle: Double? = nil
    private var nextLesson = -Double.infinity

    private enum CodingKeys: CodingKey { case doubts, best, blur, home, zero }

    /// Für jeden Messwert einmal aufrufen.
    /// - Returns: Drehung wie in `PencilPose`, dazu, wie weit sie ungefähr danebenliegt. Beides im Bogenmaß.
    mutating func twist(for reading: PencilReading, at time: Double) -> (angle: Double, error: Double) {
        add(reading, at: time)
        let previousBest = best
        learn()
        let now = turnFromHome(at: samples.last?.time ?? time, reference: lastDirection)
        lastDirection = now.direction
        var angle = zero + now.angle
        // Wechselt die beste Annahme, wird der feste Winkel so verschoben, dass die gezeigte Drehung gleich bleibt.
        if best != previousBest, let shown = shownAngle {
            zero += (shown - angle).remainder(dividingBy: 2 * .pi)
            angle = shown
        }
        shownAngle = angle
        return (angle, min(blur / now.clarity, .pi))
    }

    /// Ein neuer Auftritt des Stifts, beim Schweben oder Berühren: Die flache Seite steht bei `angle` und von dort zählt die
    /// Drehung. Was vorher war, gilt nicht mehr, denn iPadOS zählt `rollAngle` von einem Zeitpunkt aus, nicht von der Seite.
    mutating func restart(at angle: Double, reading: PencilReading) {
        home = reading.lean
        zero = angle + reading.roll
        samples = []
        shownAngle = nil
        lastDirection = nil
    }

    /// Wohin die flache Seite bei dieser Neigung zur Kamera zeigt, als Drehung wie in `PencilPose`.
    ///
    /// Die flache Seite ist −x des Modells; ihre Richtung im Raum ist n = −x, und n·z = heading · axis. Das Spiegelbild
    /// kehrt z um: Was dem Betrachter im Spiegel zugewandt erscheint, zeigt im echten Raum zum Glas, also n·z < 0. Das
    /// Maß dafür ist −heading · axis, am größten ist es bei der Neigung selbst. Ist der Stift senkrecht, zeigt keine
    /// Drehung dorthin; dann steht die flache Seite oben.
    static func top(for lean: SIMD2<Double>) -> Double {
        let slope = (lean * lean).sum().squareRoot()
        let flat = slope > 0.999 ? lean * (0.999 / slope) : lean
        let axis = SIMD3(flat.x, flat.y, max(1 - (flat * flat).sum(), 0).squareRoot())
        var best = (angle: 0.0, score: -Double.infinity)
        for step in 0..<360 {
            // Wie `PencilPose.worldFromModel`, nur für die flache Seite (−x des Modells).
            let angle = Double(step) * .pi / 180
            let heading = SIMD3(cos(angle), -sin(angle), 0.0)
            let fold = (heading * axis).sum() / (1 + axis.z)
            let x = heading - fold * (axis + SIMD3(0, 0, 1))
            // Im Spiegel zum Betrachter zuerst; bei gleichem Wert oben.
            let score = -(heading * axis).sum() + 1e-4 * (-x.y)
            if score > best.score { best = (angle, score) }
        }
        return best.angle
    }

    // MARK: Messwerte

    private mutating func add(_ reading: PencilReading, at time: Double) {
        guard let last = samples.last else {
            samples = [Sample(time: time, lean: reading.lean, roll: reading.roll, carried: carried(from: home, to: reading.lean))]
            return
        }
        // Was der Stift tat, während er fort war, weiß niemand.
        samples.removeAll { $0.time < time - 0.4 }
        samples.append(Sample(time: max(time, last.time), lean: reading.lean,
                              roll: reading.roll,
                              carried: last.carried + carried(from: last.lean, to: reading.lean)))
    }

    /// Neigung und Rollwinkel, die zusammengehören, wenn sich der Rollwinkel so weit verspätet.
    private func seen(at time: Double, delay: Double) -> Sample {
        let tilted = sample(at: time - max(delay, 0))
        return Sample(time: time, lean: tilted.lean, roll: sample(at: time + min(delay, 0)).roll, carried: tilted.carried)
    }

    private func sample(at time: Double) -> Sample {
        let index = samples.lastIndex { $0.time <= time } ?? 0
        let (a, b) = (samples[index], samples[min(index + 1, samples.count - 1)])
        let share = b.time > a.time ? min(max((time - a.time) / (b.time - a.time), 0), 1) : 0
        return Sample(time: time, lean: a.lean + share * (b.lean - a.lean), roll: a.roll + share * (b.roll - a.roll).remainder(dividingBy: 2 * .pi),
                      carried: a.carried + share * (b.carried - a.carried))
    }

    // MARK: Annahmen

    /// Nach der besten Annahme: So weit ist der Stift weitergedreht als in der Ausgangslage, und wie deutlich das ist.
    private func turnFromHome(at time: Double, reference: Double?) -> (angle: Double, clarity: Double, direction: Double) {
        let guess = Self.guesses[best]
        let now = turn(guess.origin, seen(at: time, delay: guess.delay), reference: reference)
        let start = turn(guess.origin, Sample(time: 0, lean: home, roll: 0, carried: 0), reference: nil)
        return (now.angle - start.angle, now.clarity, now.direction)
    }

    /// So weit ist der Stift nach dieser Annahme gedreht, bis auf einen festen Winkel. Je deutlicher eine Seite oben liegt,
    /// desto weniger schwankt das: von 1 bis 0, wenn der Stift genau senkrecht steht.
    private func turn(_ origin: Origin, _ sample: Sample, reference: Double? = nil) -> (angle: Double, clarity: Double, direction: Double) {
        switch origin {
        case .topSide(let up):
            let seen = lean(sample.lean, from: up)
            // Wohin sich der Stift neigt, sagt nur bei deutlicher Neigung etwas. Bei fast senkrechtem Stift schwankt die
            // Richtung mit jedem Rauschen und mit dem Versatz des Sensors; das durfte nicht als Drehung zählen. Dann zählt
            // allein die Rolle, und die ist dann zuverlässig.
            let tilt = length(sample.lean)
            let weight = min(max((tilt - 0.04) / 0.12, 0), 1)
            let rest = atan2(up.y, -up.x)
            // Die Richtung wird nahe der letzten gemessenen Richtung gehalten. Sonst springt sie bei ±180°, und das
            // Spiegelbild dreht sich um einen festen Betrag weg.
            let raw = atan2(-seen.y, seen.x) - rest
            let direction = reference.map { $0 + (raw - $0).remainder(dividingBy: 2 * .pi) } ?? raw.remainder(dividingBy: 2 * .pi)
            let clarity = weight * length(seen) + (1 - weight)
            return (weight * direction - sample.roll, clarity, direction)
        case .display:
            return (-sample.roll, 1, 0)
        case .ownAxis:
            return (sample.carried - sample.roll, 1, 0)
        }
    }

    /// Prüft höchstens zwanzigmal in der Sekunde, welche Annahme am besten passt.
    private mutating func learn() {
        guard let now = samples.last, now.time >= nextLesson, samples[0].time <= now.time - 0.25 else { return }
        nextLesson = now.time + 0.05
        let before = sample(at: now.time - 0.25)
        let (a, b) = (now.lean, before.lean)
        let swung = abs(atan2(a.x * b.y - a.y * b.x, (a * b).sum()))
        guard length(a - b) > 0.03, swung > 40 * .pi / 180 else { return }

        // Wie weit sich die flache Seite nach jeder Annahme gedreht hätte. Annahmen mit gleicher Verspätung stehen beisammen,
        // deshalb genügt es, einmal für alle nachzusehen, was der Sensor da gemessen hat.
        var delay = 0.0
        var (end, start) = (now, before)
        let lessons = Self.guesses.map { guess in
            if guess.delay != delay {
                delay = guess.delay
                end = seen(at: now.time, delay: delay)
                start = seen(at: before.time, delay: delay)
            }
            let (a, b) = (turn(guess.origin, end), turn(guess.origin, start))
            return (turned: abs((a.angle - b.angle).remainder(dividingBy: 2 * .pi)), clarity: min(a.clarity, b.clarity))
        }
        // Einzelne Ausreißer zählen nicht viel, und was lange zurückliegt, auch nicht.
        let tolerance = cosh(0.35)
        for (index, lesson) in lessons.enumerated() {
            doubts[index] = doubts[index] * (1 - 1 / 300) + log((tolerance - cos(lesson.turned)) / (tolerance - 1))
        }
        // Mehr als 15 spricht gegen keine: Stellt jemand das iPad schräg, soll sie sich schnell wieder erholen.
        let least = doubts.min() ?? 0
        doubts = doubts.map { min($0 - least, 15) }
        if doubts[best] > 1.5 { best = doubts.firstIndex(of: 0) ?? best }

        // Was selbst nach der besten Annahme noch falsch ist, liegt an der Ungenauigkeit.
        let lesson = lessons[best]
        if lesson.clarity < 0.15 {
            blur += (min(lesson.turned * lesson.clarity, 3 * blur) - blur) / 20
            blur = min(max(blur, 0.006), 0.07)
        }
    }

    // MARK: Geometrie

    /// Dieselbe Neigung, gesehen von einem Sensor, für den `up` oben ist.
    private func lean(_ lean: SIMD2<Double>, from up: SIMD2<Double>) -> SIMD2<Double> {
        let (z, upZ) = (height(of: lean), height(of: up))
        let share = ((lean * up).sum() + z * upZ + upZ) / (1 + z)
        return share * lean - up
    }

    /// Um so viel dreht sich die flache Seite, wenn der Stift auf dem kürzesten Weg von einer Neigung in die andere kippt.
    private func carried(from a: SIMD2<Double>, to b: SIMD2<Double>) -> Double {
        let (zA, zB) = (height(of: a), height(of: b))
        let dot = (a * b).sum() + zA * zB
        return -2 * atan2(a.x * b.y - a.y * b.x, 1 + zA + zB + dot)
    }

    /// Senkrechter Anteil der Stiftachse.
    private func height(of lean: SIMD2<Double>) -> Double {
        max(1 - (lean * lean).sum(), 0).squareRoot()
    }

    private func length(_ vector: SIMD2<Double>) -> Double {
        (vector * vector).sum().squareRoot()
    }
}

extension FlatSide {
    private static let key = "flatSide7"

    /// Was beim letzten Mal herauskam. Beim ersten Start gilt, was ohne Vorwissen am wahrscheinlichsten ist.
    static func load() -> FlatSide {
        let new = FlatSide()
        guard let data = UserDefaults.standard.object(forKey: key) as? Data,
              let saved = try? JSONDecoder().decode(FlatSide.self, from: data),
              saved.doubts.count == new.doubts.count, saved.doubts.indices.contains(saved.best) else { return new }
        return saved
    }

    func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }
}
