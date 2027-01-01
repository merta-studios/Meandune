// Aus dem Paket PencilSpiegel22 (MeanduneAssets/PencilShadowModul) übernommen (0.0.0.43).
import Foundation

/// Ein Messwert des Apple Pencil, gleich ob er schwebt oder das Display berührt. Längen in Millimetern.
struct PencilReading {
    /// Ort der Spitze, von der Mitte der Ansicht aus; y zeigt nach oben.
    let tip: SIMD2<Double>
    /// Abstand der Spitze zum Glas.
    let height: Double
    var place: SIMD3<Double> { SIMD3(tip, height) }
    /// Neigung wie in `PencilPose`. Der Azimut springt, wenn der Stift durch die Senkrechte kippt, dieser Wert nicht.
    let lean: SIMD2<Double>
    /// Drehung um die eigene Achse, wie UIKit sie liefert. Vom Stiftende aus gesehen zählt sie gegen den Uhrzeigersinn.
    let roll: Double
    /// Neigung ist nur geschätzt und wird später nachgeliefert (`estimatedPropertiesExpectingUpdates`).
    var estimatesLean = false
    /// Schätzindex von UIKit (`estimationUpdateIndex`), um die spätere Korrektur zuzuordnen.
    var estimateIndex: Int? = nil
    /// Drehung ist nur geschätzt und wird später nachgeliefert.
    var estimatesRoll = false

    /// Winkel im Bogenmaß. `azimuth` zeigt zum Stiftende und zählt im Uhrzeigersinn.
    /// Mit einer schon berechneten Neigung, etwa nach der Sensorkorrektur.
    init(tip: SIMD2<Double>, height: Double, lean: SIMD2<Double>, roll: Double) {
        self.tip = tip
        self.height = height
        self.roll = roll
        self.lean = lean
    }

    init(tip: SIMD2<Double>, height: Double, altitude: Double, azimuth: Double, roll: Double) {
        self.tip = tip
        self.height = height
        self.roll = roll
        lean = cos(altitude) * SIMD2(cos(azimuth), -sin(azimuth))
    }
}

/// Weiß, ob der Stift da ist, führt das Spiegelbild ruhig hinter ihm her und blendet es weich ein und aus.
struct PencilTracker {
    private enum Contact {
        case away, hovering, touching
        /// Gerade abgehoben oder kurz vor dem Aufsetzen: Gleich kommt der nächste Messwert, oder der Stift ist fort.
        case waiting
    }

    /// So viele Sekunden dauert das Ein- und Ausblenden.
    private static let fadeTime = 0.3
    /// Zeitkonstante, mit der sich die Glättung ändert. Gerechnet wird auf dem Logarithmus der Weichheit.
    private static let smoothingTime = 0.5
    /// Logarithmus der Weichheit, die gerade gilt (siehe `update`).
    private var softLog = log(0.001)

    // Was zu sehen ist: Ort der Spitze und ihr Abstand zum Glas in mm, Neigung (Anteil der Stiftachse) und Drehung im
    // Bogenmaß. Die Neigung hängt weicher als der Ort: Sie ist ungenauer gemessen und zittert am langen Stift viel
    // sichtbarer.
    private var tip = CalmFollower(calm: 0.2, slack: 0.7, patience: 0.015)
    private var height = CalmFollower(calm: 0.15, slack: 1.2, patience: 0.08)
    private var lean = CalmFollower(calm: 0.15, slack: 0.032, patience: 0.08)
    private var twist = CalmFollower(calm: 0.15, slack: 0.08, patience: 0.08)

    private var contact = Contact.away
    private var last: PencilReading?
    /// Rechnet die Messwerte in die Drehung um. Was es dabei gelernt hat, gilt auch beim nächsten Start der App.
    private(set) var flatSide = FlatSide.load()
    /// Gemessene Drehung und wie weit sie ungefähr danebenliegt, im Bogenmaß.
    private var turned = (angle: 0.0, error: 0.0)
    /// Zeitpunkt des letzten Messwerts und seine Zustellung.
    private var lastTime = -Double.infinity
    /// Messwerte der letzten Zeit mit ihrem Zeitpunkt, daraus wird für jedes Bild die Lage zu einem festen Zeitpunkt gewählt.
    /// So ruckelt es nicht, wenn Messwerte und Bilder sich in ihrem Takt nicht treffen.
    private var marks: [(time: Double, place: SIMD3<Double>, angle: Double)] = []
    /// Mittlerer Abstand zwischen zwei Messwerten, in Sekunden.
    private var gap = 1.0 / 60
    private var lastSignal = -Double.infinity
    /// Geschwindigkeit der Spitze samt Abstand zum Glas in mm/s.
    private var velocity = SIMD3<Double>.zero

    private var waitingEnd = -Double.infinity
    private var liftTime = -Double.infinity
    /// Wo das Schweben vor der letzten Berührung aufgehört hat.
    private var hoverEnd: SIMD2<Double>?
    /// Ort des letzten Messwerts, falls er verworfen wurde.
    private var doubt: SIMD2<Double>?

    /// Wie weit das Spiegelbild eingeblendet ist, von 0 bis 1.
    private var visibility = 0.0
    /// Das Spiegelbild an seiner alten Stelle, falls der Stift anderswo auftaucht, bevor es dort verschwunden ist.
    private var leaving: (pose: PencilPose, visibility: Double)?

    var isNear: Bool { contact != .away }

    /// Ob die Drehung des Stifts zählt. Aus: Die flache Seite bleibt immer oben, und zwar in der Lage, die der Stift gerade hat.
    var countsRotation = true
    /// Ob der Schatten ausgeblendet wird, wenn der Stift gerade gehalten wird, wie beim Ende des Hoverns.
    var hidesStraightShadow = false
    /// 1, wenn der Stift gerade gehalten wird und alle Messwerte ignoriert werden. 0 ab etwa 7° Neigung.
    private var straightness = 0.0
    /// Wie sehr die Drehung gerade ignoriert wird, von 1 (gerade gehalten) bis 0 (geneigt). Schmaler als `straightness`,
    /// damit eine Drehung bei 6° Neigung voll zählt.
    private var stillness = 0.0
    private static let stillFrom = 4.0 * Double.pi / 180
    private static let stillTo = 4.8 * Double.pi / 180
    /// Geglättete Neigung, mit der entschieden wird, ob der Stift gerade gehalten wird, und ihr Zeitpunkt.
    private var straightMagnitude = 0.0
    private var straightTime = -Double.infinity
    /// Zeitkonstante der Glättung in Sekunden.
    private static let straightSmoothing = 0.08
    private static let straightFrom = 5.0 * Double.pi / 180
    private static let straightTo = 7.0 * Double.pi / 180
    /// Gleitgeschwindigkeit zurück zur Senkrechten in rad/s, sehr langsam. Zurück zur Neigung geht es schnell.
    private static let glideRate = 0.06

    /// 1 bei gerade gehaltenem Stift, 0 ab etwa 7° Neigung, dazwischen weich.
    private static func straightWeight(magnitude: Double) -> Double {
        let x = min(max((magnitude - straightFrom) / (straightTo - straightFrom), 0), 1)
        return 1 - x * x * (3 - 2 * x)
    }

    /// Was gerade zu sehen ist und wie deutlich, von 0 bis 1.
    var image: (pose: PencilPose, opacity: Double)? {
        guard let pose else { return nil }
        let shown = leaving ?? (pose, visibility)
        guard shown.visibility > 0 else { return nil }
        // Weich angefahren und weich beendet.
        return (shown.pose, shown.visibility * shown.visibility * (3 - 2 * shown.visibility))
    }

    /// Lage, bis zu der das Spiegelbild dem Stift gefolgt ist.
    var pose: PencilPose? {
        guard last != nil else { return nil }
        let shownLean = lean.shown
        return PencilPose(tip: SIMD3(Float(tip.shown.x), Float(tip.shown.y), Float(height.shown.x)),
                          lean: SIMD2(Float(shownLean.x), Float(shownLean.y)),
                          twist: Float(twist.shown.x))
    }

    mutating func hovered(_ measured: PencilReading, at now: Double) {
        let reading = measured
        guard contact != .touching, !isOutdated(reading, at: now) else { return }
        // Ein kurzes Ausbleiben der Messwerte, auch direkt nach dem Abheben, ist dieselbe Bewegung. Erst nach einer längeren
        // Pause gilt der Stift als neu aufgetaucht, und die flache Seite steht wieder oben.
        if contact == .away || (contact == .waiting && now - lastSignal > 0.25) { beginSession(with: reading) }
        take(reading, at: now)
        contact = .hovering
        lastSignal = now
    }

    mutating func hoverEnded(at now: Double) {
        guard contact == .hovering, let last else { return }
        // Dicht am Glas setzt der Stift gleich auf, weiter oben hat er den Messbereich verlassen.
        wait(until: last.height < 8 ? now + 0.03 : now)
    }

    mutating func touched(_ measured: PencilReading, at time: Double) {
        let reading = measured
        if let index = measured.estimateIndex { pendingEstimate = index }
        if contact != .touching {
            hoverEnd = last?.tip
            beginSession(with: reading)
        }
        take(reading, at: time)
        contact = .touching
        lastSignal = time
    }

    /// Endgültige Neigung und Drehung, nachdem das System sie für die laufende Berührung nachgeliefert hat.
    /// Ort und Abstand bleiben wie beim letzten Messwert.
    mutating func corrected(lean: SIMD2<Double>, roll: Double, at now: Double, index: Int? = nil) {
        guard contact == .touching, let last else { return }
        // Nur die Korrektur des zuletzt geschätzten Messwerts gilt. Andere Indizes gehören zu älteren Messwerten.
        if let index {
            guard index == pendingEstimate else { return }
            pendingEstimate = nil
        }
        take(PencilReading(tip: last.tip, height: last.height, lean: lean, roll: roll), at: max(now, lastTime))
    }

    mutating func lifted(at now: Double) {
        guard contact == .touching else { return }
        liftTime = now
        doubt = nil
        wait(until: now + 0.03)
    }

    /// Jedes Mal, wenn der Stift neu schwebt oder das Display berührt: Die flache Seite kommt nach oben, und erst ab dort
    /// zählt die Drehung. So sieht man sie im Spiegelbild, und niemand muss den Stift erst ausrichten.
    private mutating func beginSession(with reading: PencilReading) {
        let top = FlatSide.top(for: reading.lean)
        slewTarget = nil
        straightMagnitude = (reading.lean * reading.lean).sum().squareRoot()
        straightTime = -Double.infinity
        trustedRoll = nil
        trustedTime = -Double.infinity
        trustedRate = 0
        inRollEstimate = false
        if countsRotation { flatSide.restart(at: top, reading: reading) }
        turned = (top, 0)
        rotationReference = nil
        // Die flache Seite dreht in einer festen Geschwindigkeit nach oben, statt im selben Bild zu springen.
        // Ob sie bei einer Berührung zuerst gedreht war, ist für die Zeit davor egal: Sie startet bei der letzten Lage.
        sessionPending = true
        marks = []
    }

    /// Vor jedem Bild aufrufen.
    /// - Parameters:
    ///   - dt: Sekunden seit dem letzten Bild.
    ///   - smoothing: 0 = zeigt jeden Messwert, wie er kommt, 1 = gleitet sehr ruhig.
    ///   - frameTime: Zeitpunkt, zu dem dieses Bild zu sehen ist.
    mutating func update(at now: Double, dt: Double, smoothing: Double, frameTime: Double? = nil) {
        guard let last else { return }
        let silence = now - lastSignal
        if contact == .waiting, now >= waitingEnd { contact = .away }
        // Unterwegs nach oben und plötzlich keine Werte mehr: Der Stift ist fort, auch wenn iPadOS es noch nicht meldet.
        if contact == .hovering, last.height > 8, velocity.z > 30, silence > 0.12 { contact = .away }

        // Fehlen Messwerte, rollt das Spiegelbild aus, statt stehen zu bleiben: kurz nach dem Abheben, bis neue kommen, und
        // wenn der Stift fort ist, während es ausgeblendet wird.
        // Gezeigt wird die Lage, die der Stift einen Messabstand früher hatte, zwischen zwei Messwerten gleichmäßig verteilt.
        // So gibt es für jedes Bild einen Messwert davor und einen danach: Das Bild hält nicht an und springt nicht.
        let isMeasured = contact == .hovering || contact == .touching
        let mark = isMeasured ? markAt(frameTime ?? now) : nil
        let place = mark?.place ?? (isMeasured ? last.place : expectedPlace(after: silence - 0.02))
        // Die Glättung wechselt weich. Ein Sprung von 100 auf 0 würde den aufgelaufenen Abstand in einem Bild ausgleichen,
        // und das Bild spränge um einige Millimeter.
        softLog += (log(max(2 * smoothing, 0.001)) - softLog) * (1 - exp(-dt / Self.smoothingTime))
        let softness = exp(softLog)
        // Auf dem Glas zittert die Spitze nicht, und jeder Abstand zum Spiegelbild fällt auf.
        tip.follow(SIMD2(place.x, place.y), dt: dt, softness: contact == .touching ? 0.15 * softness : softness)
        height.follow(SIMD2(place.z, 0), dt: dt, softness: softness)
        // Auch die Neigung läuft als Ziel höchstens mit einer festen Geschwindigkeit, sonst springt ein einzelner
        // Messwert das Gezeigte um einige Grad. Echtes Kippen bleibt darunter nicht zurück.
        // Gerade gehalten: das Ziel ist die Senkrechte, und dorthin gleitet es langsam.
        let target = last.lean * (1 - straightness)
        var leanTarget = target
        if let previous = leanAim {
            let change = target - previous
            let distance = (change * change).sum().squareRoot()
            let towardStraight = (target * target).sum() < (previous * previous).sum()
            // Nahe der Senkrechten gleitet es langsam hin, sonst folgt es dem Stift schnell.
            let nearStraight = straightness > 0 || (last.lean * last.lean).sum() < Self.straightTo * Self.straightTo
            let rate = nearStraight && towardStraight ? Self.glideRate : Self.maxLeanRate
            if distance > rate * dt { leanTarget = previous + change * (rate * dt / distance) }
        }
        leanAim = leanTarget
        lean.follow(leanTarget, dt: dt, softness: softness)
        // Immer auf dem kürzesten Weg: Nahe der Senkrechten schwankt der Messwert so stark, dass er auch einmal ganz
        // herumläuft. Je ungenauer er ist, desto ruhiger bleibt die flache Seite.
        // Das Ziel selbst läuft höchstens mit 12 rad/s (rund 690°/s) weiter. Ein Messsprung von einigen Grad bei fast
        // senkrechtem Stift wird so zu einer gleitenden Drehung, echte Drehungen bleiben unverändert.
        let raw = mark?.angle ?? turned.angle
        let twistTarget: Double
        if let slew = slewTarget {
            let jump = (raw - slew).remainder(dividingBy: 2 * .pi)
            twistTarget = slew + min(max(jump, -Self.maxTurnRate * dt), Self.maxTurnRate * dt)
        } else {
            twistTarget = raw
        }
        slewTarget = twistTarget
        let step = (twistTarget - twist.shown.x).remainder(dividingBy: 2 * .pi)
        // Die Drehung nach oben läuft, bis sie angekommen ist, höchstens eine Sekunde lang.
        if turning && (abs(step) < 0.05 || now - sessionBegan > 2.0) { turning = false }
        if turning {
            // Nach einem neuen Auftritt dreht die flache Seite nach oben. Der weiche Glätter würde eine große
            // Abweichung erst nach einer Wartezeit auf einmal ausgleichen, das wäre ein Sprung.
            twist.start(at: SIMD2(twist.shown.x + min(max(step, -Self.maxTurnRate * dt), Self.maxTurnRate * dt), 0))
        } else {
            twist.follow(SIMD2(twist.shown.x + step, 0), dt: dt, softness: max(softness, 33 * turned.error))
        }

        if let old = leaving {
            // Erst verschwindet es an der alten Stelle, dann erscheint es an der neuen.
            let rest = old.visibility - dt / 0.1
            leaving = rest > 0 ? (old.pose, rest) : nil
        } else {
            let shows = isNear && !(hidesStraightShadow && straightness >= 1)
            visibility = min(max(visibility + (shows ? dt : -dt) / Self.fadeTime, 0), 1)
        }
    }

    private mutating func wait(until end: Double) {
        contact = .waiting
        waitingEnd = end
    }

    /// Letzte Drehung, wie die Schätzung sie gemeldet hat. Aus den Änderungen dazwischen baut sich die Anzeige auf.
    private var rotationReference: Double? = nil

    /// Die Drehung der Schätzung zählt bei jeder Neigung, auch senkrecht. Die Anzeige folgt nur ihren Änderungen, damit sie
    /// beim Wiederkippen nicht springt. Die Schätzung wandert fast senkrecht etwas, das glättet der Glätter unten.
    private mutating func rotationShown(_ raw: (angle: Double, error: Double), lean: SIMD2<Double>, at time: Double) -> (angle: Double, error: Double) {
        defer { rotationReference = raw.angle }
        let dt = min(max(time - rotationTime, 0), 0.1)
        rotationTime = time
        guard let reference = rotationReference else { return (turned.angle, raw.error) }
        let change = (raw.angle - reference).remainder(dividingBy: 2 * .pi)
        // Jede Änderung zählt, gewichtet mit dem Anteil, den der Stift nicht gerade gehalten wird. Ein harter Schalter
        // würde Änderungen beim Umschalten verschlucken, und das Rauschen driftet dann. Die Summe bleibt so exakt.
        // Wie Apple-Projekte es machen: Bei geneigtem Stift zählt die absolute Drehung, die iPadOS liefert. Summierte
        // Änderungen würden sich festfressen. Bei geradem Stift (stillness = 1) bleibt die Haltung stehen.
        let offset = (raw.angle - turned.angle).remainder(dividingBy: 2 * .pi)
        _ = change; _ = dt
        return (turned.angle + (1 - stillness) * offset, raw.error)
    }

    private var rotationTime = -Double.infinity
    private var pendingEstimate: Int? = nil

    /// Die zuletzt gemessene Neigung.
    /// Letzte endgültige Drehung in dieser Berührung, und der Versatz, mit dem geschätzte Drehungen daran anschließen.
    private var trustedRoll: Double? = nil
    private var trustedTime = -Double.infinity
    /// Drehgeschwindigkeit aus den letzten sicheren Messwerten, in rad/s.
    private var trustedRate = 0.0
    private var rollShift = 0.0
    private var inRollEstimate = false

    /// Beginn des letzten Auftritts, und ob er auf den nächsten Messwert wartet.
    private var sessionBegan = -Double.infinity
    private var sessionPending = false
    /// Ziel der flachen Seite im letzten Bild, begrenzt auf die Höchstdrehgeschwindigkeit.
    private var slewTarget: Double? = nil
    /// Ziel der Neigung im letzten Bild.
    private var leanAim: SIMD2<Double>? = nil
    /// Höchstgeschwindigkeit der Neigung in rad/s.
    private static let maxLeanRate = 3.0
    /// Höchstdrehgeschwindigkeit der flachen Seite in rad/s.
    private static let maxTurnRate = 12.0
    /// Die flache Seite dreht nach einem neuen Auftritt noch nach oben.
    private var turning = false

    private mutating func take(_ measured: PencilReading, at time: Double) {
        // Geschätzte Neigung: Bis die endgültige kommt, bleibt die letzte endgültige stehen. Ort und Abstand sind nicht geschätzt.
        // Geschätzte Neigung wird gleich genutzt, damit der Schatten dem Stift folgt. Die Korrektur gleicht sie später aus.
        // Geschätzte Drehung: Der Absolutwert ist unsicher, die Änderungen stimmen meist. Deshalb setzt sie an der letzten
        // sicheren Drehung an und zählt ihre Änderungen. Ein Schätzfehler ergibt so keinen Sprung am Anfang.
        var seenRoll = measured.roll
        if measured.estimatesRoll {
            if !inRollEstimate {
                inRollEstimate = true
                // Wohin die Drehung inzwischen gekommen wäre, wenn sie so weiterläuft wie zuletzt.
                let expected = trustedRoll.map { $0 + trustedRate * (time - trustedTime) } ?? measured.roll
                rollShift = expected - measured.roll
            }
            seenRoll = measured.roll + rollShift
        } else {
            inRollEstimate = false
            if let previous = trustedRoll, time - trustedTime > 0.005 {
                let turn = (measured.roll - previous).remainder(dividingBy: 2 * .pi) / (time - trustedTime)
                trustedRate = min(max(turn, -12), 12)
            }
            trustedRoll = measured.roll
            trustedTime = time
        }
        let reading = PencilReading(tip: measured.tip, height: measured.height, lean: measured.lean, roll: seenRoll)
        if sessionPending {
            sessionBegan = time
            sessionPending = false
            turning = true
        }
        let elapsed = time - lastTime
        let jump = distance(reading.tip, expectedTip(after: elapsed))
        let stamp = estimatedTime(arrival: time, elapsed: elapsed)
        // Gerade gehalten: Messwerte werden ignoriert, die Neigung bleibt, wie sie war, und die Drehung zählt nicht.
        // Ob der Stift gerade gehalten wird, entscheidet die geglättete Neigung. Ein einzelner Messwert bei 5–7° würde
        // sonst bei jedem Bild zwischen „gerade“ und „geneigt“ wechseln: Das Spiegelbild zuckt, und die Drehung driftet.
        let measuredMagnitude = (reading.lean * reading.lean).sum().squareRoot()
        let straightElapsed = max(time - straightTime, 0)
        straightTime = time
        straightMagnitude += (measuredMagnitude - straightMagnitude) * (1 - exp(-straightElapsed / Self.straightSmoothing))
        straightness = Self.straightWeight(magnitude: straightMagnitude)
        let stillX = min(max((straightMagnitude - Self.stillFrom) / (Self.stillTo - Self.stillFrom), 0), 1)
        stillness = 1 - stillX * stillX * (3 - 2 * stillX)
        if countsRotation {
            let raw = flatSide.twist(for: reading, at: time)
            turned = rotationShown(raw, lean: reading.lean, at: time)
        } else {
            turned = (FlatSide.top(for: reading.lean), 0)
        }
        // Weiter weg, als eine Hand zwischen zwei Messwerten kommt: dort neu anfangen. War der Stift fort, dann umso eher,
        // je blasser das Bild schon ist.
        if last == nil || jump >= 45 * (contact == .away ? visibility : 1) {
            if let pose, visibility > 0, leaving == nil { leaving = (pose, visibility) }
            visibility = 0
            velocity = .zero
            tip.start(at: reading.tip)
            height.start(at: SIMD2(reading.height, 0))
            lean.start(at: reading.lean)
            leanAim = nil
            twist.start(at: SIMD2(turned.angle, 0))
            marks = []
        } else if let last {
            if elapsed > 0.001 {
                velocity += (1 - exp(-elapsed / 0.02)) * ((reading.place - last.place) / elapsed - velocity)
            }
        }
        marks.removeAll { $0.time < time - 0.3 }
        marks.append((stamp, reading.place, turned.angle))
        last = reading
        lastTime = max(time, lastTime)
    }

    /// Wann der Messwert wirklich entstand. Die Ankunft schwankt um einige Millisekunden, der Takt des Stifts nicht. Deshalb
    /// rechnet man mit dem gleichmäßigen Takt weiter und zieht die Hälfte der Abweichung nach.
    private mutating func estimatedTime(arrival: Double, elapsed: Double) -> Double {
        if elapsed > 0.001 && elapsed < 0.1 { gap += 0.05 * (elapsed - gap) }
        guard let previous = marks.last?.time, lastTime.isFinite else { return arrival }
        let predicted = previous + gap
        // Nach einer Pause, oder wenn etwas ganz anders kommt, gilt die Ankunft.
        guard abs(arrival - predicted) < 0.05 else { return arrival }
        return max(predicted + 0.5 * (arrival - predicted), previous + 0.001)
    }

    /// Lage und Drehung zu einem Zeitpunkt, zwischen den Messwerten gleichmäßig verteilt. Nach dem letzten wird nicht
    /// weitergerechnet, dort bleibt es beim letzten Messwert.
    private func markAt(_ time: Double) -> (place: SIMD3<Double>, angle: Double)? {
        guard let first = marks.first, let last = marks.last else { return nil }
        guard time > first.time else { return (first.place, first.angle) }
        if let newer = marks.firstIndex(where: { $0.time >= time }), newer > 0 {
            let (a, b) = (marks[newer - 1], marks[newer])
            let share = b.time > a.time ? min(max((time - a.time) / (b.time - a.time), 0), 1) : 1
            // Der Winkel wird auf dem kürzesten Weg verbunden, wie bei der Drehung selbst.
            return (a.place + share * (b.place - a.place), a.angle + share * (b.angle - a.angle).remainder(dividingBy: 2 * .pi))
        }
        // Hinter dem neuesten Messwert läuft die Lage höchstens eine Messperiode auf dem letzten Tempo weiter. So entsteht
        // keine Verzögerung, und bei einem kurzen Aussetzer bleibt das Bild nicht hängen.
        guard marks.count >= 2 else { return (last.place, last.angle) }
        let before = marks[marks.count - 2]
        let span = last.time - before.time
        guard span > 0 else { return (last.place, last.angle) }
        let ahead = min(max(time - last.time, 0), gap)
        return (last.place + (ahead / span) * (last.place - before.place), last.angle)
    }


    /// Rund um das Abheben meldet iPadOS noch einmal die Stelle, an der das Schweben vor der Berührung aufgehört hat,
    /// manchmal erst nach den ersten neuen Werten. Folgte man ihr, spränge das Spiegelbild kurz dorthin zurück.
    private mutating func isOutdated(_ reading: PencilReading, at now: Double) -> Bool {
        let elapsed = now - liftTime
        guard elapsed < 0.25 else { return false }
        let gap = distance(reading.tip, expectedTip(after: now - lastTime))
        // Wer beim Tippen ganz ruhig hält, schwebt danach wirklich wieder an derselben Stelle.
        if gap > 1, reading.tip == hoverEnd { return true }
        // So weit kann ihn sein Schwung inzwischen getragen haben.
        let reach = 4 + 0.02 * distance(SIMD2(velocity.x, velocity.y), .zero) + 300 * elapsed
        let before = doubt
        doubt = gap > reach ? reading.tip : nil
        guard gap > reach else { return false }
        // Kommen abseits der alten Stelle zwei verschiedene Werte nacheinander, war die Hand wirklich so schnell.
        let isNearHoverEnd = hoverEnd.map { distance($0, reading.tip) < 15 } ?? false
        return before == nil || before == reading.tip || isNearHoverEnd
    }

    /// Wo die Spitze so viele Sekunden nach dem letzten Messwert zu erwarten ist, wenn ihr Schwung ausläuft.
    private func expectedPlace(after elapsed: Double) -> SIMD3<Double> {
        guard let last else { return .zero }
        let place = last.place + 0.07 * (1 - exp(-max(elapsed, 0) / 0.07)) * velocity
        return SIMD3(place.x, place.y, max(place.z, 0))
    }

    private func expectedTip(after elapsed: Double) -> SIMD2<Double> {
        let place = expectedPlace(after: elapsed)
        return SIMD2(place.x, place.y)
    }

    private func distance(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double {
        ((a - b) * (a - b)).sum().squareRoot()
    }
}
