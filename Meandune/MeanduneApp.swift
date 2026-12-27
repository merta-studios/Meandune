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

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = SingleInputWindow(windowScene: windowScene)
        window.rootViewController = UIHostingController(rootView: ContentView())
        self.window = window
        window.makeKeyAndVisible()
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        (window as? SingleInputWindow)?.resetInput()
        window = nil
    }
}

// One gate is shared by all windows. A touch remains owned by the first input
// until it ends or is cancelled; every additional finger or Pencil touch is
// blocked until that additional input has also gone up.
final class SingleInputGate {
    static let shared = SingleInputGate()

    private var activeTouch: UITouch?
    private let blockedTouches = NSHashTable<UITouch>(options: .strongMemory)

    private init() {}

    func admit(_ touch: UITouch) -> Bool {
        guard touch.phase == .began else { return false }
        if let activeTouch,
           activeTouch.phase == .ended || activeTouch.phase == .cancelled {
            self.activeTouch = nil
        }
        if activeTouch === touch { return true }
        if blockedTouches.contains(touch) { return false }
        if activeTouch != nil || hasActiveBlockedTouch {
            blockedTouches.add(touch)
            return false
        }
        activeTouch = touch
        return true
    }

    // Mark an ambiguous additional touch as blocked as well. It must stay
    // blocked through its ended event so it cannot activate a Button on release.
    func reject(_ touch: UITouch) {
        if activeTouch === touch {
            activeTouch = nil
        }
        blockedTouches.add(touch)
    }

    func isBlocked(_ touch: UITouch) -> Bool {
        blockedTouches.contains(touch)
    }

    func canReceive(_ touch: UITouch) -> Bool {
        if touch.phase == .began {
            return admit(touch)
        }
        if isBlocked(touch) {
            return false
        }
        // An ended touch may still need to deliver its Button action after a
        // new input began in the same event. Other phases may belong only to
        // the currently admitted touch.
        if touch.phase == .ended || touch.phase == .cancelled {
            return !isBlocked(touch)
        }
        guard let activeTouch else { return false }
        return activeTouch === touch
    }

    func reconcile() {
        if let activeTouch,
           activeTouch.phase == .ended || activeTouch.phase == .cancelled {
            self.activeTouch = nil
        }
        for touch in blockedTouches.allObjects {
            if touch.phase == .ended || touch.phase == .cancelled {
                blockedTouches.remove(touch)
            }
        }
    }

    func release(_ touches: [UITouch]) {
        for touch in touches {
            if activeTouch === touch {
                activeTouch = nil
            }
            blockedTouches.remove(touch)
        }
    }

    func reset() {
        activeTouch = nil
        blockedTouches.removeAllObjects()
    }

    private var hasActiveBlockedTouch: Bool {
        blockedTouches.allObjects.contains {
            $0.phase != .ended && $0.phase != .cancelled
        }
    }
}

// UIKit delivers touches through the window, including touches on empty areas.
// The window admits one input and rejects additional touches before they can
// reach any view or gesture recognizer. Button actions and ScrollView scrolling
// otherwise continue through UIKit's normal delivery path.
final class SingleInputWindow: UIWindow {
    // A newly began touch can have a nil window until hit-testing has run. Keep
    // the touches seen by this window so later phases remain identifiable.
    private let knownTouches = NSHashTable<UITouch>(options: .strongMemory)

    private func belongsToWindow(_ touch: UITouch) -> Bool {
        touch.window === self || knownTouches.contains(touch)
            || (touch.window == nil && touch.phase == .began)
    }

    private func remember(_ touches: Set<UITouch>) {
        for touch in touches where belongsToWindow(touch) {
            knownTouches.add(touch)
        }
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard event?.type == .touches, let touches = event?.allTouches else {
            return super.hitTest(point, with: event)
        }
        remember(touches)

        // Only a began touch needs hit-test arbitration. UIKit keeps moved and
        // ended touches bound to the view chosen for their began phase; trying
        // to re-route those phases can interrupt the original input.
        let beganTouches = touches.filter { touch in
            guard touch.phase == .began, belongsToWindow(touch) else { return false }
            let location = touch.location(in: self)
            return abs(location.x - point.x) <= 4
                && abs(location.y - point.y) <= 4
        }

        guard let touch = beganTouches.first else {
            return super.hitTest(point, with: event)
        }
        if beganTouches.count > 1 {
            // Simultaneous began touches at one point are ambiguous. Reject
            // them all rather than allowing two inputs to share a view.
            for candidate in beganTouches {
                SingleInputGate.shared.reject(candidate)
            }
            return nil
        }
        guard SingleInputGate.shared.canReceive(touch) else { return nil }
        knownTouches.add(touch)
        return super.hitTest(point, with: event)
    }

    override func sendEvent(_ event: UIEvent) {
        guard event.type == .touches, let allTouches = event.allTouches else {
            super.sendEvent(event)
            return
        }
        remember(allTouches)

        let touches = allTouches.filter { belongsToWindow($0) }
        for touch in touches where touch.phase == .began {
            _ = SingleInputGate.shared.admit(touch)
        }

        // UIEvent.allTouches can also contain stationary touches. Decide based
        // on changed touches so a blocked second finger cannot be delivered just
        // because the first finger is still down in the same event.
        let changedTouches = touches.filter { $0.phase != .stationary }
        let hasDeliverableTouch = changedTouches.isEmpty || changedTouches.contains {
            SingleInputGate.shared.canReceive($0)
        }
        if hasDeliverableTouch {
            super.sendEvent(event)
        }

        for touch in allTouches where touch.phase == .ended || touch.phase == .cancelled {
            knownTouches.remove(touch)
        }
        SingleInputGate.shared.reconcile()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { resetInput() }
    }

    func resetInput() {
        let touches = knownTouches.allObjects
        knownTouches.removeAllObjects()
        SingleInputGate.shared.release(touches)
    }
}
