import SwiftUI
import UIKit

/// UIKit's azimuth unit vector is expressed in the receiving view's
/// coordinates. Convert the vector once at each input boundary; the hover-only
/// calibration is applied later, after contact and hover have their own poses.
private func pencilAzimuth(from vector: CGVector, fallback: CGFloat) -> CGFloat {
    let lengthSquared = vector.dx * vector.dx + vector.dy * vector.dy
    guard vector.dx.isFinite, vector.dy.isFinite, lengthSquared > 0.000001 else {
        return fallback
    }
    return CGFloat(atan2(Double(vector.dy), Double(vector.dx)))
}

struct PencilHoverPoseData: Equatable {
    let location: CGPoint
    let altitude: CGFloat
    let azimuth: CGFloat
    let hoverDistance: CGFloat
    let roll: CGFloat
}

final class PencilHoverOverlayState: ObservableObject {
    static let shared = PencilHoverOverlayState()
    @Published var pose: PencilHoverPoseData?
    @Published var visibility: CGFloat = 0
    @Published var fadeDuration: TimeInterval = 0.3
    @Published var isTouching = false

    private var generation = 0
    private var sessionTransition = false
    private var pendingPose: PencilHoverPoseData?
    private var contactTouches: [ObjectIdentifier: UITouch] = [:]
    private var contactOrder: [ObjectIdentifier] = []
    private var estimatedPoses: [ObjectIdentifier: [NSNumber: PencilHoverPoseData]] = [:]
    private var hoverSessionActive = false
    private var suppressHoverUntilExit = false
    /// Pencil hover touches delivered as window-level hover events
    /// (regionEntered/regionMoved/regionExited). This source does not
    /// depend on hit-testing, so the reflection appears anywhere.
    private var activeHoverTouches: Set<ObjectIdentifier> = []
    /// Last altitude/azimuth/roll seen from the UIKit hover recognizers.
    /// The location-only SwiftUI hover source reuses them so the
    /// reflection keeps tracking (with the correct tilt) even where the
    /// recognizers are starved.
    private var lastHoverAngles: (altitude: CGFloat, azimuth: CGFloat, hoverDistance: CGFloat, roll: CGFloat)?
    /// When the last full-angle hover pose arrived. Location-only hover
    /// (SwiftUI canvas) is suppressed while a full source is live, so the
    /// two never alternate stale/fresh angles (jitter).
    private var lastFullHoverPoseTime: Date = .distantPast
    /// When the last RECOGNIZER pose arrived (window/root/canvas hover
    /// recognizers carry a fresh zOffset; the sendEvent touch feed has
    /// no zOffset and reuses a stale one). While a recognizer pose is
    /// fresh, touch-feed poses are ignored (0.0.0.44): over the bar the
    /// two sources alternated fresh/stale heights every sample and the
    /// reflection trembled, while on the canvas only the feed runs.
    private var lastRecognizerHoverTime: Date = .distantPast

    private init() {}

    static func millimetersPerPoint(for view: UIView) -> CGFloat {
        let screen = view.window?.screen ?? UIScreen.main
        return PencilReflectionTransform.millimetersPerPoint(
            nativeScale: screen.nativeScale,
            pixelSize: screen.nativeBounds.size
        )
    }

    var shouldSuppressHover: Bool {
        isTouching || suppressHoverUntilExit
    }

    func show(
        _ newPose: PencilHoverPoseData,
        millimetersPerPoint: CGFloat = 1
    ) {
        guard newPose.location.x.isFinite, newPose.location.y.isFinite else { return }
        // Deadband: drop sub-perceptual pose chatter (resting hover noise
        // restarting the display link / re-rasterizing every sample).
        // Wider while hovering (0.0.0.42): multi-source hover samples
        // alternate by more than the contact tolerances, which read as
        // trembling; the display-link smoothing interpolates between
        // accepted poses so slow tracking stays continuous.
        if !sessionTransition, let current = pose, visibility > 0.99 {
            let locationTolerance: CGFloat = isTouching ? 1.0 : 1.5
            let angleTolerance: CGFloat = isTouching ? 0.035 : 0.05
            let azimuthDelta = ((newPose.azimuth - current.azimuth + .pi)
                .truncatingRemainder(dividingBy: 2 * .pi) - .pi)
            let rollDelta = ((newPose.roll - current.roll + .pi)
                .truncatingRemainder(dividingBy: 2 * .pi) - .pi)
            if abs(newPose.location.x - current.location.x) < locationTolerance
                && abs(newPose.location.y - current.location.y) < locationTolerance
                && abs(newPose.altitude - current.altitude) < 0.016
                && abs(azimuthDelta) < angleTolerance
                && abs(rollDelta) < angleTolerance
                && abs(newPose.hoverDistance - current.hoverDistance) < 0.02 {
                return
            }
        }
        // Updates during the old-location fade only replace the pending new
        // pose; they do not restart the 0.1-second transition indefinitely.
        if sessionTransition {
            pendingPose = newPose
            return
        }
        // A large movement within a visible hover is not a new session. This
        // avoids a 0.1-second disappearance on fast, continuous Pencil movement.
        let isNewSession = pose == nil || visibility < 0.01

        if isNewSession, pose != nil {
            generation += 1
            let token = generation
            sessionTransition = true
            pendingPose = newPose
            fadeDuration = 0.1
            visibility = 0
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                guard self.generation == token, self.sessionTransition else { return }
                self.pose = self.pendingPose ?? newPose
                self.pendingPose = nil
                self.sessionTransition = false
                self.fadeDuration = 0.3
                self.visibility = 1
            }
            return
        }

        generation += 1
        pose = newPose
        if visibility < 0.99 {
            fadeDuration = 0.3
        }
        visibility = 1
    }

    /// Contact input is continuous and must not wait for the hover session's
    /// fade timer. The reflection's own smoothing supplies the visual easing.
    func showTouch(
        _ newPose: PencilHoverPoseData,
        millimetersPerPoint: CGFloat = 1
    ) {
        guard newPose.location.x.isFinite, newPose.location.y.isFinite else { return }
        // If hover was already active, keep that exact recognizer suppressed
        // through contact and until its exit. A later new hover can start again.
        if !isTouching && hoverSessionActive {
            suppressHoverUntilExit = true
        }
        isTouching = true
        generation += 1
        sessionTransition = false
        pendingPose = nil
        pose = newPose
        fadeDuration = 0.1
        visibility = 1
    }

    /// A hover recognizer can also receive contact touches on some systems.
    /// Never let that secondary source overwrite an admitted contact pose.
    func showHover(
        _ newPose: PencilHoverPoseData,
        millimetersPerPoint: CGFloat = 1
    ) {
        guard !shouldSuppressHover else { return }
        lastHoverAngles = (newPose.altitude, newPose.azimuth, newPose.hoverDistance, newPose.roll)
        lastFullHoverPoseTime = Date()
        // No quarter-turn calibration here: the reflection is a mirror of
        // the real pencil, so the raw azimuth must match the physical pen
        // for hover and contact alike (see PencilReflectionGeometry).
        show(newPose, millimetersPerPoint: millimetersPerPoint)
    }


    /// A pose from a UIHoverGestureRecognizer (fresh zOffset + angles).
    /// Marks the recognizer source live so the touch feed (no zOffset)
    /// steps back instead of alternating heights with it (0.0.0.44).
    func showRecognizerHover(
        _ newPose: PencilHoverPoseData,
        millimetersPerPoint: CGFloat = 1
    ) {
        lastRecognizerHoverTime = Date()
        showHover(newPose, millimetersPerPoint: millimetersPerPoint)
    }

    /// Delayed idle-hide (Agent4, 0.0.0.39): recognizer-end paths call
    /// this instead of hiding immediately. Immediate hides from one
    /// source killed poses other sources were still streaming, which
    /// read as flicker/jitter and a shadow that only appeared on the
    /// bar. Here the hide fires only if NOTHING has delivered a pose
    /// for the whole grace period and no touch session is active.
    /// The feed's regionExited still hides promptly when it arrives;
    /// this is the backstop for recognizer-only delivery.
    func scheduleHideIfIdle(delay: TimeInterval = 0.3) {
        let token = generation
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self else { return }
            // A Pencil contact owns the reflection; touch-end paths
            // schedule their own hide after release.
            if self.isTouching { return }
            let idleFor = Date().timeIntervalSince(self.lastFullHoverPoseTime)
            if self.generation != token || idleFor < delay {
                // Poses arrived during the grace period (a stray sample
                // after regionExited used to cancel the only scheduled
                // hide forever — the reflection then never faded).
                // Keep waiting in bounded steps until a full quiet
                // delay passes with no new pose, then hide below.
                self.scheduleHideIfIdle(delay: delay)
                return
            }
            // Truly idle — also drop stale hover-touch identities whose
            // regionExited never arrived (identity churn), which used to
            // block this hide permanently.
            self.activeHoverTouches.removeAll()
            self.hoverSessionActive = false
            self.suppressHoverUntilExit = false
            self.hideHover()
        }
    }

    /// Hide only a hover session. An active contact must remain visible even
    /// when another input arrives in the same event.
    func hideHover() {
        guard !isTouching, pose != nil || visibility > 0 else { return }
        hide()
    }

    func hide() {
        // Hover/finger cleanup must never hide another active Pencil contact.
        guard contactTouches.isEmpty else { return }
        isTouching = false
        if !hoverSessionActive {
            suppressHoverUntilExit = false
        }
        estimatedPoses.removeAll()
        generation += 1
        let token = generation
        sessionTransition = false
        pendingPose = nil
        fadeDuration = 0.1
        visibility = 0
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            guard self.generation == token else { return }
            self.pose = nil
        }
    }

    func reset() {
        isTouching = false
        hoverSessionActive = false
        suppressHoverUntilExit = false
        activeHoverTouches.removeAll()
        contactTouches.removeAll()
        contactOrder.removeAll()
        estimatedPoses.removeAll()
        generation += 1
        sessionTransition = false
        pendingPose = nil
        pose = nil
        visibility = 0
        fadeDuration = 0.3
    }

    private func makePose(
        for touch: UITouch,
        in view: UIView,
        hoverDistance: CGFloat = 0
    ) -> PencilHoverPoseData {
        let roll: CGFloat
        if #available(iOS 17.5, *) {
            roll = touch.rollAngle
        } else {
            roll = 0
        }
        let altitude: CGFloat
        let azimuth: CGFloat
        if #available(iOS 16.4, *) {
            altitude = touch.altitudeAngle
            let vector = touch.azimuthUnitVector(in: view)
            azimuth = pencilAzimuth(
                from: vector,
                fallback: touch.azimuthAngle(in: view)
            )
        } else {
            altitude = .pi / 3
            azimuth = 0
        }
        return PencilHoverPoseData(
            location: touch.location(in: view),
            altitude: altitude,
            azimuth: azimuth,
            hoverDistance: hoverDistance,
            roll: roll
        )
    }

    /// Window-level Pencil hover events (delivered via sendEvent with type
    /// .hover, independent of hit-testing). regionEntered/regionMoved carry
    /// the same touch properties (location, altitude, azimuth, roll) as
    /// contact touches; only the hover distance is reused from the last
    /// recognizer pose because UITouch has no zOffset.
    func updateHoverTouch(_ touch: UITouch, in view: UIView) {
        guard touch.type == .pencil else { return }
        let key = ObjectIdentifier(touch)
        switch touch.phase {
        case .regionEntered, .regionMoved:
            activeHoverTouches.insert(key)
            hoverSessionActive = true
            if isTouching {
                suppressHoverUntilExit = true
            } else {
                // Stale-suppression clear (0.0.0.41): a feed pose while
                // NOT touching must never be blocked by suppression
                // left over from an earlier contact/session.
                suppressHoverUntilExit = false
            }
            // Source arbitration (0.0.0.44): a fresh recognizer pose
            // (with real zOffset) wins over this feed's reused height.
            // Alternating the two over the bar read as jitter.
            if Date().timeIntervalSince(lastRecognizerHoverTime) < 0.1 {
                return
            }
            let hoverDistance = lastHoverAngles?.hoverDistance ?? 0
            let pose = makePose(for: touch, in: view, hoverDistance: hoverDistance)
            showHover(pose, millimetersPerPoint: Self.millimetersPerPoint(for: view))
        case .regionExited:
            activeHoverTouches.remove(key)
            if activeHoverTouches.isEmpty, !isTouching {
                hoverSessionActive = false
                suppressHoverUntilExit = false
                // Delayed hide (0.0.0.41): hover touch identity is not
                // guaranteed stable across region events; an instant
                // hide on a churned exit killed live poses between
                // regionMoved samples (flicker / "only on bar").
                scheduleHideIfIdle()
            }
        default:
            break
        }
    }

    /// UIKit delivers pencil touches through the window rather than through
    /// UIHoverGestureRecognizer. Route those samples through the same state so
    /// the reflection follows a touching Pencil Pro instead of freezing at the
    /// last hover location.
    func updateTouch(_ touch: UITouch, in view: UIView) {
        guard touch.type == .pencil else { return }
        let key = ObjectIdentifier(touch)
        if touch.phase == .ended || touch.phase == .cancelled {
            contactTouches.removeValue(forKey: key)
            contactOrder.removeAll { $0 == key }
            estimatedPoses.removeValue(forKey: key)
            // If another Pencil is still down, show that contact instead of
            // hiding the overlay or leaving a stale pose behind.
            if let remainingKey = contactOrder.last,
               let remainingTouch = contactTouches[remainingKey] {
                let pose = makePose(for: remainingTouch, in: view)
                showTouch(pose, millimetersPerPoint: Self.millimetersPerPoint(for: view))
            } else {
                // Releasing the Pencil must not hide the reflection: it
                // stays at the release pose and hands control back to the
                // hover recognizer, which keeps updating it while the
                // Pencil hovers and fades it only when the hover truly ends
                // (Pencil lifted away). If no hover session is active, fade
                // out shortly unless a new pose arrives first.
                isTouching = false
                suppressHoverUntilExit = false
                estimatedPoses.removeAll()
                generation += 1
                let token = generation
                sessionTransition = false
                pendingPose = nil
                fadeDuration = 0.3
                visibility = pose == nil ? 0 : 1
                if !hoverSessionActive, pose != nil {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
                        guard let self, self.generation == token,
                              !self.hoverSessionActive, !self.isTouching,
                              self.contactTouches.isEmpty else { return }
                        self.hide()
                    }
                }
            }
            return
        }
        guard touch.phase == .began || touch.phase == .moved || touch.phase == .stationary else {
            return
        }
        contactTouches[key] = touch
        if !contactOrder.contains(key) {
            contactOrder.append(key)
        }
        let newPose = makePose(for: touch, in: view)
        if let index = touch.estimationUpdateIndex {
            let expected = touch.estimatedPropertiesExpectingUpdates
            var poses = estimatedPoses[key] ?? [:]
            if expected.contains(.azimuth) || expected.contains(.altitude) {
                poses[index] = newPose
            } else {
                poses.removeValue(forKey: index)
            }
            estimatedPoses[key] = poses
        }
        showTouch(newPose, millimetersPerPoint: Self.millimetersPerPoint(for: view))
    }

    /// UIKit can deliver the real azimuth/altitude after the original touch
    /// event. The later values replace the cached estimates; the index only
    /// correlates the update with the touch that requested it.
    func updateEstimatedProperties(_ touch: UITouch, in view: UIView) {
        guard touch.type == .pencil else { return }
        let key = ObjectIdentifier(touch)
        guard let index = touch.estimationUpdateIndex else { return }
        var poses = estimatedPoses[key] ?? [:]
        guard contactTouches[key] != nil,
              touch.phase != .ended,
              touch.phase != .cancelled,
              let previous = poses[index] else {
            poses.removeValue(forKey: index)
            estimatedPoses[key] = poses
            return
        }
        let current = makePose(for: touch, in: view)
        let expected = touch.estimatedPropertiesExpectingUpdates
        let updated = PencilHoverPoseData(
            location: current.location,
            altitude: current.altitude,
            azimuth: current.azimuth,
            hoverDistance: previous.hoverDistance,
            roll: current.roll
        )
        if expected.contains(.altitude) || expected.contains(.azimuth) {
            poses[index] = updated
        } else {
            poses.removeValue(forKey: index)
        }
        estimatedPoses[key] = poses
        // This callback belongs to this contact, not to hover or another touch.
        showTouch(updated, millimetersPerPoint: Self.millimetersPerPoint(for: view))
    }

}

// A single recognizer is attached to the app window. It observes hover events
// without cancelling touches and only accepts Apple Pencil input.
final class PencilHoverController: NSObject, UIGestureRecognizerDelegate {
    let state: PencilHoverOverlayState
    private let recognizer: UIHoverGestureRecognizer
    private let rootRecognizer: UIHoverGestureRecognizer
    private weak var attachedView: UIView?
    private weak var attachedRootView: UIView?
    private var activeHoverRecognizers: Set<UIHoverGestureRecognizer> = []

    init(state: PencilHoverOverlayState) {
        self.state = state
        self.recognizer = UIHoverGestureRecognizer()
        self.rootRecognizer = UIHoverGestureRecognizer()
        super.init()
        for hoverRecognizer in [recognizer, rootRecognizer] {
            hoverRecognizer.addTarget(self, action: #selector(handleHover(_:)))
            hoverRecognizer.delegate = self
            hoverRecognizer.allowedTouchTypes = [UITouch.TouchType.pencil.rawValue as NSNumber]
            hoverRecognizer.cancelsTouchesInView = false
            hoverRecognizer.delaysTouchesEnded = false
        }
    }

    func attach(to view: UIView) {
        if attachedView === view { return }
        attachedView?.removeGestureRecognizer(recognizer)
        attachedRootView?.removeGestureRecognizer(rootRecognizer)
        attachedRootView = nil
        view.addGestureRecognizer(recognizer)
        attachedView = view
        // A second recognizer on the root view keeps hover poses flowing
        // even where a descendant's own hover handling would otherwise
        // starve the window-level one, so the reflection is tracked across
        // the whole window. Duplicate poses are harmless (same pose/show).
        if let rootView = (view as? UIWindow)?.rootViewController?.view,
           rootView !== view {
            rootView.addGestureRecognizer(rootRecognizer)
            attachedRootView = rootView
        }
    }

    func detach() {
        attachedView?.removeGestureRecognizer(recognizer)
        attachedRootView?.removeGestureRecognizer(rootRecognizer)
        attachedView = nil
        attachedRootView = nil
        activeHoverRecognizers.removeAll()
        state.reset()
    }

    // SwiftUI's continuous hover on the toolbar buttons must not starve
    // the window/root recognizers: the reflection has to keep tracking
    // while the Pencil hovers over buttons too.
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }

    @objc private func handleHover(_ sender: UIHoverGestureRecognizer) {
        guard let view = attachedView else { return }
        switch sender.state {
        case .began:
            activeHoverRecognizers.insert(sender)
            updateHover(sender, in: view)
        case .changed:
            guard activeHoverRecognizers.contains(sender) else { return }
            updateHover(sender, in: view)
        case .ended, .cancelled, .failed:
            activeHoverRecognizers.remove(sender)
            // Two recognizers (window + root view) feed one shared state;
            // only the last one ending closes the session. A single
            // shared boolean let either recognizer kill (and freeze)
            // the other's live poses.
            if activeHoverRecognizers.isEmpty {
                // Delayed idle-hide instead of an instant one: the
                // app-level feed or the canvas recognizer may still be
                // streaming poses (instant hide = flicker/jitter).
                state.scheduleHideIfIdle()
            }
        default:
            break
        }
    }

    private func updateHover(_ sender: UIHoverGestureRecognizer, in view: UIView) {
        // A contact owns the reflection until this recognizer exits. In
        // particular, do not resurrect its old pose after Pencil release.
        guard !state.shouldSuppressHover else { return }
        let altitude: CGFloat
        let azimuth: CGFloat
        if #available(iOS 16.4, *) {
            altitude = sender.altitudeAngle
            let vector = sender.azimuthUnitVector(in: view)
            azimuth = pencilAzimuth(
                from: vector,
                fallback: sender.azimuthAngle(in: view)
            )
        } else {
            altitude = .pi / 3
            azimuth = 0
        }
        let hoverDistance: CGFloat
        if #available(iOS 16.1, *) {
            hoverDistance = sender.zOffset
        } else {
            hoverDistance = 0
        }
        let roll: CGFloat
        if #available(iOS 17.5, *) {
            roll = sender.rollAngle
        } else {
            roll = 0
        }
        state.showRecognizerHover(
            PencilHoverPoseData(
                location: sender.location(in: view),
                altitude: altitude,
                azimuth: azimuth,
                hoverDistance: hoverDistance,
                roll: roll
            ),
            millimetersPerPoint: PencilHoverOverlayState.millimetersPerPoint(for: view)
        )
    }
}


struct PencilHoverOverlay: View {
    @ObservedObject var contentState: ContentAreaState
    @ObservedObject private var state: PencilHoverOverlayState
    /// Settings des PencilSpiegel22-Pakets (0.0.0.43): Änderungen aus
    /// dem Einstellungsfenster müssen auch eine laufende Oberfläche
    /// sofort neu zeichnen lassen.
    @ObservedObject private var mirrorOptions = MirrorOptions.shared

    init(contentState: ContentAreaState) {
        self.contentState = contentState
        self.state = .shared
    }

    var body: some View {
        // Full-window and unclipped: the reflection must appear over the
        // toolbar and the top bar too, never cut at a layer edge. Pose
        // locations are already in window coordinates (recognizers and
        // touches report there, and this overlay fills the window), so
        // no origin subtraction is applied — subtracting a stale or
        // safe-area-shifted origin was one source of wrong positions.
        GeometryReader { _ in
            ZStack {
                if let pose = state.pose {
                    // Hover and contact poses share the same azimuth
                    // convention; the release fade keeps the orientation.
                    // Rendering: PencilSpiegel22 module (Metal) with the
                    // CPU reflection as fallback (0.0.0.43).
                    PencilMirrorRepresentable(
                        pose: pose,
                        isTouching: state.isTouching,
                        settings: mirrorOptions.settings
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .opacity(state.visibility)
            .animation(.linear(duration: state.fadeDuration), value: state.visibility)
            .allowsHitTesting(false)
            .zIndex(4000)
        }
        .allowsHitTesting(false)
        .zIndex(4000)
    }
}
