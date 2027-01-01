import SwiftUI
import UIKit

/// Agent4 (0.0.0.36): the app-level tap now feeds ONLY Pencil hover poses.
/// Mini-window dismissal deliberately does NOT run here anymore: five
/// parallel dismissal nets (app tap, window sendEvent, window hitTest,
/// window gesture recognizer, catcher touches) plus SwiftUI gestures and
/// button-action backups fired at different times — that is what made
/// windows close only via the bar and open+close at the same time.
/// The single dismissal-at-touch-begin net is MultiTouchWindow.sendEvent.
final class MeanduneApplication: UIApplication {
    override func sendEvent(_ event: UIEvent) {
        // Mini-window dismissal net #1 (Agent4, 0.0.0.40): UIApplication
        // sees EVERY touch event before any hit-testing or dispatch.
        // touchBegan is idempotent per touch (outside -> dismiss once,
        // close-button -> defer, inside -> no-op; beginDismissal is
        // guarded by isDismissing), so firing it here AND in the window
        // sendEvent AND in the canvas hit view's touchesBegan is safe —
        // and after 0.0.0.38/.39 still failing on empty canvas, delivery
        // redundancy at guaranteed points replaces delivery theory.
        if event.type == .touches, let touches = event.allTouches {
            for touch in touches where touch.phase == .began {
                let window = touch.window ?? keyWindow()
                if let window {
                    FloatingWindowManager.shared.touchBegan(
                        touch, at: touch.location(in: window), in: window
                    )
                }
            }
            // End-net twin (0.0.0.41): releases outside the bubble also
            // close at app level — point-based inside touchEnded.
            for touch in touches where touch.phase == .ended {
                let window = touch.window ?? keyWindow()
                if let window {
                    FloatingWindowManager.shared.touchEnded(
                        touch, at: touch.location(in: window), in: window
                    )
                }
            }
        }
        if event.type == .hover, let window = keyWindow() {
            // allTouches is the documented hover-touch carrier; the
            // touches(for:) fallback covers builds that leave it empty
            // for hover events. Either way this feed is hit-test
            // independent (UIApplication sees every event first).
            let touches = event.allTouches ?? event.touches(for: window) ?? []
            for touch in touches where touch.type == .pencil {
                PencilHoverOverlayState.shared.updateHoverTouch(touch, in: window)
            }
        }
        super.sendEvent(event)
    }

    // Responder-chain end (0.0.0.45): touches no view handled reach the
    // application object last. Forward began/ended to the same
    // idempotent manager methods — another guaranteed delivery point
    // for canvas taps that views may have consumed silently.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        if let window = keyWindow() {
            for touch in touches {
                FloatingWindowManager.shared.touchBegan(
                    touch, at: touch.location(in: window), in: window
                )
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event)
        if let window = keyWindow() {
            for touch in touches {
                FloatingWindowManager.shared.touchEnded(
                    touch, at: touch.location(in: window), in: window
                )
            }
        }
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
    private var miniWindowDismissalController: MiniWindowDismissalTouchController?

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
        // Topmost full-window interaction view for the empty-canvas dead
        // zone (see CanvasInteractionView).
        window.installCanvasInteractionView()
        let hoverController = PencilHoverController(state: .shared)
        hoverController.attach(to: window)
        pencilHoverController = hoverController
        // Passive touch recognizers on the same attach points as the
        // hover recognizers (window + root view) — the delivery system
        // that demonstrably reaches every point of the window
        // (0.0.0.44, owner's hint: reuse the shadow's system).
        let dismissalController = MiniWindowDismissalTouchController()
        dismissalController.attach(to: window)
        miniWindowDismissalController = dismissalController
        self.window = window
        window.makeKeyAndVisible()
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        (window as? MultiTouchWindow)?.resetInput()
        pencilHoverController?.detach()
        pencilHoverController = nil
        miniWindowDismissalController?.detach()
        miniWindowDismissalController = nil
        PencilHoverOverlayState.shared.reset()
        FloatingWindowManager.shared.dismissImmediately()
        window = nil
    }
}

/// Full-window UIKit view installed as the TOPMOST subview of the
/// window — the one interaction entry point that cannot starve.
///
/// Why this shape (Agent4, 0.0.0.38; fifteen Agent3 attempts plus my
/// .36/.37 passes all failed on the same geometry):
/// - Over the bar, the hit view is a real UIKit platform view (the
///   toolbar ScrollView), so UIKit recognizers fire and everything
///   worked there.
/// - On empty canvas, the hit view is the SwiftUI hosting view
///   ITSELF (the full-window clear rectangle is hittable). UIKit
///   gesture recognizers do not receive events dispatched through
///   the hosting view's SwiftUI forwarding, and a catcher installed
///   BELOW the hosting view is never reached at all — hence: Pencil
///   hover existed only on the bar, and canvas touches never
///   reached any canvas-level handler.
/// - Returning this view for hosting-self hits indiscriminately
///   (my .36 attempt) steals every SwiftUI button, because buttons
///   are also hosting-self hits.
///
/// So this view is reached FIRST in every window hit-test traversal
/// (it is topmost) and decides per point:
/// - Nets first, point-based: touch-begin dismissal and the Pencil
///   hover feed fire here for every event, before any dispatch.
/// - Inside the bubble frame, on a real platform subview below
///   (scroll view), or on any registered control frame (buttons,
///   gripper, top bar, close button, eraser circles): return nil —
///   the touch passes through to the hosting view untouched.
/// - Everywhere else (empty canvas): return self. This view becomes
///   the touch/hover target, so its own UIHoverGestureRecognizer
///   receives Pencil hover by normal UIKit delivery to the hit view.
final class CanvasInteractionView: UIView, UIGestureRecognizerDelegate {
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

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard bounds.contains(point), let window else { return nil }
        // Swallow the exact touches that already closed the mini-window
        // from outside (Agent4, 0.0.0.42): they must land HERE as no-ops
        // instead of reaching the toolbar button underneath. Without
        // this, a tap on any already-selected button with a floating
        // title reopened/switched the window from its release action
        // and the mini-window read as "does not close on free area".
        // Identity-based, so opening taps (begun while no window was
        // open) and inside-bubble/X touches pass through untouched.
        if event?.type == .touches,
           let eventTouches = event?.allTouches,
           eventTouches.contains(where: { FloatingWindowManager.shared.isSwallowedTouch($0) }) {
            return self
        }
        // Dismissal feed (0.0.0.44): this hitTest is consulted for every
        // touch point decision before any pass-through — the same
        // delivery point whose hover feed (0.0.0.42) made the Pencil
        // shadow appear everywhere. The sendEvent nets above should
        // already have fired for this touch; feeding the SAME
        // idempotent touchBegan here closes the gap on points where
        // they demonstrably did not (free canvas), without touching
        // the swallow/classification logic below. X-button deferral
        // and inside-bubble no-op stay inside touchBegan.
        if event?.type == .touches,
           let touchEventTouches = event?.allTouches ?? event?.touches(for: window) {
            for touch in touchEventTouches where touch.phase == .began {
                // `point` is this hitTest's guaranteed window-space
                // location for the event (this view fills the window);
                // do not rely on touch.location pre-association.
                FloatingWindowManager.shared.touchBegan(
                    touch, at: convert(point, to: window), in: window
                )
            }
            // Re-check the swallow AFTER the feed (0.0.0.45): a touch
            // that just dismissed must land HERE as a no-op, never pass
            // through to the platform view/button underneath it.
            if touchEventTouches.contains(where: { FloatingWindowManager.shared.isSwallowedTouch($0) }) {
                return self
            }
        }
        // Hover feed (0.0.0.42): this hitTest runs for EVERY hover point
        // decision before any pass-through, so feeding the pose here
        // guarantees canvas hover reaches the overlay even where every
        // recognizer is starved by hit-view routing. Same touch values
        // the recognizers would report; the state deadband/smoothing
        // absorbs the duplication.
        if event?.type == .hover {
            let hoverTouches = event?.allTouches ?? event?.touches(for: window) ?? []
            for touch in hoverTouches where touch.type == .pencil {
                PencilHoverOverlayState.shared.updateHoverTouch(touch, in: window)
            }
        }
        // NOTE (Agent4, 0.0.0.39): NO dismissal/hover nets here anymore.
        // They lived here in 0.0.0.38, but this view's hitTest is only
        // consulted when this view is actually reached in the traversal
        // — on empty canvas that apparently was not reliable (canvas
        // taps/hover stayed dead while bar input worked). Both nets
        // moved to delivery paths that cannot starve:
        // - dismissal: MultiTouchWindow.sendEvent (began net below),
        //   which receives every touch event before dispatch.
        // - hover feed: MeanduneApplication.sendEvent (above).
        // This view's remaining jobs: pass-through classification here,
        // and its own hover recognizer as the canvas hover source.
        // Bubble content below owns its touches/hover:
        if let bubble = FloatingWindowManager.shared.currentBubbleFrame,
           bubble.contains(point) {
            return nil
        }
        // A real platform subview below (e.g. the toolbar ScrollView)
        // owns its TOUCHES. For HOVER events this check is skipped
        // (Agent4, 0.0.0.40): on empty canvas the hosting view's
        // internal hit result can be a platform subview, and passing
        // hover through to it starved this view's own hover recognizer
        // — the canvas-hover death in every version. Hover pass-through
        // is decided by bubble + registered frames only (below), so
        // bar hover still reaches the scroll view's recognizers
        // (registered buttons) while canvas hover lands here.
        if event?.type != .hover, let hostingView = window.rootViewController?.view {
            let below = hostingView.hitTest(
                hostingView.convert(point, from: window),
                with: event
            )
            if let below, below !== hostingView {
                return nil
            }
        }
        // SwiftUI controls dispatched through the hosting view itself
        // (buttons, gripper drag, top bar): pass through when the
        // point is on a registered control frame.
        if ToolbarInteractionRegistry.shared.containsAnyFrame(at: point, in: window) {
            return nil
        }
        // Empty canvas: this view is the target. Its hover recognizer
        // receives Pencil hover by normal delivery to the hit view,
        // and touches land here as no-ops (dismissal already fired).
        return self
    }

    /// Dismissal net #3 (Agent4, 0.0.0.40): this view is the actual hit
    /// view on empty canvas (hitTest returns self there), so its
    /// touchesBegan is the most fundamental delivery point of all.
    /// Idempotent via touchBegan (see MeanduneApplication.sendEvent).
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        guard let window else { return }
        for touch in touches {
            FloatingWindowManager.shared.touchBegan(
                touch, at: touch.location(in: window), in: window
            )
        }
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
            state.showRecognizerHover(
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
            // No immediate hide: other sources (app feed, controller
            // recognizers) may still be live. The state hides only when
            // every source has been idle for a grace period.
            state.scheduleHideIfIdle()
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

    /// Topmost interaction view (see CanvasInteractionView). Installed
    /// lazily and added LAST, so it sits above the SwiftUI hosting view
    /// and is reached first in every hit-test traversal. It passes
    /// touches through to controls below (see its hitTest), so being
    /// topmost does not steal any control's input.
    private(set) lazy var canvasInteractionView: CanvasInteractionView = {
        let view = CanvasInteractionView(frame: bounds)
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(view)
        return view
    }()

    private var canvasInteractionViewInstalled = false
    private var lastCanvasSize: CGSize = .zero

    func installCanvasInteractionView() {
        canvasInteractionViewInstalled = true
        canvasInteractionView.frame = bounds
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
        if canvasInteractionViewInstalled {
            // 0.0.0.39: the interaction view MUST stay the topmost
            // subview. Install order in the scene delegate is not a
            // guarantee (the hosting view can land above it during the
            // first layout), and a buried interaction view receives no
            // canvas touches/hover at all — the exact 0.0.0.38 failure.
            canvasInteractionView.frame = bounds
            if canvasInteractionView.superview === self,
               subviews.last !== canvasInteractionView {
                bringSubviewToFront(canvasInteractionView)
            }
        }
        // App/window size change closes the mini-window (anchor geometry
        // would silently break): any real bounds-size change dismisses.
        let size = bounds.size
        if size.width > 0, size.height > 0 {
            if lastCanvasSize.width > 0, lastCanvasSize.height > 0,
               abs(size.width - lastCanvasSize.width) > 0.5
                || abs(size.height - lastCanvasSize.height) > 0.5 {
                // Size change closes with the normal reverse animation
                // (0.0.0.43: instant hiding read as a new bug).
                FloatingWindowManager.shared.dismiss()
            }
            lastCanvasSize = size
        }
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        // The catcher must be topmost when hit-tested, not only after
        // layout — a SwiftUI-inserted sibling above it starves canvas
        // hover/touch feeds intermittently (0.0.0.48).
        if canvasInteractionViewInstalled, subviews.last !== canvasInteractionView {
            bringSubviewToFront(canvasInteractionView)
        }
        // SwiftUI can add controls after the initial layout. Refresh the
        // hierarchy before hit testing so a newly appeared control also accepts
        // a second contact instead of reverting to UIView's default.
        enableMultiTouchRecursively(in: self)
        if let touches = event?.allTouches {
            remember(touches)
        }
        // Hover feed (Agent4, 0.0.0.42): window hitTest is consulted for
        // every hover event before subview routing, so this feed cannot
        // starve on empty canvas the way descendant/root recognizers
        // do (CanvasInteractionView is a SIBLING of the hosting view,
        // outside the root recognizer's subtree). Duplicates of the
        // application feed/recognizers carry identical values.
        if event?.type == .hover {
            let hoverTouches = event?.allTouches ?? event?.touches(for: self) ?? []
            for touch in hoverTouches where touch.type == .pencil {
                PencilHoverOverlayState.shared.updateHoverTouch(touch, in: self)
            }
        }
        // Dismissal feed (0.0.0.44): window hitTest runs before any
        // subview routing for every touch point. Same idempotent
        // touchBegan as the sendEvent nets — delivery redundancy at a
        // second guaranteed point, mirroring the hover feed above.
        if event?.type == .touches,
           let hitTouches = event?.allTouches ?? event?.touches(for: self) {
            for touch in hitTouches where touch.phase == .began {
                // The hitTest `point` argument IS the guaranteed
                // window-space location of this touch (0.0.0.45).
                FloatingWindowManager.shared.touchBegan(
                    touch, at: point, in: self
                )
            }
        }
        // NOTE: no dismissal/hover nets and no catcher fallback here
        // (Agent4, 0.0.0.39). The single began-dismissal net lives in
        // sendEvent below (every touch event, before dispatch,
        // hit-test-independent); the hover-touch feed lives in
        // MeanduneApplication.sendEvent. Window hitTest only refreshes
        // multi-touch state and remembers touches.
        return super.hitTest(point, with: event)
    }

    override func sendEvent(_ event: UIEvent) {
        enableMultiTouchRecursively(in: self)
        // Hover feed deliberately NOT here: MeanduneApplication.sendEvent
        // is the single hover-touch feed (hit-test independent). A
        // second feed here only produced duplicate poses. Hover
        // RECOGNIZERS (this window via PencilHoverController, and the
        // topmost CanvasInteractionView) remain pose sources alongside
        // it, all funnelling into the same state.
        let allTouches = event.type == .touches
            ? (event.allTouches ?? event.touches(for: self))
            : nil
        guard let allTouches else {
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

        // THE single mini-window began-dismissal net (Agent4, 0.0.0.39):
        // sendEvent receives every touch event of this window before
        // dispatch to views/SwiftUI, independent of hit-testing and
        // subview order — the two things that silently starved every
        // previous net placement on empty canvas. Point-based per touch:
        // outside (incl. empty canvas) dismisses at touch-begin, the
        // close button defers to its release (handled inside touchBegan),
        // inside the bubble is a no-op. The ended/cancelled loops below
        // remain solely for that X-button deferral and run before
        // super.sendEvent, i.e. before the X button's own action.
        // Iterate the UNFILTERED touch set like the ended net below:
        // beganTouches passes touchesForEvent's belongsToWindow filter,
        // which is a session-cleanup concern, not a dismissal concern —
        // a canvas touch the filter drops must still close the window
        // (0.0.0.46).
        for touch in allTouches where touch.phase == .began {
            FloatingWindowManager.shared.touchBegan(
                touch, at: touch.location(in: self), in: self
            )
        }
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

    /// Responder-chain forwarding (0.0.0.45): touches that reach the
    /// window unconsumed still dismiss at touch-down here.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        for touch in touches {
            FloatingWindowManager.shared.touchBegan(
                touch, at: touch.location(in: self), in: self
            )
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

// MARK: - Mini-window outside-touch recognizers (0.0.0.44)

/// Passive gesture recognizer that only OBSERVES touches: it never
/// transitions state, never cancels/delays touches, and forwards every
/// touch-down/-up in its view's subtree to the floating-window manager.
/// Attached to the window and the root view — exactly the attach points
/// of the Pencil hover recognizers whose poses demonstrably arrive at
/// every point of the window (the shadow appears everywhere), unlike
/// the sendEvent nets whose canvas delivery kept failing.
final class MiniWindowOutsideTouchRecognizer: UIGestureRecognizer {
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        forward(touches, phase: .began)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesMoved(touches, with: event)
        // Movement never dismisses (only begin/end do), but the manager
        // keeps no move state — nothing to forward.
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesEnded(touches, with: event)
        forward(touches, phase: .ended)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesCancelled(touches, with: event)
        forward(touches, phase: .cancelled)
    }

    private func forward(_ touches: Set<UITouch>, phase: UITouch.Phase) {
        guard let ownerView = view,
              let window = (ownerView as? UIWindow) ?? ownerView.window else { return }
        for touch in touches {
            switch phase {
            case .began:
                FloatingWindowManager.shared.touchBegan(
                    touch, at: touch.location(in: window), in: window
                )
            case .ended:
                FloatingWindowManager.shared.touchEnded(
                    touch, at: touch.location(in: window), in: window
                )
            case .cancelled:
                FloatingWindowManager.shared.touchCancelled(touch)
            default:
                break
            }
        }
    }
}

/// Owns the two passive dismissal recognizers (window + root view),
/// mirroring PencilHoverController's attach pattern.
final class MiniWindowDismissalTouchController: NSObject, UIGestureRecognizerDelegate {
    private let windowRecognizer = MiniWindowOutsideTouchRecognizer()
    private let rootRecognizer = MiniWindowOutsideTouchRecognizer()
    private weak var attachedWindow: UIWindow?
    private weak var attachedRootView: UIView?

    override init() {
        super.init()
        for recognizer in [windowRecognizer, rootRecognizer] {
            recognizer.cancelsTouchesInView = false
            recognizer.delaysTouchesBegan = false
            recognizer.delaysTouchesEnded = false
            recognizer.allowedTouchTypes = [
                UITouch.TouchType.direct.rawValue as NSNumber,
                UITouch.TouchType.pencil.rawValue as NSNumber
            ]
            recognizer.delegate = self
        }
    }

    func attach(to window: UIWindow) {
        detach()
        window.addGestureRecognizer(windowRecognizer)
        attachedWindow = window
        if let rootView = window.rootViewController?.view, rootView !== window {
            rootView.addGestureRecognizer(rootRecognizer)
            attachedRootView = rootView
        }
    }

    func detach() {
        attachedWindow?.removeGestureRecognizer(windowRecognizer)
        attachedRootView?.removeGestureRecognizer(rootRecognizer)
        attachedWindow = nil
        attachedRootView = nil
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }
}
