import SwiftUI
import UIKit
import simd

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
    private var hoverRecognizerActive = false
    private var suppressHoverUntilExit = false
    private var preservesReleasedPose = false

    private init() {}

    static func millimetersPerPoint(for view: UIView) -> CGFloat {
        let screen = view.window?.screen ?? UIScreen.main
        return PencilReflectionTransform.millimetersPerPoint(
            nativeScale: screen.nativeScale,
            pixelSize: screen.nativeBounds.size
        )
    }

    /// The recognizer is a session, not a stream of independent hover poses.
    /// Remember its lifetime so a contact can suppress the rest of that session.
    func hoverBegan() {
        hoverRecognizerActive = true
        // A new hover session is allowed to replace the pose retained after
        // a Pencil release.
        preservesReleasedPose = false
        if isTouching {
            suppressHoverUntilExit = true
        }
    }

    func hoverEnded() {
        hoverRecognizerActive = false
        suppressHoverUntilExit = false
    }

    var shouldSuppressHover: Bool {
        isTouching || suppressHoverUntilExit
    }

    func show(
        _ newPose: PencilHoverPoseData,
        millimetersPerPoint: CGFloat = 1
    ) {
        guard newPose.location.x.isFinite, newPose.location.y.isFinite else { return }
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
        if !isTouching && hoverRecognizerActive {
            suppressHoverUntilExit = true
        }
        isTouching = true
        generation += 1
        sessionTransition = false
        pendingPose = nil
        pose = newPose
        fadeDuration = 0.1
        visibility = 1
        preservesReleasedPose = false
    }

    /// Pencil release leaves the last reflection on the canvas. It is a new
    /// hover session—not a disappearance—and can be replaced by the next hover.
    func releaseTouch() {
        guard contactTouches.isEmpty else { return }
        isTouching = false
        preservesReleasedPose = pose != nil
        if !hoverRecognizerActive {
            suppressHoverUntilExit = false
        }
        generation += 1
        sessionTransition = false
        pendingPose = nil
        fadeDuration = 0.3
        if pose != nil {
            visibility = 1
        }
    }

    /// A hover recognizer can also receive contact touches on some systems.
    /// Never let that secondary source overwrite an admitted contact pose.
    func showHover(
        _ newPose: PencilHoverPoseData,
        millimetersPerPoint: CGFloat = 1
    ) {
        guard !shouldSuppressHover else { return }
        // The hover recognizer reports a different sensor-frame azimuth than
        // contact touches. Apply the calibrated quarter-turn only at this
        // boundary; contact and the release fade retain the same orientation.
        let studioPose = PencilHoverPoseData(
            location: newPose.location,
            altitude: newPose.altitude,
            azimuth: newPose.azimuth - .pi / 2,
            hoverDistance: newPose.hoverDistance,
            roll: newPose.roll
        )
        show(studioPose, millimetersPerPoint: millimetersPerPoint)
    }

    /// Hide only a hover session. An active contact must remain visible even
    /// when another input arrives in the same event.
    func hideHover() {
        guard !isTouching, !preservesReleasedPose,
              pose != nil || visibility > 0 else { return }
        hide()
    }

    func hide() {
        // Hover/finger cleanup must never hide another active Pencil contact.
        guard contactTouches.isEmpty else { return }
        preservesReleasedPose = false
        isTouching = false
        if !hoverRecognizerActive {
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
        hoverRecognizerActive = false
        suppressHoverUntilExit = false
        preservesReleasedPose = false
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
            } else if touch.phase == .ended {
                releaseTouch()
            } else {
                hide()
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
final class PencilHoverController: NSObject {
    let state: PencilHoverOverlayState
    private let recognizer: UIHoverGestureRecognizer
    private weak var attachedView: UIView?
    private var hoverSessionActive = false

    init(state: PencilHoverOverlayState) {
        self.state = state
        self.recognizer = UIHoverGestureRecognizer()
        super.init()
        recognizer.addTarget(self, action: #selector(handleHover(_:)))
        recognizer.allowedTouchTypes = [UITouch.TouchType.pencil.rawValue as NSNumber]
        recognizer.cancelsTouchesInView = false
        recognizer.delaysTouchesEnded = false
    }

    func attach(to view: UIView) {
        if attachedView === view { return }
        attachedView?.removeGestureRecognizer(recognizer)
        view.addGestureRecognizer(recognizer)
        attachedView = view
    }

    func detach() {
        attachedView?.removeGestureRecognizer(recognizer)
        attachedView = nil
        hoverSessionActive = false
        state.reset()
    }

    @objc private func handleHover(_ sender: UIHoverGestureRecognizer) {
        guard let view = attachedView else { return }
        switch sender.state {
        case .began:
            hoverSessionActive = true
            state.hoverBegan()
            updateHover(sender, in: view)
        case .changed:
            guard hoverSessionActive else { return }
            updateHover(sender, in: view)
        case .ended, .cancelled, .failed:
            hoverSessionActive = false
            state.hoverEnded()
            state.hideHover()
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
        state.showHover(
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


private struct PencilReflectionShadow: View {
    let pose: PencilHoverPoseData
    let viewSize: CGSize

    private func layer(
        length: CGFloat,
        thickness: CGFloat,
        blur: CGFloat,
        opacity: Double,
        angle: Angle,
        offset: CGSize
    ) -> some View {
        Capsule()
            .fill(Color.black.opacity(opacity))
            .frame(width: length, height: thickness)
            .rotationEffect(angle)
            .offset(offset)
            .blur(radius: blur)
    }

    var body: some View {
        guard viewSize.width > 0, viewSize.height > 0 else { return AnyView(EmptyView()) }
        let screen = windowScreen()
        let mmPerPoint = PencilReflectionTransform.millimetersPerPoint(
            nativeScale: screen.nativeScale,
            pixelSize: screen.nativeBounds.size
        )
        let sample = PencilReflectionTransform.sample(
            for: pose,
            viewSize: viewSize,
            nativeScale: screen.nativeScale,
            pixelSize: screen.nativeBounds.size
        )
        let world = PencilReflectionTransform.worldFromModel(for: sample)
        let projection = PencilReflectionTransform.projection(
            for: sample,
            viewSize: viewSize,
            millimetersPerPoint: mmPerPoint
        )
        func projected(_ z: Float) -> CGPoint {
            let point = PencilReflectionTransform.worldPoint(
                SIMD3<Float>(x: 0, y: 0, z: z),
                worldFromModel: world
            )
            return PencilReflectionTransform.screenPoint(
                for: PencilReflectionTransform.clipPoint(point, projection: projection),
                viewSize: viewSize
            )
        }
        let fallbackTip = CGPoint(
            x: viewSize.width / 2 + CGFloat(sample.tip.x) / mmPerPoint,
            y: viewSize.height / 2 - CGFloat(sample.tip.y) / mmPerPoint
        )
        let projectedTip = projected(-83)
        let tipPoint = projectedTip.x.isFinite && projectedTip.y.isFinite
            ? projectedTip
            : fallbackTip
        let projectedCap = projected(83)
        let capPoint = projectedCap.x.isFinite && projectedCap.y.isFinite
            ? projectedCap
            : CGPoint(x: tipPoint.x, y: tipPoint.y - 100)
        let dx = capPoint.x - tipPoint.x
        let dy = capPoint.y - tipPoint.y
        let rawLength = sqrt(dx * dx + dy * dy)
        let axis = rawLength > 0.001
            ? CGPoint(x: dx / rawLength, y: dy / rawLength)
            : CGPoint(x: 0, y: -1)
        let maximumLength = max(24, max(viewSize.width, viewSize.height) * 1.25)
        let length = min(max(rawLength, 24), maximumLength)
        let height = CGFloat(min(max(sample.height / PencilReflectionTransform.maximumHoverHeight, 0), 1))
        let thickness = min(max(CGFloat(8 * PencilReflectionTransform.modelScale) / mmPerPoint, 18), 72)
        let center = CGPoint(
            x: (tipPoint.x + capPoint.x) / 2,
            y: (tipPoint.y + capPoint.y) / 2
        )
        let viewCenter = CGPoint(x: viewSize.width / 2, y: viewSize.height / 2)
        let shadowOffset = CGSize(
            width: center.x - viewCenter.x + 3 + 8 * height,
            height: center.y - viewCenter.y + 5 + 12 * height
        )
        let contactOffset = CGSize(
            width: tipPoint.x - viewCenter.x + 1 + 2 * height,
            height: tipPoint.y - viewCenter.y + 2 + 3 * height
        )
        let angle = Angle(radians: atan2(Double(axis.y), Double(axis.x)))
        let ambientX = min(max(center.x / viewSize.width, 0), 1)
        let ambientY = min(max(center.y / viewSize.height, 0), 1)
        return AnyView(
            ZStack(alignment: .center) {
                // A broad, very subtle ambient/rim wash follows the pencil;
                // it is not a fixed screen-space lighting overlay.
                RadialGradient(
                    gradient: Gradient(colors: [
                        Color.white.opacity(0.10),
                        Color.white.opacity(0.025),
                        Color.clear
                    ]),
                    center: UnitPoint(x: ambientX, y: ambientY),
                    startRadius: 0,
                    endRadius: max(viewSize.width, viewSize.height) * 0.55
                )
                .frame(width: viewSize.width, height: viewSize.height)
                // Layered soft ambient/drop shadows, from broad to precise.
                layer(
                    length: length + 30,
                    thickness: thickness + 20,
                    blur: 18,
                    opacity: 0.045,
                    angle: angle,
                    offset: shadowOffset
                )
                layer(
                    length: length + 14,
                    thickness: thickness + 10,
                    blur: 10,
                    opacity: 0.065,
                    angle: angle,
                    offset: shadowOffset
                )
                layer(
                    length: length + 4,
                    thickness: thickness + 3,
                    blur: 4,
                    opacity: 0.085,
                    angle: angle,
                    offset: shadowOffset
                )
                // Fine contact shading stays local and soft, never a blob.
                Ellipse()
                    .fill(Color.black.opacity(0.16))
                    .frame(width: 12 + 5 * height, height: 7 + 3 * height)
                    .rotationEffect(angle)
                    .offset(contactOffset)
                    .blur(radius: 1.5)
            }
            .frame(width: viewSize.width, height: viewSize.height)
            .allowsHitTesting(false)
        )
    }

    private func windowScreen() -> UIScreen {
        UIScreen.main
    }
}

struct PencilHoverOverlay: View {
    @ObservedObject var contentState: ContentAreaState
    @ObservedObject private var state: PencilHoverOverlayState

    init(contentState: ContentAreaState) {
        self.contentState = contentState
        self.state = .shared
    }

    var body: some View {
        GeometryReader { proxy in
            let windowFrame = contentState.frameInWindow == .zero
                ? proxy.frame(in: .global)
                : contentState.frameInWindow
            let contentOrigin = windowFrame.origin
            let pose = state.pose.map { pose -> PencilHoverPoseData in
                PencilHoverPoseData(
                    location: CGPoint(
                        x: pose.location.x - contentOrigin.x,
                        y: pose.location.y - contentOrigin.y
                    ),
                    altitude: pose.altitude,
                    azimuth: pose.azimuth,
                    hoverDistance: pose.hoverDistance,
                    roll: pose.roll
                )
            }
            ZStack {
                if let pose {
                    PencilReflectionShadow(pose: pose, viewSize: proxy.size)
                    // Hover and contact poses share the same azimuth convention.
                    // Do not transform the angle again: the release fade must
                    // retain exactly the same orientation.
                    PencilReflectionRepresentable(
                        pose: pose,
                        isTouching: state.isTouching
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .opacity(state.visibility)
            .animation(.linear(duration: state.fadeDuration), value: state.visibility)
            .allowsHitTesting(false)
            .zIndex(4000)
        }
        .allowsHitTesting(false)
        .zIndex(4000)
    }
}
