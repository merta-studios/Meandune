import SwiftUI
import UIKit

/// Agent4 (0.0.0.36): the app-level tap now feeds ONLY Pencil hover poses.
/// Mini-window dismissal deliberately does NOT run here anymore: five
/// parallel dismissal nets (app tap, window sendEvent, window hitTest,
/// window gesture recognizer, catcher touches) plus SwiftUI gestures and
/// button-action backups fired at different times — that is what made
/// windows close only via the bar and open+close at the same time.
/// The single dismissal-at-touch-begin net is MultiTouchWindow.hitTest.
final class MeanduneApplication: UIApplication {
    override func sendEvent(_ event: UIEvent) {
        if event.type == .hover,
           let window = keyWindow(),
           let touches = event.allTouches {
            for touch in touches where touch.type == .pencil {
                PencilHoverOverlayState.shared.updateHoverTouch(touch, in: window)
            }
        }
        super.sendEvent(event)
    }

    private func keyWindow() -> UIWindow? {
        let scenes = connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.flatMap { $0.windows }.first { $0.isKeyWindow }
            ?? scenes.flatMap { $0.windows }.first
    }
}

@main
final class MeanduneAppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        true
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(
            name: "Default Configuration",
            sessionRole: connectingSceneSession.role
        )
        configuration.delegateClass = MeanduneSceneDelegate.self
        return configuration
    }
}

final class MeanduneSceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var pencilHoverController: PencilHoverController?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = MultiTouchWindow(windowScene: windowScene)
        // UIView's multi-touch default is false. Enable both ends of the
        // hierarchy; MultiTouchWindow also refreshes newly created subviews.
        window.isMultipleTouchEnabled = true
        window.isExclusiveTouch = false
        window.backgroundColor = .clear
        window.isOpaque = false
        let hostingController = UIHostingController(rootView: ContentView())
        hostingController.view.isMultipleTouchEnabled = true
        hostingController.view.isExclusiveTouch = false
        hostingController.view.backgroundColor = .clear
        hostingController.view.isOpaque = false
        window.rootViewController = hostingController
        // Bottom-most full-window catcher for the empty-canvas dead zone
        // (see CanvasCatcherView / MultiTouchWindow.hitTest).
        window.installCanvasCatcher()
        let hoverController = PencilHoverController(state: .shared)
        hoverController.attach(to: window)
        pencilHoverController = hoverController
        self.window = window
        window.makeKeyAndVisible()
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        (window as? MultiTouchWindow)?.resetInput()
        pencilHoverController?.detach()
        pencilHoverController = nil
        PencilHoverOverlayState.shared.reset()
        FloatingWindowManager.shared.dismissImmediately()
        window = nil
    }
}

/// Invisible full-window catcher installed at the BOTTOM of the window
/// hierarchy, below the SwiftUI hosting view. Root cause of the
/// canvas dead zone (fifteen attempts): over empty canvas SwiftUI
/// hit-testing returns nil, so no hit view exists there — touches
/// never reach the canvas gesture and the system does not even
/// GENERATE Pencil hover events (no hit view, no events), which is
/// why every window-level hover recognizer stayed silent off-bar.
/// MultiTouchWindow.hitTest returns this view whenever the normal
/// hit-test finds nothing (or only the window itself), giving empty
/// canvas a real hit view. Where SwiftUI does have a hittable view
/// (buttons, toolbar), that view still wins unchanged.
final class CanvasCatcherView: UIView, UIGestureRecognizerDelegate {
    private let hoverRecognizer = UIHoverGestureRecognizer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        // Alpha must stay above UIKit's 0.01 hit-test cutoff while the
        // clear background still renders nothing.
        alpha = 0.02
        isUserInteractionEnabled = true
        isAccessibilityElement = false
        accessibilityElementsHidden = true
        // Hover recognizer ON the catcher itself: when the catcher is
        // the hit view (empty canvas), recognizers on the hosting view
        // or window are not in its ancestor path for hover delivery —
        // this one is on the hit view, so it always receives the events
        // the system generates for empty-canvas points. Full pose
        // (angles included) comes from the recognizer, exactly like the
        // window/root recognizers in PencilHoverController.
        hoverRecognizer.allowedTouchTypes = [UITouch.TouchType.pencil.rawValue as NSNumber]
        hoverRecognizer.cancelsTouchesInView = false
        hoverRecognizer.delaysTouchesEnded = false
        hoverRecognizer.delegate = self
        hoverRecognizer.addTarget(self, action: #selector(handleHover(_:)))
        addGestureRecognizer(hoverRecognizer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }

    @objc private func handleHover(_ sender: UIHoverGestureRecognizer) {
        let state = PencilHoverOverlayState.shared
        switch sender.state {
        case .began, .changed:
            guard let window, !state.shouldSuppressHover else { return }
            let altitude: CGFloat
            let azimuth: CGFloat
            if #available(iOS 16.4, *) {
                altitude = sender.altitudeAngle
                let vector = sender.azimuthUnitVector(in: window)
                let lengthSquared = vector.dx * vector.dx + vector.dy * vector.dy
                azimuth = (vector.dx.isFinite && vector.dy.isFinite && lengthSquared > 0.000001)
                    ? CGFloat(atan2(Double(vector.dy), Double(vector.dx)))
                    : sender.azimuthAngle(in: window)
            } else {
                altitude = .pi / 3
                azimuth = 0
            }
            let hoverDistance: CGFloat = {
                if #available(iOS 16.1, *) { return sender.zOffset }
                return 0
            }()
            let roll: CGFloat = {
                if #available(iOS 17.5, *) { return sender.rollAngle }
                return 0
            }()
            state.showHover(
                PencilHoverPoseData(
                    location: sender.location(in: window),
                    altitude: altitude,
                    azimuth: azimuth,
                    hoverDistance: hoverDistance,
                    roll: roll
                ),
                millimetersPerPoint: PencilHoverOverlayState.millimetersPerPoint(for: window)
            )
        case .ended, .cancelled, .failed:
            state.swiftUILocationEnded()
        default:
            break
        }
    }

}

/// Routes every touch to UIKit and keeps an independent observation session
/// for each control contact. In particular, an ended touch outside the window
/// must still be able to finish the session that began inside it.
final class MultiTouchWindow: UIWindow {
    private let knownTouches = NSHashTable<UITouch>(
        options: [.strongMemory, .objectPointerPersonality]
    )

    /// Bottom-most catcher (see CanvasCatcherView). Installed lazily so
    /// it always lands below the SwiftUI hosting view in subview order.
    private(set) lazy var canvasCatcher: CanvasCatcherView = {
        let view = CanvasCatcherView(frame: bounds)
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        insertSubview(view, at: 0)
        return view
    }()

    func installCanvasCatcher() {
        canvasCatcher.frame = bounds
    }

    private final class TargetSession {
        var target: ToolbarInteractionTarget?

        init(target: ToolbarInteractionTarget? = nil) {
            self.target = target
        }
    }

    private var targetSessions: [ObjectIdentifier: TargetSession] = [:]

    private func enableMultiTouchRecursively(in view: UIView) {
        view.isMultipleTouchEnabled = true
        view.isExclusiveTouch = false
        for subview in view.subviews {
            enableMultiTouchRecursively(in: subview)
        }
    }

    private func belongsToWindow(_ touch: UITouch) -> Bool {
        if touch.window === self { return true }
        // The session is the authoritative cleanup route even if UIKit has
        // already cleared the touch's window or view pointers.
        if targetSessions[ObjectIdentifier(touch)] != nil { return true }
        if knownTouches.contains(touch),
           touch.phase == .ended || touch.phase == .cancelled {
            // A known contact must be finished even if UIKit has since moved
            // its window pointer to another window.
            return true
        }
        if let view = touch.view {
            var candidate: UIView? = view
            while let current = candidate {
                if current === self { return true }
                candidate = current.superview
            }
        }
        guard touch.window == nil else { return false }
        if knownTouches.contains(touch) { return true }
        // During the first event UIKit can leave both window and view unset.
        // The location fallback covers that case without rejecting the touch.
        return bounds.contains(touch.location(in: self))
    }

    private func remember(_ touches: Set<UITouch>) {
        for touch in touches where belongsToWindow(touch) {
            knownTouches.add(touch)
        }
    }

    private func touchesForEvent(
        _ event: UIEvent,
        allTouches: Set<UITouch>
    ) -> Set<UITouch> {
        // The responder-based set is authoritative for normal delivery. Add
        // tracked touches as a fallback for an ended touch whose view/window
        // pointer has already been cleared.
        var result = Set(
            (event.touches(for: self) ?? []).filter { belongsToWindow($0) }
        )
        for touch in allTouches where belongsToWindow(touch) {
            result.insert(touch)
        }
        return result
    }

    private func clearTargetSessions() {
        for session in targetSessions.values {
            session.target?.end()
            session.target = nil
        }
        targetSessions.removeAll()
    }

    private func endTargetSession(for touch: UITouch) {
        guard let session = targetSessions.removeValue(forKey: ObjectIdentifier(touch)) else {
            return
        }
        guard let target = session.target else { return }
        let cancelled = touch.phase == .cancelled
        let feedbackView = target.feedbackView ?? touch.view
        if cancelled || feedbackView == nil {
            // Cancellation and an already-detached probe have no meaningful
            // release location, so they must not emit a synthetic haptic.
            target.end(touch: touch)
        } else {
            let location = touch.location(in: feedbackView)
            target.end(view: feedbackView, location: location, touch: touch)
        }
        session.target = nil
    }

    private func finishEndedTouches(_ touches: Set<UITouch>) {
        for touch in touches where touch.phase == .ended || touch.phase == .cancelled {
            endTargetSession(for: touch)
            knownTouches.remove(touch)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        enableMultiTouchRecursively(in: self)
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        // SwiftUI can add controls after the initial layout. Refresh the
        // hierarchy before hit testing so a newly appeared control also accepts
        // a second contact instead of reverting to UIView's default.
        enableMultiTouchRecursively(in: self)
        if let touches = event?.allTouches {
            remember(touches)
        }
        // THE single mini-window dismissal net (Agent4, 0.0.0.36):
        // window hitTest runs for every touch before any dispatch — and
        // therefore strictly before any Button action (those run on
        // touch-up). A touch that opens a window can never be closed by
        // this net (configuration is still nil at its began), which makes
        // the .34 open+close-simultaneously bug impossible by
        // construction. It also fires for points over empty canvas and
        // over the bare top bar, where no SwiftUI view is hittable.
        // The touch identity is used (not just the point) so the
        // close-button deferral can finish on that touch's end net in
        // sendEvent below.
        if event?.type == .touches, let touches = event?.allTouches {
            for touch in touches where touch.phase == .began {
                FloatingWindowManager.shared.touchBegan(touch, at: point, in: self)
            }
        }
        // Pencil hover feed directly at the hit-test entry point: the
        // system hit-tests hover events through here too, so the pose
        // updates even if a recognizer chain happens to be starved.
        if event?.type == .hover, let touches = event?.allTouches {
            for touch in touches where touch.type == .pencil {
                PencilHoverOverlayState.shared.updateHoverTouch(touch, in: self)
            }
        }
        let hit = super.hitTest(point, with: event)
        // Empty canvas ONLY: SwiftUI found no hittable view at all, so
        // the result is nil (or the window itself). Returning the
        // catcher then gives empty canvas a real hit view for touches
        // and Pencil hover events.
        //
        // WARNING / .36 regression (Agent4, fixed in .37): do NOT add
        // `hit === rootViewController?.view` here. SwiftUI Buttons and
        // gestures are dispatched through the hosting view ITSELF —
        // for a working SwiftUI control the hit result IS the hosting
        // view. My .36 "also return the catcher when the hosting view
        // itself hits" assumption (controls are always platform
        // subviews) was wrong: it stole every SwiftUI button/drag
        // touch onto the inert catcher, and on device NO button
        // reacted anymore. The hosting view must keep its hits; the
        // dismissal net above already fired point-based before this
        // return, and hover over hosting hits is covered by the
        // window/root hover recognizers plus the hitTest hover feed.
        if (hit == nil || hit === self), bounds.contains(point) {
            return canvasCatcher
        }
        return hit
    }

    override func sendEvent(_ event: UIEvent) {
        enableMultiTouchRecursively(in: self)
        // Pencil hover events (regionEntered/regionMoved/regionExited) also
        // arrive here when the window is hit-tested successfully; the
        // app-level tap above covers the areas where it is not.
        if event.type == .hover, let hoverTouches = event.allTouches {
            for touch in hoverTouches where touch.type == .pencil {
                PencilHoverOverlayState.shared.updateHoverTouch(touch, in: self)
            }
        }
        guard event.type == .touches, let allTouches = event.allTouches else {
            super.sendEvent(event)
            return
        }

        remember(allTouches)
        let touches = touchesForEvent(event, allTouches: allTouches)
        let beganTouches = touches.filter { $0.phase == .began }

        // Feed Pencil samples before SwiftUI receives the event. Each touch is
        // handled independently; no event is discarded because another input
        // is active or because touches have different types.
        for touch in touches where touch.type == .pencil {
            PencilHoverOverlayState.shared.updateTouch(touch, in: self)
        }
        if beganTouches.contains(where: { $0.type != .pencil }) {
            // A finger contact replaces a hover-only reflection, while an
            // active Pencil contact remains visible through hideHover().
            PencilHoverOverlayState.shared.hideHover()
        }

        // NOTE: no began-dismissal here — MultiTouchWindow.hitTest above
        // is the single began net (see there). The ended/cancelled loops
        // below remain solely for the close-button deferral (X closes on
        // input END, never on input BEGIN) and run before super.sendEvent,
        // i.e. before the X button's own action.
        for touch in beganTouches {
            activateTargetIfNeeded(for: touch)
        }
        for touch in touches where touch.phase == .moved {
            cancelTargetIfNeeded(for: touch)
        }

        // End only the matching contact before SwiftUI's Button action runs.
        // Another contact on the same target remains active.
        for touch in touches where touch.phase == .ended || touch.phase == .cancelled {
            endTargetSession(for: touch)
        }

        // Reliability net for mini-window dismissal: releasing any press
        // that ends outside the mini-window (and off its own anchor
        // button) closes it, even if the began routing above missed it.
        // Uses every touch of the event, not the window-filtered subset.
        for touch in allTouches where touch.phase == .ended {
            FloatingWindowManager.shared.touchEnded(
                touch, at: touch.location(in: self), in: self
            )
        }
        for touch in allTouches where touch.phase == .cancelled {
            FloatingWindowManager.shared.touchCancelled(touch)
        }
        super.sendEvent(event)
        finishEndedTouches(touches)
    }

    private func activateTargetIfNeeded(for touch: UITouch) {
        let key = ObjectIdentifier(touch)
        // A UITouch delivers .began once. Keeping one session per identifier
        // also prevents a duplicate began event from playing feedback twice.
        guard targetSessions[key] == nil else { return }

        let point = touch.location(in: self)
        // Mini-window dismissal for this touch already ran in sendEvent's
        // began loop (touchBegan records outside/close-button touches), so
        // nothing is dismissed here — in particular a press on the mini
        // window's own close button must survive until touch-up.
        let insideFloatingWindow = FloatingWindowManager.shared.contains(point, in: self)
        guard let target = ToolbarInteractionRegistry.shared.target(
            at: point,
            in: self,
            floatingWindow: insideFloatingWindow
        ) else { return }

        let feedbackView = target.feedbackView ?? touch.view ?? self
        let location = touch.location(in: feedbackView)
        if target.begin(
            view: feedbackView,
            location: location,
            inputType: touch.type,
            touch: touch
        ) {
            targetSessions[key] = TargetSession(target: target)
        }
    }

    private func cancelTargetIfNeeded(for touch: UITouch) {
        guard let session = targetSessions[ObjectIdentifier(touch)],
              let target = session.target,
              target.cancelsOnMove else { return }
        target.refreshFrame(in: self)
        if !target.frame.contains(touch.location(in: self)) {
            target.end(touch: touch)
            session.target = nil
        }
    }

    override func touchesEstimatedPropertiesUpdated(_ touches: Set<UITouch>) {
        remember(touches)
        for touch in touches where belongsToWindow(touch) && touch.type == .pencil {
            PencilHoverOverlayState.shared.updateEstimatedProperties(touch, in: self)
        }
        super.touchesEstimatedPropertiesUpdated(touches)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            resetInput()
        } else {
            enableMultiTouchRecursively(in: self)
        }
    }

    func resetInput() {
        clearTargetSessions()
        knownTouches.removeAllObjects()
        PencilHoverOverlayState.shared.reset()
    }
}
