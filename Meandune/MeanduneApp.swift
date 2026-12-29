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
        // The app deliberately admits one input sequence at a time.
        window.isMultipleTouchEnabled = false
        // Do not let the window's grouped-background default paint a gray
        // strip over the floating controls at the bottom safe area.
        window.backgroundColor = .clear
        window.isOpaque = false
        let hostingController = UIHostingController(rootView: ContentView())
        hostingController.view.backgroundColor = .clear
        hostingController.view.isOpaque = false
        window.rootViewController = hostingController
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
        PencilHoverOverlayState.shared.reset()
        FloatingWindowManager.shared.dismissImmediately()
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

    var currentTouch: UITouch? {
        activeTouch
    }

    /// Hover is not a contact touch, but it must still yield to an active or
    /// unresolved touch sequence. Otherwise a finger and a Pencil could show
    /// feedback or a reflection at the same time.
    var canAcceptHover: Bool {
        activeTouch == nil && blockedTouches.allObjects.isEmpty
    }

    func admit(_ touch: UITouch) -> Bool {
        guard touch.phase == .began else { return isAdmitted(touch) }
        if activeTouch === touch { return true }
        if blockedTouches.contains(touch) { return false }
        // A second type can never take ownership, even if the first touch was
        // already lifted but its ended event has not been delivered yet.
        if let activeTouchType, touch.type != activeTouchType {
            blockedTouches.add(touch)
            return false
        }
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

    func reject(_ touch: UITouch) {
        if activeTouch === touch {
            activeTouch = nil
            activeTouchType = nil
        }
        blockedTouches.add(touch)
    }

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
// The window admits a began touch before hit-testing and then makes a separate
// decision for the complete event. A mixed event is not forwarded at all: this
// is intentional. It prevents a second touch from reaching a Button, gesture
// recognizer, or the window-level hover recognizer. The legitimate active touch
// can continue with a later single-touch event.
final class SingleInputWindow: UIWindow {
    private let knownTouches = NSHashTable<UITouch>(options: .strongMemory)

    private weak var activeTargetTouch: UITouch?
    private var activeTarget: ToolbarInteractionTarget?
    private var didAttemptTarget = false

    private func belongsToWindow(_ touch: UITouch) -> Bool {
        if touch.window === self { return true }
        guard touch.window == nil else { return false }
        if knownTouches.contains(touch) { return true }
        guard touch.phase == .began else { return false }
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

    private func clearActiveTarget() {
        activeTarget?.end()
        activeTarget = nil
        activeTargetTouch = nil
        didAttemptTarget = false
    }

    private func finishEndedTouches(_ touches: Set<UITouch>) {
        for touch in touches where touch.phase == .ended || touch.phase == .cancelled {
            if activeTargetTouch === touch {
                let feedbackView = activeTarget?.feedbackView ?? touch.view ?? self
                let location = touch.location(in: feedbackView)
                activeTarget?.end(view: feedbackView, location: location)
                activeTarget = nil
                activeTargetTouch = nil
                didAttemptTarget = false
            }
            knownTouches.remove(touch)
            SingleInputGate.shared.finish(touch)
        }
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard event?.type == .touches, let touches = event?.allTouches else {
            return super.hitTest(point, with: event)
        }
        remember(touches)
        let windowTouches = touches.filter { belongsToWindow($0) }
        let beganTouches = windowTouches.filter { $0.phase == .began }

        // Two began touches in one event are ambiguous even when their
        // locations differ. Reject the whole sequence before any view is bound.
        if beganTouches.count > 1 {
            for touch in beganTouches {
                if SingleInputGate.shared.currentTouch === touch {
                    clearActiveTarget()
                }
                SingleInputGate.shared.reject(touch)
            }
            return nil
        }

        if let beganTouch = beganTouches.first,
           let activeTouch = SingleInputGate.shared.currentTouch,
           activeTouch !== beganTouch {
            SingleInputGate.shared.reject(beganTouch)
            return nil
        }

        if let beganTouch = beganTouches.first {
            guard SingleInputGate.shared.admit(beganTouch),
                  SingleInputGate.shared.isAdmitted(beganTouch),
                  isNear(beganTouch, point) else {
                return nil
            }
            knownTouches.add(beganTouch)
        } else if !beganTouches.isEmpty {
            return nil
        }

        // A blocked touch in the same event must not be routed through a
        // window-level recognizer merely because the hit-test point is elsewhere.
        if windowTouches.contains(where: SingleInputGate.shared.isBlocked) {
            return nil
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
        guard !touches.isEmpty else { return }
        let beganTouches = touches.filter { $0.phase == .began }

        var rejectEvent = false

        if beganTouches.count > 1 {
            for touch in beganTouches {
                if SingleInputGate.shared.currentTouch === touch {
                    clearActiveTarget()
                }
                SingleInputGate.shared.reject(touch)
            }
            rejectEvent = true
        } else if let beganTouch = beganTouches.first {
            if let activeTouch = SingleInputGate.shared.currentTouch,
               activeTouch !== beganTouch {
                SingleInputGate.shared.reject(beganTouch)
                rejectEvent = true
            } else {
                _ = SingleInputGate.shared.admit(beganTouch)
                if !SingleInputGate.shared.isAdmitted(beganTouch) {
                    SingleInputGate.shared.reject(beganTouch)
                    rejectEvent = true
                }
            }
        }

        // Do not forward an event containing a previously blocked touch. This
        // includes a mixed active/blocked event; dropping it is safer than
        // allowing UIKit to deliver only part of the sequence.
        if touches.contains(where: SingleInputGate.shared.isBlocked) {
            rejectEvent = true
        }
        if !rejectEvent,
           touches.contains(where: { !SingleInputGate.shared.isAdmitted($0) }) {
            rejectEvent = true
        }

        // A finger starts a new exclusive input sequence and therefore ends
        // any visible Pencil hover. Rejected additional inputs do the same,
        // but hideHover preserves an admitted Pencil contact.
        if beganTouches.contains(where: {
            $0.type != .pencil || !SingleInputGate.shared.isAdmitted($0)
        }) {
            PencilHoverOverlayState.shared.hideHover()
        }

        if rejectEvent {
            // A mixed event can contain the end of the admitted Pencil touch
            // alongside a blocked second touch. Clear its pose even though the
            // complete event is not delivered to UIKit.
            for touch in touches
            where touch.type == .pencil
                && (touch.phase == .ended || touch.phase == .cancelled)
                && SingleInputGate.shared.isAdmitted(touch) {
                PencilHoverOverlayState.shared.updateTouch(touch, in: self)
            }
            // Ended/cancelled touches still need local cleanup even though the
            // event itself was not delivered to UIKit.
            finishEndedTouches(touches)
            return
        }

        // Pencil touches do not necessarily produce hover recognizer events
        // while down. Feed admitted samples before routing the event to controls.
        for touch in touches
        where touch.type == .pencil && SingleInputGate.shared.isAdmitted(touch) {
            PencilHoverOverlayState.shared.updateTouch(touch, in: self)
        }

        // Start the close path on the began event, not on release. The manager
        // preserves its anchor so a second tap on the same button can reverse
        // or toggle the window without a stale pending presentation.
        for touch in beganTouches
        where SingleInputGate.shared.isAdmitted(touch) {
            _ = FloatingWindowManager.shared.handleTouch(
                at: touch.location(in: self),
                in: self
            )
        }

        // Observe the actual began event before super.sendEvent. This is the
        // early visual/haptic path; it does not consume the touch or replace
        // Button's release action.
        for touch in beganTouches
        where SingleInputGate.shared.isAdmitted(touch)
            && activeTargetTouch !== touch {
            activeTargetTouch = touch
            didAttemptTarget = false
            activateTargetIfNeeded(for: touch)
        }

        for touch in touches where touch.phase == .moved {
            cancelActiveTargetIfNeeded(for: touch)
        }

        super.sendEvent(event)
        finishEndedTouches(touches)
    }

    private func activateTargetIfNeeded(for touch: UITouch) {
        guard !didAttemptTarget else { return }
        didAttemptTarget = true

        let point = touch.location(in: self)
        let insideFloatingWindow = FloatingWindowManager.shared.contains(point, in: self)
        guard let target = ToolbarInteractionRegistry.shared.target(
            at: point,
            in: self,
            floatingWindow: insideFloatingWindow
        ) else { return }
        activeTarget = target

        let feedbackView = target.feedbackView ?? touch.view ?? self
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

    override func touchesEstimatedPropertiesUpdated(_ touches: Set<UITouch>) {
        remember(touches)
        let windowTouches = touches.filter { belongsToWindow($0) }
        // Estimated properties are a separate UIKit delivery path. Do not let
        // it bypass the same exclusive-input decision as sendEvent: a blocked
        // finger must not reach a Pencil view (or vice versa) in a mixed event.
        guard !windowTouches.isEmpty,
              windowTouches.allSatisfy(SingleInputGate.shared.isAdmitted) else {
            return
        }
        for touch in windowTouches where touch.type == .pencil {
            PencilHoverOverlayState.shared.updateEstimatedProperties(touch, in: self)
        }
        super.touchesEstimatedPropertiesUpdated(Set(windowTouches))
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { resetInput() }
    }

    func resetInput() {
        clearActiveTarget()
        knownTouches.removeAllObjects()
        SingleInputGate.shared.reset()
        PencilHoverOverlayState.shared.reset()
    }
}
