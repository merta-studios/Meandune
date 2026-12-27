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
        ToolbarHapticBox.shared.prepare(for: window)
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
        reconcile()
        if activeTouch === touch { return true }
        if blockedTouches.contains(touch) { return false }
        if activeTouch != nil || hasActiveBlockedTouch {
            blockedTouches.add(touch)
            return false
        }
        activeTouch = touch
        return true
    }

    // Do not reconcile here: a blocked touch must remain blocked through its
    // ended event so it cannot accidentally activate a Button on release.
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
// The window admits one input, routes its began event to the registered toolbar
// target immediately, and rejects additional touches in hitTest. Button actions
// and ScrollView scrolling continue through UIKit's normal delivery path.
final class SingleInputWindow: UIWindow {
    private var activeTouch: UITouch?
    private var activeTarget: ToolbarInteractionTarget?
    private var didAttemptTarget = false

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard event?.type == .touches, let touches = event?.allTouches else {
            return super.hitTest(point, with: event)
        }

        let candidates = touches.filter { touch in
            guard touch.window === self else { return false }
            let location = touch.location(in: self)
            return abs(location.x - point.x) <= 4
                && abs(location.y - point.y) <= 4
        }
        let hasBlockedCandidate = candidates.contains {
            SingleInputGate.shared.isBlocked($0)
        }

        if hasBlockedCandidate { return nil }

        // The accepted touch may share an event with a blocked touch. Let only
        // the accepted touch continue through the normal view hierarchy.
        if let activeTouch, candidates.contains(where: { $0 === activeTouch }) {
            let result = super.hitTest(point, with: event)
            if activeTouch.phase == .began {
                activateTargetIfNeeded(for: activeTouch, at: activeTouch.location(in: self))
            }
            return result
        }

        // A blocked touch on an empty area must not reach a window-level
        // recognizer either, even when no candidate could be matched.
        if touches.contains(where: {
            $0.window === self && SingleInputGate.shared.isBlocked($0)
        }) {
            return nil
        }

        // Fallback for a hitTest delivered without the usual sendEvent pass.
        if let touch = candidates.first(where: { $0.phase == .began }),
           !SingleInputGate.shared.admit(touch) {
            return nil
        }

        let result = super.hitTest(point, with: event)
        if let activeTouch, activeTouch.phase == .began {
            activateTargetIfNeeded(for: activeTouch, at: activeTouch.location(in: self))
        }
        return result
    }

    override func sendEvent(_ event: UIEvent) {
        guard event.type == .touches, let allTouches = event.allTouches else {
            super.sendEvent(event)
            return
        }

        let touches = allTouches.filter {
            $0.window === self || $0 === activeTouch
        }

        // Began is deliberately handled before super.sendEvent. This makes the
        // visual press and view-associated haptic independent of ScrollView and
        // Button gesture timing, including Pencil input.
        for touch in touches where touch.phase == .began {
            let accepted = SingleInputGate.shared.admit(touch)
            if accepted, activeTouch == nil {
                activeTouch = touch
                didAttemptTarget = false
                activateTargetIfNeeded(for: touch, at: touch.location(in: self))
            }
        }

        let hasDeliverableTouch = touches.contains {
            !SingleInputGate.shared.isBlocked($0)
        }
        if hasDeliverableTouch {
            // Button action runs before the local pressed state is cleared on
            // release, allowing a real selection change to become blue at once.
            super.sendEvent(event)
        }

        for touch in touches where touch.phase == .ended || touch.phase == .cancelled {
            if activeTouch === touch {
                activeTarget?.end()
                activeTarget = nil
                activeTouch = nil
                didAttemptTarget = false
            }
        }
        SingleInputGate.shared.reconcile()
    }

    private func activateTargetIfNeeded(for touch: UITouch, at point: CGPoint) {
        guard !didAttemptTarget else { return }
        didAttemptTarget = true

        // GeometryReader registrations use global coordinates. Window-base
        // coordinates are the same for this full-screen iPad app; the raw
        // window-point fallback also covers embedded window scenes.
        let basePoint = self.convert(point, to: nil)
        let target = ToolbarInteractionRegistry.shared.target(at: basePoint)
            ?? ToolbarInteractionRegistry.shared.target(at: point)
        activeTarget = target
        guard let target, target.begin() else { return }
        ToolbarHapticBox.shared.trigger(
            style: target.hapticStyle,
            view: self,
            location: point
        )
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            resetInput()
        } else {
            ToolbarHapticBox.shared.prepare(for: self)
        }
    }

    func resetInput() {
        activeTarget?.end()
        activeTarget = nil
        activeTouch = nil
        didAttemptTarget = false
        SingleInputGate.shared.reset()
    }
}
