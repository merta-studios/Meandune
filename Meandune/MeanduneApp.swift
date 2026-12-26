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

// UIKit delivers every touch through the window, including touches on empty
// areas and touches that never reach a button. Rejecting an additional touch
// in hitTest prevents it from being bound to a view or its gesture recognizers.
final class SingleInputWindow: UIWindow {
    private weak var activeTouch: UITouch?
    private let blockedTouches = NSHashTable<UITouch>.weakObjects()

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard event?.type == .touches, let touches = event?.allTouches else {
            return super.hitTest(point, with: event)
        }
        reconcile(touches)

        let beganTouches = touches.filter {
            $0.phase == .began && $0.window === self
        }
        guard let touch = beganTouches.first(where: { candidate in
            let location = candidate.location(in: self)
            return abs(location.x - point.x) <= 3 && abs(location.y - point.y) <= 3
        }) ?? (beganTouches.count == 1 ? beganTouches.first : nil) else {
            return super.hitTest(point, with: event)
        }

        // A repeated hitTest for the already accepted touch is harmless.
        if activeTouch === touch {
            return super.hitTest(point, with: event)
        }

        // No second finger, second Pencil, or third input may join an active
        // sequence. This also covers a rejected finger that is still down.
        if activeTouch != nil || hasActiveBlockedTouch {
            blockedTouches.add(touch)
            return nil
        }

        activeTouch = touch
        return super.hitTest(point, with: event)
    }

    override func sendEvent(_ event: UIEvent) {
        // Let the accepted touch finish normally before releasing the gate.
        super.sendEvent(event)
        guard event.type == .touches, let touches = event.allTouches else { return }
        reconcile(touches)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { resetInput() }
    }

    func resetInput() {
        activeTouch = nil
        blockedTouches.removeAllObjects()
    }

    private var hasActiveBlockedTouch: Bool {
        blockedTouches.allObjects.contains { touch in
            touch.phase != .ended && touch.phase != .cancelled
        }
    }

    private func reconcile(_ touches: Set<UITouch>) {
        if let activeTouch {
            if activeTouch.phase == .ended || activeTouch.phase == .cancelled {
                self.activeTouch = nil
            }
        }
        for touch in blockedTouches.allObjects {
            if touch.phase == .ended || touch.phase == .cancelled {
                blockedTouches.remove(touch)
            }
        }
        // Keep this parameter in the reconciliation path: UIKit includes all
        // touches of a multi-touch sequence, not only the changed touch.
        _ = touches
    }
}
