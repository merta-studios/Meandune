import MetalKit
import simd
import SwiftUI
import UIKit

// Aus dem Paket PencilSpiegel22 (MeanduneAssets/PencilShadowModul),
// für Meandune angepasst (0.0.0.43): Die Oberfläche bekommt ihre
// Pose-Daten aus Meandunes bestehender, hit-freier Übergabe
// (PencilHoverOverlayState inkl. hitTest-Hover-Feed) statt aus eigenen
// Erkennnern/Touch-Handlern, die im Overlay ohnehin nicht hittbar
// wären. Tracker (PencilTracker), Glättung, flache Seite und Renderer
// bleiben unverändert aus dem Paket. Fällt Metal aus, zeigt der
// Container stattdessen die bisherige CPU-Darstellung.

// MARK: - Oberfläche

/// Zeigt das Spiegelbild des Apple Pencil als transparentes Overlay.
final class MirrorSurface: MTKView, MTKViewDelegate {
    var settings = MirrorSettings() {
        didSet { if settings != oldValue { showChanges() } }
    }
    /// Ob der Metal-Renderer bereit ist; sonst greift der Container auf
    /// die CPU-Darstellung zurück.
    private(set) var hasRenderer = false

    /// Höhe über dem Glas in mm, bei der `zOffset` den Wert 1 hat.
    private static let hoverRange = 20.0
    /// So weit ist das Auge vom Display entfernt, in mm.
    private static let eyeDistance: Float = 1000

    private var renderer: MirrorRenderer?
    /// Gibt den Takt vor, solange die Ansicht in einem Fenster ist.
    private var clock: CADisplayLink?

    private var tracker = PencilTracker()
    /// Für wann das letzte Bild bestimmt war.
    private var lastShown = CACurrentMediaTime()
    private var lastChange = CACurrentMediaTime()
    /// Ob der vorherige gefütterte Zustand eine Berührung war; beim
    /// Übergang zum Hover muss der Tracker erst abheben (Paket-
    /// Verhalten bei touchesEnded), sonst ignoriert er Hover-Werte.
    private var wasTouching = false

    override init(frame: CGRect, device: MTLDevice?) {
        super.init(frame: frame, device: device ?? MTLCreateSystemDefaultDevice())
        colorPixelFormat = .bgra8Unorm_srgb
        // Depth attachment for the renderer's depth pipeline (0.0.0.47);
        // harmless when the painter fallback pipeline is in use.
        depthStencilPixelFormat = .depth32Float
        sampleCount = 4
        // Gezeichnet wird nur, wenn `clock` es sagt.
        isPaused = true
        enableSetNeedsDisplay = false
        isMultipleTouchEnabled = true
        // Transparentes Overlay über der App: Pass lädt mit Alpha 0.
        isOpaque = false
        layer.isOpaque = false
        backgroundColor = .clear
        clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        isUserInteractionEnabled = false
        renderer = MirrorRenderer.shared()
        hasRenderer = renderer != nil
        delegate = self
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) wird nicht verwendet")
    }

    deinit {
        clock?.invalidate()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        clock?.invalidate()
        clock = nil
        guard window != nil else { return }
        guard hasRenderer else { return }
        let link = CADisplayLink(target: self, selector: #selector(drawNextFrame))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        clock = link
        showChanges()
    }

    // MARK: Pencil-Fütterung aus Meandunes Pose-Übergabe

    /// Eine Pose der App-Übergabe (Fensterkoordinaten) in den Tracker
    /// geben. Berührung meldet Höhe 0, Schweben seine Höhe.
    func update(pose: PencilHoverPoseData, isTouching: Bool) {
        let now = CACurrentMediaTime()
        if wasTouching && !isTouching {
            tracker.lifted(at: now)
        }
        wasTouching = isTouching
        let reading = reading(
            at: pose.location,
            height: isTouching ? 0 : Double(pose.hoverDistance) * Self.hoverRange,
            altitude: Double(pose.altitude),
            azimuth: Double(pose.azimuth),
            roll: Double(pose.roll)
        )
        if isTouching {
            tracker.touched(reading, at: now)
        } else {
            tracker.hovered(reading, at: now)
        }
        showChanges()
    }

    private func reading(at location: CGPoint, height: Double, altitude: Double, azimuth: Double, roll: Double) -> PencilReading {
        PencilReading(tip: SIMD2(Double(location.x - bounds.midX), Double(bounds.midY - location.y)) * millimetersPerPoint,
                      height: height, altitude: altitude, azimuth: azimuth, roll: roll)
    }

    // MARK: Zeichnen

    /// Etwas hat sich geändert: wieder zeichnen, bis alles zur Ruhe gekommen ist.
    @objc private func showChanges() {
        lastChange = CACurrentMediaTime()
        guard let clock, clock.isPaused else { return }
        lastShown = lastChange
        clock.isPaused = false
    }

    @objc private func drawNextFrame() {
        // Eine Ansicht ohne Fläche hat nichts, worauf sich zeichnen ließe.
        if !bounds.isEmpty { draw() }
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        showChanges()
    }

    func draw(in view: MTKView) {
        guard let clock else { return }
        let now = CACurrentMediaTime()
        // Gezählt wird von Bild zu Bild. Der Aufruf selbst kommt mal früher, mal später.
        let shown = max(clock.targetTimestamp, now)
        let dt = min(max(shown - lastShown, 0), 0.1)
        lastShown = shown
        FrameMeter.shared.count(at: now)
        tracker.countsRotation = settings.countsRotation
        tracker.hidesStraightShadow = settings.hidesStraightShadow
        tracker.update(at: now, dt: dt, smoothing: settings.smoothing, frameTime: shown)

        var uniforms = Uniforms()
        if let image = tracker.image {
            // Das Auge blickt senkrecht auf die Spitze. So liegt das Spiegelbild eines senkrechten Stifts überall genau
            // hinter ihr. Von der Mitte des Displays aus gesehen wirkte es umso schiefer, je näher es dem Rand kommt.
            let eye = SIMD3(image.pose.tip.x, image.pose.tip.y, Self.eyeDistance)
            uniforms.worldFromModel = image.pose.worldFromModel
            uniforms.clipFromModel = mirrorProjection(eye: eye, size: sizeInMillimeters) * uniforms.worldFromModel
            uniforms.eye = SIMD4(eye.x, eye.y, -eye.z, 1)
            uniforms.tint = SIMD4(SIMD3(repeating: settings.tintIsWhite ? 1 : 0), Float(settings.tint))
            // Der Nebel wandert mit der Höhe: Bei maximaler Höhe gilt das eine Paar, am Glas das andere.
            let height = min(max(Double(image.pose.tip.z) / Self.hoverRange, 0), 1)
            let start = settings.fogTouchStart + (settings.fogStart - settings.fogTouchStart) * height
            let end = settings.fogTouchEnd + (settings.fogEnd - settings.fogTouchEnd) * height
            // Persisted settings can violate start < end (didSet does
            // not run during decoding); smoothstep needs a sane range.
            let safeStart = min(start, end - 5)
            let safeEnd = max(end, safeStart + 5)
            uniforms.fog = SIMD2(Float(safeStart), Float(safeEnd))
            uniforms.opacity = Float(image.opacity * (1 - settings.transparency))
        }
        uniforms.variant = SIMD2(settings.modelIsWhite ? 0 : 1, settings.showsFlatSide ? 0 : 1)
        let isDrawn = renderer?.draw(in: self, uniforms: uniforms)
        // Erst anhalten, wenn vom Stift nichts mehr zu sehen ist und sich seit zwei Sekunden nichts geändert hat.
        if isDrawn != false, tracker.image == nil, now - lastChange > 2 {
            clock.isPaused = true
            tracker.flatSide.save()
        }
    }

    // MARK: Maße

    /// Damit das Spiegelbild so groß ist wie der echte Stift.
    private var millimetersPerPoint: Double {
        let screen = window?.windowScene?.screen ?? .main
        // Das iPad mini hat 326 Pixel pro Zoll, alle anderen iPads mit Schwebe-Erkennung haben 264.
        let pixelsPerInch: Double = min(screen.nativeBounds.width, screen.nativeBounds.height) < 1600 ? 326 : 264
        return 25.4 * screen.nativeScale / pixelsPerInch
    }

    private var sizeInMillimeters: SIMD2<Float> {
        SIMD2(Float(bounds.width * millimetersPerPoint), Float(bounds.height * millimetersPerPoint))
    }
}

// MARK: - Container mit CPU-Rückfall

/// Trägt entweder die Metal-Oberfläche oder, falls Metal nicht bereit
/// ist, die bisherige CPU-Darstellung (PencilReflectionView). Füttert
/// beide aus derselben Pose-Übergabe.
final class PencilMirrorContainerView: UIView {
    private let mirrorSurface: MirrorSurface?
    private let fallbackView: PencilReflectionView?

    override init(frame: CGRect) {
        let surface = MirrorSurface(frame: .zero)
        if surface.hasRenderer {
            mirrorSurface = surface
            fallbackView = nil
        } else {
            mirrorSurface = nil
            fallbackView = PencilReflectionView(frame: .zero)
        }
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        layer.isOpaque = false
        isUserInteractionEnabled = false
        if let mirrorSurface {
            mirrorSurface.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            addSubview(mirrorSurface)
        }
        if let fallbackView {
            fallbackView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            addSubview(fallbackView)
        }
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) wird nicht verwendet")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        mirrorSurface?.frame = bounds
        fallbackView?.frame = bounds
    }

    func update(pose: PencilHoverPoseData, isTouching: Bool, settings: MirrorSettings) {
        if let mirrorSurface {
            mirrorSurface.settings = settings
            mirrorSurface.update(pose: pose, isTouching: isTouching)
        } else {
            fallbackView?.update(pose: pose, isTouching: isTouching)
        }
    }
}

// MARK: - SwiftUI-Brücke

/// Bindet den Container (Paket-Metal oder CPU-Rückfall) ins Overlay ein.
struct PencilMirrorRepresentable: UIViewRepresentable {
    let pose: PencilHoverPoseData
    let isTouching: Bool
    let settings: MirrorSettings

    func makeUIView(context: Context) -> PencilMirrorContainerView {
        PencilMirrorContainerView(frame: .zero)
    }

    func updateUIView(_ view: PencilMirrorContainerView, context: Context) {
        view.update(pose: pose, isTouching: isTouching, settings: settings)
    }
}
