import SwiftUI
import UIKit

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
        let window = SingleInputWindow(windowScene: windowScene)
        // The custom gate remains authoritative for simultaneous touches; this
        // also tells UIKit not to deliver a multi-touch sequence to the root UI.
        window.isMultipleTouchEnabled = false
        window.rootViewController = UIHostingController(rootView: ContentView())
        let hoverController = PencilHoverController(state: .shared)
        hoverController.attach(to: window)
        pencilHoverController = hoverController
        self.window = window
        window.makeKeyAndVisible()
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        (window as? SingleInputWindow)?.resetInput()
        pencilHoverController?.detach()
        pencilHoverController = nil
        FloatingWindowManager.shared.dismiss()
        window = nil
    }
}

// One gate is shared by all windows. The first touch owns the input sequence.
// Additional touches stay blocked through their ended event, so they cannot
// activate a Button on release or become active merely because another touch
// was lifted while they were still down.
final class SingleInputGate {
    static let shared = SingleInputGate()

    private var activeTouch: UITouch?
    private var activeTouchType: UITouch.TouchType?
    private let blockedTouches = NSHashTable<UITouch>(options: .strongMemory)

    private init() {}

    func admit(_ touch: UITouch) -> Bool {
        guard touch.phase == .began else { return isAdmitted(touch) }
        if activeTouch === touch { return true }
        if blockedTouches.contains(touch) { return false }
        // Make the no Pencil/finger mixing rule explicit in addition to the
        // one-active-touch rule below. A second type can never take ownership.
        if let activeTouchType, touch.type != activeTouchType {
            blockedTouches.add(touch)
            return false
        }
        // Do not reconcile here. A touch which has ended but has not yet been
        // delivered still belongs to the current event and must not be replaced
        // by another began touch in that same event.
        if activeTouch != nil || hasUnresolvedBlockedTouch {
            blockedTouches.add(touch)
            return false
        }
        activeTouch = touch
        activeTouchType = touch.type
        return true
    }

    func isAdmitted(_ touch: UITouch) -> Bool {
        guard !blockedTouches.contains(touch) else { return false }
        return activeTouch === touch
    }

    func isBlocked(_ touch: UITouch) -> Bool {
        blockedTouches.contains(touch)
    }

    // Reject an ambiguous additional touch as well. It remains blocked through
    // its ended event and cannot activate a Button when it is lifted.
    func reject(_ touch: UITouch) {
        if activeTouch === touch {
            activeTouch = nil
            activeTouchType = nil
        }
        blockedTouches.add(touch)
    }

    // Called only after UIKit has had a chance to deliver the event. In
    // particular, an active Button action runs before its pressed state ends.
    func finish(_ touch: UITouch) {
        if activeTouch === touch {
            activeTouch = nil
            activeTouchType = nil
        }
        blockedTouches.remove(touch)
    }

    func release(_ touches: [UITouch]) {
        for touch in touches {
            if activeTouch === touch {
                activeTouch = nil
                activeTouchType = nil
            }
            blockedTouches.remove(touch)
        }
    }

    func reset() {
        activeTouch = nil
        activeTouchType = nil
        blockedTouches.removeAllObjects()
    }

    private var hasUnresolvedBlockedTouch: Bool {
        !blockedTouches.allObjects.isEmpty
    }
}

// UIKit delivers touches through the window, including touches on empty areas.
// hitTest binds each began touch to a view (or to nil when it is rejected).
// Consequently, sending the original event to super does not re-route a
// blocked touch to another button: UIKit uses the view bound for that touch.
// The window also observes began touches before ScrollView/Button gestures so
// toolbar feedback is immediate even when those gestures delay their own
// recognizer callbacks.
final class SingleInputWindow: UIWindow {
    private let knownTouches = NSHashTable<UITouch>(options: .strongMemory)

    private weak var activeTargetTouch: UITouch?
    private var activeTarget: ToolbarInteractionTarget?
    private var didAttemptTarget = false

    private func belongsToWindow(_ touch: UITouch) -> Bool {
        if touch.window === self { return true }
        // A touch explicitly assigned to another window must never be routed
        // through this window, even if the shared gate already tracks it.
        guard touch.window == nil else { return false }
        if knownTouches.contains(touch) { return true }
        guard touch.phase == .began else { return false }
        // A newly began touch can have a nil window until hit-testing has run.
        // Only accept that fallback inside this window; touches belonging to
        // another scene must not consume this window's input gate.
        return bounds.contains(touch.location(in: self))
    }

    private func remember(_ touches: Set<UITouch>) {
        for touch in touches where belongsToWindow(touch) {
            knownTouches.add(touch)
        }
    }

    private func isNear(_ touch: UITouch, _ point: CGPoint) -> Bool {
        let location = touch.location(in: self)
        return abs(location.x - point.x) <= 4
            && abs(location.y - point.y) <= 4
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard event?.type == .touches, let touches = event?.allTouches else {
            return super.hitTest(point, with: event)
        }
        remember(touches)

        // Admit every began touch in the event once. UIKit can call hitTest once
        // per touch, and admitting the same touch again is harmless. This also
        // covers an event containing two began touches at different locations.
        let beganTouches = touches.filter {
            $0.phase == .began && belongsToWindow($0)
        }
        for touch in beganTouches {
            _ = SingleInputGate.shared.admit(touch)
        }

        let nearbyBeganTouches = beganTouches.filter { isNear($0, point) }
        if nearbyBeganTouches.count > 1 {
            // Two touches at the same point cannot be routed unambiguously.
            // Reject all of them rather than allowing two inputs to share a view.
            for touch in nearbyBeganTouches {
                SingleInputGate.shared.reject(touch)
            }
            return nil
        }

        if let touch = nearbyBeganTouches.first {
            guard SingleInputGate.shared.admit(touch) else { return nil }
            knownTouches.add(touch)
        } else {
            // This fallback is mainly for a moved/ended event delivered through
            // a custom hit-test path. A blocked touch must not reach a view or
            // a window-level recognizer merely because another touch is active.
            let nearbyBlockedTouch = touches.contains {
                belongsToWindow($0)
                    && SingleInputGate.shared.isBlocked($0)
                    && $0.phase != .stationary
                    && isNear($0, point)
            }
            if nearbyBlockedTouch { return nil }
        }

        return super.hitTest(point, with: event)
    }

    override func sendEvent(_ event: UIEvent) {
        guard event.type == .touches, let allTouches = event.allTouches else {
            super.sendEvent(event)
            return
        }
        remember(allTouches)
        let touches = allTouches.filter { belongsToWindow($0) }

        // Fallback for a began touch whose hit-test pass was not available.
        // admit is idempotent for touches already admitted by hitTest.
        for touch in touches where touch.phase == .began {
            _ = SingleInputGate.shared.admit(touch)
        }

        // Dismiss an open mini-window on the began event, not on release and
        // not with a hide animation. This path is shared by finger and Pencil.
        for touch in touches where touch.phase == .began
            && SingleInputGate.shared.isAdmitted(touch) {
            _ = FloatingWindowManager.shared.handleTouch(
                at: touch.location(in: self),
                in: self
            )
        }

        // Observe the actual began event before super.sendEvent. This is the
        // early visual/haptic path; it does not consume the touch or replace
        // Button's release action.
        for touch in touches where touch.phase == .began
            && SingleInputGate.shared.isAdmitted(touch)
            && activeTargetTouch !== touch {
            activeTargetTouch = touch
            didAttemptTarget = false
            activateTargetIfNeeded(for: touch)
        }

        for touch in touches where touch.phase == .moved {
            cancelActiveTargetIfNeeded(for: touch)
        }

        // Always use UIKit's normal per-touch routing. Filtering the whole event
        // because one touch is blocked would also discard the legitimate active
        // touch when both are present in the same UIEvent.
        super.sendEvent(event)

        for touch in touches where touch.phase == .ended || touch.phase == .cancelled {
            if activeTargetTouch === touch {
                // Selection changes in Button's action have already been
                // applied. Ending the transient press now lets the new selected
                // highlight remain blue at the target instead of flashing gray.
                activeTarget?.end()
                activeTarget = nil
                activeTargetTouch = nil
                didAttemptTarget = false
            }
            knownTouches.remove(touch)
            SingleInputGate.shared.finish(touch)
        }
    }

    private func activateTargetIfNeeded(for touch: UITouch) {
        guard !didAttemptTarget else { return }
        didAttemptTarget = true

        let point = touch.location(in: self)
        // A tap inside the mini-window must not fall through to a toolbar
        // button underneath it. Outside taps have already dismissed it above.
        guard !FloatingWindowManager.shared.contains(point, in: self) else { return }
        guard let target = ToolbarInteractionRegistry.shared.target(
            at: point,
            in: self
        ) else { return }
        activeTarget = target

        // Prefer the view UIKit actually hit. The button-sized probe is a
        // stable fallback when SwiftUI has not populated touch.view yet. Both
        // provide a real view/location pair instead of a global frame lookup.
        let feedbackView = touch.view ?? target.feedbackView ?? self
        let location = touch.location(in: feedbackView)
        _ = target.begin(view: feedbackView, location: location)
    }

    private func cancelActiveTargetIfNeeded(for touch: UITouch) {
        guard activeTargetTouch === touch,
              let target = activeTarget,
              target.cancelsOnMove else { return }
        target.refreshFrame(in: self)
        if !target.frame.contains(touch.location(in: self)) {
            target.end()
            activeTarget = nil
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { resetInput() }
    }

    func resetInput() {
        activeTarget?.end()
        activeTarget = nil
        var touches = Set(knownTouches.allObjects)
        if let activeTargetTouch {
            touches.insert(activeTargetTouch)
        }
        activeTargetTouch = nil
        didAttemptTarget = false
        knownTouches.removeAllObjects()
        SingleInputGate.shared.release(Array(touches))
    }
}
