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

    // Keep a blocked touch marked through its ended event. Otherwise a blocked
    // second finger could activate a Button when it is lifted.
    func isBlocked(_ touch: UITouch) -> Bool {
        blockedTouches.contains(touch)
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
        guard touch.window === self || touch.window == nil else { return false }
        return touch.window === self || knownTouches.contains(touch)
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard event?.type == .touches, let touches = event?.allTouches else {
            return super.hitTest(point, with: event)
        }

        // hitTest is called once for the touch being routed. Match its location
        // rather than choosing an arbitrary touch from the event's Set.
        let nearbyTouches = touches.filter { touch in
            guard touch.window === self || touch.window == nil else { return false }
            guard touch.window === self || touch.phase == .began || knownTouches.contains(touch)
            else { return false }
            let location = touch.location(in: self)
            guard abs(location.x - point.x) <= 4, abs(location.y - point.y) <= 4 else {
                return false
            }
            knownTouches.add(touch)
            return true
        }

        if let beganTouch = nearbyTouches.first(where: { $0.phase == .began }) {
            guard SingleInputGate.shared.admit(beganTouch) else { return nil }
        }

        // This also covers moved and ended phases of an already blocked touch.
        // If two touches share a point, rejecting the event is safer than
        // accidentally delivering the additional input to a Button.
        if nearbyTouches.contains(where: { SingleInputGate.shared.isBlocked($0) }) {
            return nil
        }

        return super.hitTest(point, with: event)
    }

    override func sendEvent(_ event: UIEvent) {
        guard event.type == .touches, let allTouches = event.allTouches else {
            super.sendEvent(event)
            return
        }

        // UIKit normally calls hitTest before sendEvent. This fallback covers
        // a began touch whose window is not populated until event delivery.
        for touch in allTouches
        where touch.phase == .began && touch.window == nil {
            knownTouches.add(touch)
        }

        let touches = allTouches.filter { belongsToWindow($0) }
        for touch in touches where touch.phase == .began {
            _ = SingleInputGate.shared.admit(touch)
        }

        let hasDeliverableTouch = touches.contains {
            !SingleInputGate.shared.isBlocked($0)
        }
        if hasDeliverableTouch {
            super.sendEvent(event)
        }

        for touch in allTouches
        where touch.phase == .ended || touch.phase == .cancelled {
            knownTouches.remove(touch)
        }
        SingleInputGate.shared.reconcile()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { resetInput() }
    }

    func resetInput() {
        knownTouches.removeAllObjects()
        SingleInputGate.shared.reset()
    }
}
