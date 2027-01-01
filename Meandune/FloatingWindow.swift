import SwiftUI
import UIKit

enum FloatingWindowDirection {
    case top
    case bottom
    case leading
    case trailing
    // Button windows choose the side with more room while retaining a tall,
    // useful content area.
    case generous
}

enum FloatingWindowTailDirection {
    case top
    case bottom
    case leading
    case trailing
}

enum FloatingWindowTailGeometry {
    // The base is the hypotenuse of a right isosceles triangle. Its two
    // sloping legs have equal length and run at exactly 45 degrees.
    static let baseLength: CGFloat = 18
    static let attachmentCoverThickness: CGFloat = 1.5
    private static let edgeMargin: CGFloat = 8

    static func size(for direction: FloatingWindowTailDirection) -> CGSize {
        switch direction {
        case .top, .bottom:
            return CGSize(width: baseLength, height: baseLength / 2)
        case .leading, .trailing:
            return CGSize(width: baseLength / 2, height: baseLength)
        }
    }

    static func origin(
        for frame: CGRect,
        anchor: CGRect,
        direction: FloatingWindowTailDirection
    ) -> CGSize {
        let tailSize = size(for: direction)
        let anchorX = anchor.midX - frame.minX
        let anchorY = anchor.midY - frame.minY
        switch direction {
        case .top, .bottom:
            let x = clamp(
                anchorX - tailSize.width / 2,
                lower: edgeMargin,
                upper: max(edgeMargin, frame.width - tailSize.width - edgeMargin)
            )
            // The base lies exactly on the bubble edge. The tip points outward
            // by the triangle height, with no old two-point overlap offset.
            return CGSize(
                width: x,
                height: direction == .top ? -tailSize.height : frame.height
            )
        case .leading, .trailing:
            let y = clamp(
                anchorY - tailSize.height / 2,
                lower: edgeMargin,
                upper: max(edgeMargin, frame.height - tailSize.height - edgeMargin)
            )
            return CGSize(
                width: direction == .leading ? -tailSize.width : frame.width,
                height: y
            )
        }
    }

    static func contains(
        _ point: CGPoint,
        for frame: CGRect,
        anchor: CGRect,
        direction: FloatingWindowTailDirection
    ) -> Bool {
        let offset = origin(for: frame, anchor: anchor, direction: direction)
        let rect = CGRect(
            origin: CGPoint(
                x: frame.minX + offset.width,
                y: frame.minY + offset.height
            ),
            size: size(for: direction)
        )
        let points = floatingTailPoints(direction: direction, in: rect)
        return pointInTriangle(point, points)
    }

    private static func pointInTriangle(
        _ point: CGPoint,
        _ points: (CGPoint, CGPoint, CGPoint)
    ) -> Bool {
        func cross(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> CGFloat {
            (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
        }

        guard abs(cross(points.0, points.1, points.2)) > 0.001 else { return false }
        let first = cross(points.0, points.1, point)
        let second = cross(points.1, points.2, point)
        let third = cross(points.2, points.0, point)
        let hasNegative = first < 0 || second < 0 || third < 0
        let hasPositive = first > 0 || second > 0 || third > 0
        return !(hasNegative && hasPositive)
    }

    private static func clamp(_ value: CGFloat, lower: CGFloat, upper: CGFloat) -> CGFloat {
        min(max(value, lower), upper)
    }
}

enum FloatingWindowAnimation {
    static let duration: TimeInterval = 0.14
    static let openingScale: CGFloat = 0.72
}

/// Spec for a mini-window's optional top-leading button (0.0.0.48).
/// The window module renders it; the caller only supplies the icon
/// (own MeanduneAssets asset) and the actions.
struct FloatingWindowLeadingButton {
    let iconName: String
    /// Short press, when no color picking is attached.
    var onTap: (() -> Void)? = nil
    /// When set, the module runs the pipette interaction (hold, drag
    /// with loupe over a window snapshot, release applies the sampled
    /// color here); other input is cancelled during the drag.
    var onColorPicked: ((UIColor) -> Void)? = nil
}

struct FloatingWindowConfiguration {
    let id = UUID()
    // The identifier is stable across presentations; id is only used to
    // restart the opening animation for a genuinely new window.
    let identifier: String
    let title: String
    let size: CGSize
    let direction: FloatingWindowDirection
    // The toolbar supplies its current dock so a generous popup opens into
    // the canvas rather than back toward a left/right screen edge.
    let dockSide: ToolbarDockSide?
    let content: AnyView?
    /// Optional circular button at the window's top-leading corner
    /// (0.0.0.48, owner: the window module shows it when told to, the
    /// caller supplies icon + behavior). Color windows use it as the
    /// pipette: hold + drag over the screen, release applies the
    /// sampled color via `onColorPicked`; a short press shows the
    /// red hint module text instead of doing nothing.
    var leadingButton: FloatingWindowLeadingButton? = nil
    /// Auto-height module feature (0.0.0.49): when true, the window
    /// height follows the content's reported height (plus chrome)
    /// instead of the fixed `size.height`. The content reports via
    /// `FloatingWindowContentHeightKey` on its root view.
    var fluidHeight: Bool = false

    static let standardWidth: CGFloat = 320
    static let defaultSize = CGSize(width: standardWidth, height: 240)

    init(
        identifier: String? = nil,
        title: String,
        size: CGSize = defaultSize,
        direction: FloatingWindowDirection = .generous,
        dockSide: ToolbarDockSide? = nil,
        content: AnyView? = nil,
        leadingButton: FloatingWindowLeadingButton? = nil,
        fluidHeight: Bool = false
    ) {
        self.identifier = identifier ?? title
        self.title = title
        self.size = size
        self.direction = direction
        self.dockSide = dockSide
        self.content = content
        self.leadingButton = leadingButton
        self.fluidHeight = fluidHeight
    }
}

/// Content-reported ideal height for fluid-height windows
/// (0.0.0.49 module feature): the content publishes its root height
/// here; the manager stores it per configuration and the geometry
/// uses it (plus chrome) instead of the fixed height.
struct FloatingWindowContentHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

// One app-wide owner guarantees that presenting another item replaces the
// current mini-window instead of stacking windows. Presenting the same stable
// identifier again toggles it closed. Configuration is retained during the
// reverse animation; only the completion callback removes it.
final class FloatingWindowManager: ObservableObject {
    static let shared = FloatingWindowManager()

    private struct PendingPresentation {
        let configuration: FloatingWindowConfiguration
        let anchorFrame: CGRect
        let window: UIWindow
    }

    @Published private(set) var configuration: FloatingWindowConfiguration?
    @Published private(set) var anchorFrame = CGRect.zero
    @Published private(set) var visibleFrame = CGRect.zero
    @Published private(set) var isDismissing = false
    /// Reported content heights for fluid-height windows, keyed by
    /// configuration id (0.0.0.49). Geometry reads the current
    /// window's entry; stale entries are dropped on show/dismiss.
    @Published private(set) var fluidContentHeights: [UUID: CGFloat] = [:]

    private weak var window: UIWindow?
    /// The frame the host ACTUALLY rendered (window coordinates),
    /// reported back on every host render (0.0.0.46). Classification
    /// prefers it over the anchor-recomputed geometry frame: whatever
    /// the anchor/geometry inputs do on device, the rect users tap
    /// against is the rect they see — render and hit-test cannot
    /// diverge. Geometry remains the fallback until the first report.
    private(set) var renderedBubbleFrame: CGRect?
    private var dismissalWorkItem: DispatchWorkItem?
    private var dismissalGeneration = 0
    private var pendingPresentation: PendingPresentation?
    /// The touch (identity, window point + time) that started the current
    /// dismissal, so the button action of that very same touch cannot
    /// reopen the window when it is released after the dismissal
    /// already finished (press-and-hold on the anchor button). The
    /// identity is the strong check (0.0.0.43): no time/distance limits,
    /// so a stale probe point can never let the same touch reopen.
    private var dismissalStartedForTouch: (identifier: String, point: CGPoint, date: Date, touchID: ObjectIdentifier?)?
    /// Touches (by identity) that began outside the bubble: they already
    /// dismissed at touch-down; tracking only cleans up on release.
    private var touchesBeganOutsideBubble: Set<ObjectIdentifier> = []
    /// Touches that began on the mini window's own close (X) button.
    /// Dismissal is deferred until that touch ends, so the button's press
    /// animation plays to completion instead of vanishing at touch-down.
    private var touchesBeganOnCloseButton: Set<ObjectIdentifier> = []
    /// Touches that began outside the bubble and already closed it at
    /// touch-down. CanvasInteractionView swallows exactly these touches
    /// in hitTest, so the underlying control never receives them: an
    /// outside click closes the window WITHOUT triggering the button
    /// below it (spec since Agent1) and can never reopen/switch the
    /// window from its own release action.
    /// Swallowed-touch identities WITH insertion dates (0.0.0.49):
    /// UITouch objects are recycled by UIKit, so a bare identity set
    /// can match a brand-new touch moments later and swallow a
    /// legitimate tap (the intermittent "input is blocked" report).
    /// Phase + age checks in isSwallowedTouch reject recycled hits.
    private var swallowedTouchIDs: [ObjectIdentifier: Date] = [:]

    private init() {}

    var isVisible: Bool {
        configuration != nil && !isDismissing
    }

    func present(
        _ configuration: FloatingWindowConfiguration,
        anchorFrame: CGRect,
        in window: UIWindow,
        initiatingTouchPoint: CGPoint? = nil,
        initiatingTouchID: ObjectIdentifier? = nil
    ) {
        // Strongest same-touch guard: the touch that began this
        // dismissal (by identity) can never reopen from its release
        // action, however long it was held or wherever its probe
        // frame points. Backstop for the hitTest swallow.
        if let initiatingTouchID,
           let dismissal = dismissalStartedForTouch,
           dismissal.touchID == initiatingTouchID {
            dismissalStartedForTouch = nil
            pendingPresentation = nil
            return
        }
        if let point = initiatingTouchPoint,
           let dismissal = dismissalStartedForTouch,
           dismissal.identifier == configuration.identifier,
           Date().timeIntervalSince(dismissal.date) < 1.0,
           hypot(point.x - dismissal.point.x, point.y - dismissal.point.y) < 120 {
            // Same physical touch that started this dismissal: stay
            // closed instead of reopening from its button action.
            dismissalStartedForTouch = nil
            pendingPresentation = nil
            return
        }
        // An outside-touch dismissal is already animating: this same
        // touch must not reopen/switch from underneath (0.0.0.45).
        // The touch already closed the window at touch-down; a
        // present() arriving from its release (any identifier) is the
        // reopen path that made outside taps read as "does not close".
        // Explicit programmatic opens after the animation are unaffected
        // (isDismissing is false again by then).
        if isDismissing, dismissalStartedForTouch != nil {
            pendingPresentation = nil
            return
        }
        if let current = self.configuration {
            if current.identifier == configuration.identifier {
                if isDismissing {
                    // Already closing (e.g. an outside touch dismissed it
                    // at touch-down, then this same tap's action toggles):
                    // stay closed instead of reversing the dismissal,
                    // which made anchor taps appear to do nothing.
                    pendingPresentation = nil
                } else {
                    dismiss()
                }
                return
            }
            // Replacing a window is a close path too: animate the old one out,
            // then show the requested configuration from the completion.
            pendingPresentation = PendingPresentation(
                configuration: configuration,
                anchorFrame: anchorFrame,
                window: window
            )
            beginDismissal()
            return
        }
        show(configuration, anchorFrame: anchorFrame, in: window)
    }

    private func show(
        _ configuration: FloatingWindowConfiguration,
        anchorFrame: CGRect,
        in window: UIWindow
    ) {
        cancelDismissal()
        pendingPresentation = nil
        dismissalStartedForTouch = nil
        if self.window !== window {
            visibleFrame = .zero
        }
        // Drop fluid-height reports of any previous window.
        fluidContentHeights = fluidContentHeights.filter { $0.key == configuration.id }
        self.configuration = configuration
        self.anchorFrame = anchorFrame
        self.window = window
        isDismissing = false
    }

    func updateRenderedBubbleFrame(_ frame: CGRect?) {
        guard renderedBubbleFrame != frame else { return }
        renderedBubbleFrame = frame
    }

    func updateVisibleFrame(_ frame: CGRect) {
        guard frame.width > 0, frame.height > 0, visibleFrame != frame else { return }
        visibleFrame = frame
    }

    /// Stores a fluid-height content report for the CURRENT window
    /// (content cannot know its configuration id; reports only ever
    /// come from the visible window's own content view).
    func reportContentHeight(_ height: CGFloat) {
        guard height > 0, let configurationID = configuration?.id,
              fluidContentHeights[configurationID] != height else { return }
        fluidContentHeights[configurationID] = height
    }

    // Outside touches and explicit toggles use the reverse animation. Scene
    // disconnect is different: its window is already being torn down, so it
    // uses dismissImmediately() instead of leaving a timed animation behind.
    func dismiss() {
        pendingPresentation = nil
        beginDismissal()
    }

    func dismissImmediately() {
        dismissalGeneration += 1
        dismissalWorkItem?.cancel()
        dismissalWorkItem = nil
        pendingPresentation = nil
        dismissalStartedForTouch = nil
        touchesBeganOutsideBubble.removeAll()
        touchesBeganOnCloseButton.removeAll()
        swallowedTouchIDs.removeAll()
        renderedBubbleFrame = nil
        if let dismissedID = configuration?.id {
            fluidContentHeights.removeValue(forKey: dismissedID)
        }
        configuration = nil
        anchorFrame = .zero
        visibleFrame = .zero
        window = nil
        isDismissing = false
    }

    private func beginDismissal() {
        guard configuration != nil, !isDismissing else { return }
        isDismissing = true
        dismissalGeneration += 1
        let generation = dismissalGeneration
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self, self.dismissalGeneration == generation else { return }
            self.finishDismissal()
        }
        dismissalWorkItem = workItem
        // The host removes the view only after FloatingWindow's reverse
        // scale/opacity animation has had time to finish.
        DispatchQueue.main.asyncAfter(
            deadline: .now() + FloatingWindowAnimation.duration + 0.05,
            execute: workItem
        )
    }

    private func cancelDismissal() {
        dismissalGeneration += 1
        dismissalWorkItem?.cancel()
        dismissalWorkItem = nil
        isDismissing = false
    }

    private func finishDismissal() {
        dismissalWorkItem = nil
        touchesBeganOutsideBubble.removeAll()
        touchesBeganOnCloseButton.removeAll()
        configuration = nil
        anchorFrame = .zero
        visibleFrame = .zero
        renderedBubbleFrame = nil
        if let dismissedID = configuration?.id {
            fluidContentHeights.removeValue(forKey: dismissedID)
        }
        // A finished dismissal must not leave its touch identity
        // behind: UITouch ObjectIdentifiers can be RECYCLED by a new
        // touch after deallocation, and a stale record would then
        // block a legitimate later present() (0.0.0.46).
        dismissalStartedForTouch = nil
        window = nil
        isDismissing = false
        if let pending = pendingPresentation {
            self.pendingPresentation = nil
            show(
                pending.configuration,
                anchorFrame: pending.anchorFrame,
                in: pending.window
            )
        }
    }

    /// The ONE bubble rect for every inside/outside/X-button decision:
    /// computed from the stored anchor + configuration + CURRENT window
    /// bounds with the exact FloatingWindowGeometry.frame function the
    /// host renders with (the host's container is the full window at
    /// origin zero, so window-coordinate anchor in = window-coordinate
    /// frame out, identical to the drawn bubble). No probe rect and no
    /// coordinate-conversion chain: it cannot drift, cannot be
    /// window-sized, and cannot disagree between nets — there is only
    /// this rect, read by the single hitTest began-net. Rotation/resize
    /// is handled automatically because window.bounds is read live.
    private func bubbleFrameForHitTesting() -> CGRect? {
        if let renderedBubbleFrame { return renderedBubbleFrame }
        guard let configuration, let window else { return nil }
        return FloatingWindowGeometry.frame(
            for: configuration,
            anchor: anchorFrame,
            container: window.bounds.size,
            contentHeight: fluidContentHeights[configuration.id]
        )
    }

    /// The bubble rect in window coordinates — the single source for
    /// BOTH the rendered bubble (FloatingWindowHost positions from
    /// this value) and every inside/outside decision
    /// (CanvasInteractionView pass-through + dismissal nets). Render
    /// and classification therefore cannot diverge, whatever the
    /// host container's origin happens to be.
    var currentBubbleFrame: CGRect? {
        bubbleFrameForHitTesting()
    }

    /// The LiquidGlassCloseButton sits in the bubble's top-trailing corner:
    /// 36pt button with 10pt top / 12pt trailing padding (see FloatingWindow).
    private func closeButtonFrame(for bubble: CGRect) -> CGRect {
        CGRect(
            x: bubble.maxX - 12 - 36,
            y: bubble.minY + 10,
            width: 36,
            height: 36
        )
    }

    func isInCloseButton(_ point: CGPoint) -> Bool {
        guard let frame = bubbleFrameForHitTesting() else { return false }
        // Generous zone around the rendered X button (36pt + 10pt
        // tolerance each side): a touch beginning anywhere in the
        // bubble's top-trailing corner defers closing to touch-end.
        return closeButtonFrame(for: frame).insetBy(dx: -10, dy: -10).contains(point)
    }

    private func bubbleOrTailContains(_ point: CGPoint) -> Bool {
        guard let frame = bubbleFrameForHitTesting() else { return false }
        let direction = FloatingWindowGeometry.tailDirection(
            for: frame,
            anchor: anchorFrame
        )
        return frame.contains(point) || FloatingWindowTailGeometry.contains(
            point,
            for: frame,
            anchor: anchorFrame,
            direction: direction
        )
    }

    /// Touch-aware dismissal entry (called from the app-level and window
    /// sendEvent taps for every touch that begins):
    /// - begins on the close button: remember the touch, dismiss on its end.
    /// - begins anywhere else outside the bubble: dismiss immediately.
    /// - begins inside the bubble: nothing.
    func touchBegan(_ touch: UITouch, at point: CGPoint, in window: UIWindow) {
        guard configuration != nil else { return }
        let identifier = ObjectIdentifier(touch)
        if isInCloseButton(point) {
            touchesBeganOnCloseButton.insert(identifier)
            return
        }
        if bubbleOrTailContains(point) { return }
        touchesBeganOutsideBubble.insert(identifier)
        // Outside input closes WITH the reverse animation (owner,
        // 0.0.0.43: "keine Schließanimation mehr!" was a .42
        // regression). What broke closing before was never the
        // animation itself but the same touch still reaching a
        // toolbar button and reopening/switching from its release
        // action. That path is now closed twice: this touch is
        // swallowed in hitTest (land as no-op, press feedback still
        // plays via the probe session), and present() refuses the
        // identical touch by identity as a backstop.
        let now = Date()
        swallowedTouchIDs = swallowedTouchIDs.filter { now.timeIntervalSince($0.value) < 2.0 }
        swallowedTouchIDs[identifier] = now
        dismissalStartedForTouch = (configuration!.identifier, point, Date(), identifier)
        dismiss()
    }

    /// True for touches that began outside the bubble and closed it:
    /// CanvasInteractionView returns itself for them, so they land as
    /// no-ops instead of activating whatever control sits underneath.
    func isSwallowedTouch(_ touch: UITouch) -> Bool {
        guard let insertedAt = swallowedTouchIDs[ObjectIdentifier(touch)] else { return false }
        let age = Date().timeIntervalSince(insertedAt)
        if touch.phase == .began {
            // Only the very dispatch that inserted this entry (the
            // same touch-begin event, milliseconds later) may swallow
            // at .began. A .began touch matching an older entry is a
            // RECYCLED UITouch identity — swallowing it would block
            // legitimate new taps (intermittent dead input, 0.0.0.49).
            return age < 0.25
        }
        return age < 2.0
    }

    func touchEnded(_ touch: UITouch, at point: CGPoint, in window: UIWindow) {
        let identifier = ObjectIdentifier(touch)
        swallowedTouchIDs.removeValue(forKey: identifier)
        touchesBeganOutsideBubble.remove(identifier)
        if touchesBeganOnCloseButton.remove(identifier) != nil {
            // Input on the X button has ended: only now does the mini
            // window close (the button's own release action then no-ops).
            dismiss()
        }
        // NO release-outside net (0.0.0.47, owner spec): a window may
        // close ONLY when the input STARTED outside (touchBegan) or
        // on the X button (deferred above). A touch that began inside
        // and is dragged out must NOT close on release — the old
        // 0.0.0.41 end-net violated exactly that.
    }

    func touchCancelled(_ touch: UITouch) {
        let identifier = ObjectIdentifier(touch)
        swallowedTouchIDs.removeValue(forKey: identifier)
        touchesBeganOutsideBubble.remove(identifier)
        touchesBeganOnCloseButton.remove(identifier)
    }

    func contains(_ point: CGPoint, in window: UIWindow) -> Bool {
        guard configuration != nil else { return false }
        return bubbleOrTailContains(point)
    }
}

enum FloatingWindowGeometry {
    static let gap: CGFloat = 10
    static let margin: CGFloat = 8
    /// Bubble chrome around fluid content (0.0.0.49): 18pt title top
    /// padding + ~22pt title line + 16pt content top + 16pt content
    /// bottom + slack, slightly overestimated so content never clips.
    static let fluidChromeHeight: CGFloat = 84
    static let minimumFluidHeight: CGFloat = 150

    static func frame(
        for configuration: FloatingWindowConfiguration,
        anchor: CGRect,
        container: CGSize,
        contentHeight: CGFloat? = nil
    ) -> CGRect {
        let horizontalMargin = min(margin, container.width / 2)
        let verticalMargin = min(margin, container.height / 2)
        let maxWidth = max(0, container.width - (2 * horizontalMargin))
        let maxHeight = max(0, container.height - (2 * verticalMargin))
        // Fluid height (0.0.0.49 module): a fluid window follows its
        // content's reported height (clamped to the container) instead
        // of the fixed height; until the first report it uses the
        // configured height.
        var desiredHeight = configuration.size.height
        if configuration.fluidHeight, let contentHeight, contentHeight > 0 {
            desiredHeight = min(
                max(contentHeight + fluidChromeHeight, minimumFluidHeight),
                maxHeight
            )
        }
        let size = CGSize(
            width: min(configuration.size.width, maxWidth),
            height: min(desiredHeight, maxHeight)
        )
        // The window itself does not fit the app window (multitasking
        // slide-over smaller than the bubble): filling the whole app
        // edge-to-edge beats a clipped bubble. The view renders this
        // frame without margin, border, shadow or tail, and (0.0.0.49)
        // never stretches content wider than the desired width.
        if configuration.size.width > maxWidth || desiredHeight > maxHeight {
            return CGRect(origin: .zero, size: container)
        }
        let direction = resolvedDirection(
            configuration.direction,
            dockSide: configuration.dockSide,
            anchor: anchor,
            size: size,
            container: container
        )

        var x = anchor.midX - size.width / 2
        var y = anchor.midY - size.height / 2
        switch direction {
        case .top:
            y = anchor.minY - gap - size.height
        case .bottom:
            y = anchor.maxY + gap
        case .leading:
            x = anchor.minX - gap - size.width
            y = anchor.midY - size.height / 2
        case .trailing:
            x = anchor.maxX + gap
            y = anchor.midY - size.height / 2
        case .generous:
            break
        }

        // NO displaced-to-fullscreen fallback (0.0.0.49, owner): a
        // tall window anchored low on a side-docked bar used to go
        // edge-to-edge fullscreen. Instead the desired rect is simply
        // CLAMPED into the margins below — the bubble stays a bubble
        // (shifted up/over) whenever the window itself fits the app
        // window; fullscreen is only for windows larger than the app
        // window (handled above).

        x = clamp(
            x,
            lower: horizontalMargin,
            upper: max(horizontalMargin, container.width - horizontalMargin - size.width)
        )
        y = clamp(
            y,
            lower: verticalMargin,
            upper: max(verticalMargin, container.height - verticalMargin - size.height)
        )
        return CGRect(origin: CGPoint(x: x, y: y), size: size)
    }

    static func tailDirection(
        for frame: CGRect,
        anchor: CGRect
    ) -> FloatingWindowTailDirection {
        if frame.maxY < anchor.minY { return .bottom }
        if frame.minY > anchor.maxY { return .top }
        if frame.maxX < anchor.minX { return .trailing }
        if frame.minX > anchor.maxX { return .leading }
        let distances = [
            (FloatingWindowTailDirection.top, abs(frame.minY - anchor.minY)),
            (FloatingWindowTailDirection.bottom, abs(frame.maxY - anchor.maxY)),
            (FloatingWindowTailDirection.leading, abs(frame.minX - anchor.minX)),
            (FloatingWindowTailDirection.trailing, abs(frame.maxX - anchor.maxX))
        ]
        if let nearest = distances.min(by: { $0.1 < $1.1 }) {
            return nearest.0
        }
        return .bottom
    }

    private static func resolvedDirection(
        _ requested: FloatingWindowDirection,
        dockSide: ToolbarDockSide?,
        anchor: CGRect,
        size: CGSize,
        container: CGSize
    ) -> FloatingWindowDirection {
        guard case .generous = requested else { return requested }
        // A vertical toolbar has its usable space beside it, not above/below.
        // Choose the inward horizontal direction; this also gives the tail the
        // correct left/right orientation through the resulting frame.
        switch dockSide {
        case .some(.leading): return .trailing
        case .some(.trailing): return .leading
        case .some(.top), .some(.bottom), nil: break
        }
        let above = anchor.minY - gap - margin
        let below = container.height - anchor.maxY - gap - margin
        if below >= size.height || below >= above { return .bottom }
        return .top
    }

    private static func clamp(_ value: CGFloat, lower: CGFloat, upper: CGFloat) -> CGFloat {
        min(max(value, lower), upper)
    }
}

struct FloatingWindowHost: View {
    @ObservedObject var contentState: ContentAreaState
    @ObservedObject private var manager: FloatingWindowManager

    init(contentState: ContentAreaState) {
        self.contentState = contentState
        self.manager = .shared
    }

    var body: some View {
        GeometryReader { proxy in
            if let configuration = manager.configuration {
                // Fallback origin is ZERO, never .global: .global is
                // screen coordinates, which differ from window
                // coordinates exactly in floating windows (the mode
                // the owner uses most) and would shift the rendered
                // bubble away from its hit-test rect. The host fills
                // the window, so window coords == host-local coords.
                let visibleFrame = contentState.frameInWindow == .zero
                    ? CGRect(origin: .zero, size: proxy.size)
                    : contentState.frameInWindow
                let anchor = manager.anchorFrame.offsetBy(
                    dx: -visibleFrame.minX,
                    dy: -visibleFrame.minY
                )
                // Render from the manager's single bubble rect (window
                // coordinates -> proxy-local), so the drawn bubble and
                // the hit-test rect are identical by construction.
                // The geometry fallback only covers hosts without a
                // real window (previews).
                let frame = manager.currentBubbleFrame?
                    .offsetBy(dx: -visibleFrame.minX, dy: -visibleFrame.minY)
                    ?? FloatingWindowGeometry.frame(
                        for: configuration,
                        anchor: anchor,
                        container: proxy.size,
                        contentHeight: manager.fluidContentHeights[configuration.id]
                    )
                FloatingWindow(
                    configuration: configuration,
                    frame: frame,
                    anchorFrame: anchor,
                    dismissing: manager.isDismissing,
                    fullBleed: frame.width >= proxy.size.width - 0.5
                        && frame.height >= proxy.size.height - 0.5
                        && frame.minX <= 0.5 && frame.minY <= 0.5
                )
                .position(x: frame.midX, y: frame.midY)
                .id(configuration.id)
                .zIndex(3000)
                // Report the RENDERED bubble rect in window coords so
                // dismissal classification uses exactly what is drawn
                // (0.0.0.46) — proxy-local + visibleFrame.min == window.
                .onAppear {
                    manager.updateRenderedBubbleFrame(
                        frame.offsetBy(dx: visibleFrame.minX, dy: visibleFrame.minY)
                    )
                }
                .onChange(of: frame) { newFrame in
                    manager.updateRenderedBubbleFrame(
                        newFrame.offsetBy(dx: visibleFrame.minX, dy: visibleFrame.minY)
                    )
                }
                // NOTE: the dismissal rect is computed in the manager
                // from anchor + configuration + window bounds with the
                // same geometry function used above — one rect, no probe.
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .zIndex(3000)
        .background(
            ContentFrameObserver { frame in
                if contentState.frameInWindow != frame {
                    contentState.frameInWindow = frame
                }
                manager.updateVisibleFrame(frame)
            }
            .allowsHitTesting(false)
        )
        .onAppear {
            manager.updateVisibleFrame(contentState.frameInWindow)
        }
        .onChange(of: contentState.frameInWindow) { frame in
            manager.updateVisibleFrame(frame)
        }
    }
}

struct LiquidGlassCloseButton: View {
    private static let buttonSize: CGFloat = 36
    private static let closeIconSize: CGFloat = 26

    @Environment(\.colorScheme) private var colorScheme
    @State private var hovered = false
    @StateObject private var interactionTarget = ToolbarInteractionTarget(
        hapticStyle: .impact,
        impactIntensity: 0.35,
        releaseImpactIntensity: 0.15,
        allowsInsideFloatingWindow: true,
        cancelsOnMove: false
    )

    private var closeIcon: some View {
        ZStack {
            Image("kreuz")
                .renderingMode(.template)
                .resizable()
                .frame(width: Self.closeIconSize, height: Self.closeIconSize)
                .foregroundStyle(ToolbarColors.icon(for: colorScheme))
        }
        // The glass style uses the label's ideal size. Establish the full
        // circle here so the native material and hit area actually grow;
        // merely offsetting a small button would not satisfy the request.
        .frame(width: Self.buttonSize, height: Self.buttonSize)
        .contentShape(Circle())
    }

    @ViewBuilder
    private var nativeButton: some View {
        if #available(iOS 26.0, *) {
            Button {
                FloatingWindowManager.shared.dismiss()
            } label: {
                closeIcon
            }
            .labelStyle(.iconOnly)
            // Let the system own the material, shape and press animation.
            // Adding glassEffect or a custom clip here creates a second shape.
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .frame(width: Self.buttonSize, height: Self.buttonSize)
        } else {
            Button {
                FloatingWindowManager.shared.dismiss()
            } label: {
                closeIcon
            }
            .buttonStyle(.plain)
            .frame(width: Self.buttonSize, height: Self.buttonSize)
            .contentShape(Circle())
            .background(
                Circle()
                    .fill(colorScheme == .dark
                        ? Color.white.opacity(hovered ? 0.30 : 0.16)
                        : Color.gray.opacity(hovered ? 0.30 : 0.16))
            )
        }
    }

    var body: some View {
        ZStack {
            nativeButton
                .scaleEffect(hovered ? 1.12 : 1)
                .accessibilityLabel("Fenster schließen")

            // This transparent probe only supplies input geometry and haptics.
            // It does not implement a second visual or magnetic animation.
            ToolbarInteractionProbe(
                target: interactionTarget,
                size: CGSize(width: Self.buttonSize, height: Self.buttonSize)
            )
            .frame(width: Self.buttonSize, height: Self.buttonSize)
            .allowsHitTesting(false)
        }
        .frame(width: Self.buttonSize, height: Self.buttonSize)
        .onHover { hovering in
            withAnimation(.spring(response: 0.24, dampingFraction: 0.70)) {
                hovered = hovering
            }
        }
        .animation(.spring(response: 0.24, dampingFraction: 0.70), value: hovered)
        .onDisappear {
            interactionTarget.end()
        }
    }
}

/// Hit shape matching the render: rounded bubble corners, or the
/// full rectangle in edge-to-edge (full-bleed) presentation.
private struct BubbleContentShapeModifier: ViewModifier {
    let fullBleed: Bool
    func body(content: Content) -> some View {
        if fullBleed {
            content.contentShape(Rectangle())
        } else {
            content.contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }
}

struct FloatingWindow: View {
    let configuration: FloatingWindowConfiguration
    let frame: CGRect
    let anchorFrame: CGRect
    let dismissing: Bool
    /// Edge-to-edge app filling (no room for a bubble beside its
    /// anchor, 0.0.0.47): no rounded corners, border, shadow or tail.
    var fullBleed: Bool = false

    init(
        configuration: FloatingWindowConfiguration,
        frame: CGRect,
        anchorFrame: CGRect,
        dismissing: Bool = false,
        fullBleed: Bool = false
    ) {
        self.configuration = configuration
        self.frame = frame
        self.anchorFrame = anchorFrame
        self.dismissing = dismissing
        self.fullBleed = fullBleed
    }

    @Environment(\.colorScheme) private var colorScheme
    @State private var appeared = false

    private var tailDirection: FloatingWindowTailDirection {
        FloatingWindowGeometry.tailDirection(for: frame, anchor: anchorFrame)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if fullBleed {
                Rectangle()
                    .fill(bubbleBackground)
                    .frame(width: frame.width, height: frame.height)
            } else {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(bubbleBackground)
                    .frame(width: frame.width, height: frame.height)
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(bubbleBorder, lineWidth: 1)
                    .frame(width: frame.width, height: frame.height)

                // Fill and outline share the exact right-isosceles geometry. The
                // small background-colored cover hides only the bubble rim at the
                // join; it does not change the triangle or leave a base seam.
                FloatingWindowTail(direction: tailDirection)
                    .fill(bubbleBackground)
                    .frame(width: tailSize.width, height: tailSize.height)
                    .offset(tailOrigin)
                tailAttachment
                FloatingWindowTailOutline(direction: tailDirection)
                    .stroke(bubbleBorder, lineWidth: 1)
                    .frame(width: tailSize.width, height: tailSize.height)
                    .offset(tailOrigin)
            }
        }
        .frame(width: frame.width, height: frame.height)
        .shadow(
            color: colorScheme == .dark
                ? Color.black.opacity(0.35)
                : Color.black.opacity(0.14),
            radius: fullBleed ? 0 : 12,
            x: 0,
            y: fullBleed ? 0 : 5
        )
        .modifier(BubbleContentShapeModifier(fullBleed: fullBleed))
        .overlay(alignment: .top) {
            VStack(spacing: 0) {
                Text(configuration.title)
                    .font(AppTypography.floatingWindowTitleFont(size: 18, emphasized: false))
                    .foregroundStyle(ToolbarColors.icon(for: colorScheme))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.horizontal, 88)
                    .padding(.top, 18)
                if let content = configuration.content {
                    // Content clearance (0.0.0.45, raised again
                    // 0.0.0.47: contents may sit a bit higher):
                    // 20pt sides, 16pt below the title, 16pt bottom
                    // (the X occupies the top-trailing ~48pt).
                    content
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                        .padding(.bottom, 16)
                        // Small app windows (0.0.0.49, owner): an
                        // edge-to-edge window never stretches its
                        // content wider than the window's desired
                        // width — when the app window is wider than
                        // the content, the content stays normal-sized
                        // and centered with spacing on both sides.
                        .frame(
                            width: fullBleed
                                ? min(frame.width, configuration.size.width)
                                : frame.width,
                            alignment: .top
                        )
                        .frame(maxHeight: .infinity, alignment: .top)
                } else {
                    Spacer(minLength: 0)
                }
            }
            .frame(width: frame.width, height: frame.height)
            .padding(.bottom, 8)
        }
        .overlay(alignment: .topTrailing) {
            LiquidGlassCloseButton()
                .padding(.top, 10)
                .padding(.trailing, 12)
        }
        .overlay(alignment: .topLeading) {
            if let leading = configuration.leadingButton {
                PipetteButtonRepresentable(spec: leading)
                    .frame(width: 36, height: 36)
                    .padding(.top, 10)
                    .padding(.leading, 12)
            }
        }
        // Full-bleed windows only crossfade in (0.0.0.48) — no size
        // animation; bubbles keep the opening scale.
        .scaleEffect(fullBleed ? 1 : (appeared ? 1 : FloatingWindowAnimation.openingScale), anchor: animationAnchor)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(.easeOut(duration: FloatingWindowAnimation.duration)) {
                appeared = !dismissing
            }
        }
        .onChange(of: dismissing) { dismissing in
            // Every manager dismissal keeps this view alive until this reverse
            // animation has completed; no close path removes it immediately.
            withAnimation(.easeOut(duration: FloatingWindowAnimation.duration)) {
                appeared = !dismissing
            }
        }
        .accessibilityLabel(configuration.title)
    }

    private var bubbleBackground: Color {
        colorScheme == .dark
            ? Color(red: 0.16, green: 0.17, blue: 0.19)
            : Color(red: 0.995, green: 0.995, blue: 0.99)
    }

    private var bubbleBorder: Color {
        colorScheme == .dark
            ? Color.gray.opacity(0.65)
            : Color.gray.opacity(0.48)
    }

    private var tailSize: CGSize {
        FloatingWindowTailGeometry.size(for: tailDirection)
    }

    private var tailOrigin: CGSize {
        FloatingWindowTailGeometry.origin(
            for: frame,
            anchor: anchorFrame,
            direction: tailDirection
        )
    }

    private var tailAttachmentSize: CGSize {
        let thickness = FloatingWindowTailGeometry.attachmentCoverThickness
        switch tailDirection {
        case .top, .bottom:
            return CGSize(width: tailSize.width, height: thickness)
        case .leading, .trailing:
            return CGSize(width: thickness, height: tailSize.height)
        }
    }

    private var tailAttachmentOrigin: CGSize {
        let thickness = FloatingWindowTailGeometry.attachmentCoverThickness
        switch tailDirection {
        case .top:
            return CGSize(width: tailOrigin.width, height: -thickness / 2)
        case .bottom:
            return CGSize(width: tailOrigin.width, height: frame.height - thickness / 2)
        case .leading:
            return CGSize(width: -thickness / 2, height: tailOrigin.height)
        case .trailing:
            return CGSize(width: frame.width - thickness / 2, height: tailOrigin.height)
        }
    }

    private var tailAttachment: some View {
        Rectangle()
            .fill(bubbleBackground)
            .frame(width: tailAttachmentSize.width, height: tailAttachmentSize.height)
            .offset(tailAttachmentOrigin)
            .allowsHitTesting(false)
    }

    private var animationAnchor: UnitPoint {
        let tailCenterX = tailOrigin.width + tailSize.width / 2
        let tailCenterY = tailOrigin.height + tailSize.height / 2
        switch tailDirection {
        case .top:
            return UnitPoint(x: normalized(tailCenterX, total: frame.width), y: 0)
        case .bottom:
            return UnitPoint(x: normalized(tailCenterX, total: frame.width), y: 1)
        case .leading:
            return UnitPoint(x: 0, y: normalized(tailCenterY, total: frame.height))
        case .trailing:
            return UnitPoint(x: 1, y: normalized(tailCenterY, total: frame.height))
        }
    }

    private func normalized(_ value: CGFloat, total: CGFloat) -> CGFloat {
        guard total > 0 else { return 0.5 }
        return clamp(value / total, lower: 0, upper: 1)
    }

    private func clamp(_ value: CGFloat, lower: CGFloat, upper: CGFloat) -> CGFloat {
        min(max(value, lower), upper)
    }
}

func floatingTailPoints(
    direction: FloatingWindowTailDirection,
    in rect: CGRect
) -> (CGPoint, CGPoint, CGPoint) {
    switch direction {
    case .top:
        return (
            CGPoint(x: rect.minX, y: rect.maxY),
            CGPoint(x: rect.midX, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.maxY)
        )
    case .bottom:
        return (
            CGPoint(x: rect.minX, y: rect.minY),
            CGPoint(x: rect.midX, y: rect.maxY),
            CGPoint(x: rect.maxX, y: rect.minY)
        )
    case .leading:
        return (
            CGPoint(x: rect.maxX, y: rect.minY),
            CGPoint(x: rect.minX, y: rect.midY),
            CGPoint(x: rect.maxX, y: rect.maxY)
        )
    case .trailing:
        return (
            CGPoint(x: rect.minX, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.midY),
            CGPoint(x: rect.minX, y: rect.maxY)
        )
    }
}

struct FloatingWindowTail: Shape {
    let direction: FloatingWindowTailDirection

    func path(in rect: CGRect) -> Path {
        let points = floatingTailPoints(direction: direction, in: rect)
        var path = Path()
        path.move(to: points.0)
        path.addLine(to: points.1)
        path.addLine(to: points.2)
        path.closeSubpath()
        return path
    }
}

struct FloatingWindowTailOutline: Shape {
    let direction: FloatingWindowTailDirection

    func path(in rect: CGRect) -> Path {
        let points = floatingTailPoints(direction: direction, in: rect)
        var path = Path()
        path.move(to: points.0)
        path.addLine(to: points.1)
        path.addLine(to: points.2)
        // Deliberately no closing line: the bubble rim is covered by the tail
        // fill, and a base stroke would look like a seam.
        return path
    }
}


    // MARK: - Optional leading button + pipette (0.0.0.48)

/// Circular glass button hosting the pipette interaction. Short press
/// shows the red hint; hold + drag runs the loupe over a window
/// snapshot and applies the sampled color on release. Other input is
/// cancelled by the long-press recognizer while pipetting.
private final class PipetteButtonView: UIView, UIGestureRecognizerDelegate {
    var onTap: (() -> Void)?
    var onColorPicked: ((UIColor) -> Void)?

    // Real Liquid Glass like the X button (0.0.0.49, owner): on
    // iOS 26 the system glass effect; older systems fall back to the
    // material blur (same fallback as LiquidGlassCloseButton).
    private let blurView: UIVisualEffectView = {
        if #available(iOS 26.0, *) {
            UIVisualEffectView(effect: UIGlassEffect(style: .regular))
        } else {
            UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial))
        }
    }()
    private let iconView = UIImageView()
    private var longPress: UILongPressGestureRecognizer?
    private var tapGesture: UITapGestureRecognizer?
    private var shortTapGesture: UITapGestureRecognizer?
    private var snapshot: UIImage?
    private var loupe: UIView?
    private var loupeImageView: UIImageView?
    private var loupeRing: UIView?
    private var pressStartInWindow: CGPoint = .zero
    private var pipetteActive = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.cornerRadius = 18
        layer.masksToBounds = true
        layer.borderWidth = 0.5
        layer.borderColor = UIColor.white.withAlphaComponent(0.35).cgColor
        blurView.frame = bounds
        blurView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(blurView)
        iconView.contentMode = .scaleAspectFit
        iconView.tintColor = .label
        addSubview(iconView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) wird nicht verwendet") }

    override func layoutSubviews() {
        super.layoutSubviews()
        iconView.frame = bounds.insetBy(dx: 8, dy: 8)
    }

    private var configuredSignature: String?

    func configure(iconName: String, onTap: (() -> Void)?, onColorPicked: ((UIColor) -> Void)?) {
        self.onTap = onTap
        self.onColorPicked = onColorPicked
        // SwiftUI updateUIView runs often; only rebuild recognizers
        // when the mode/icon actually changed (never mid-press).
        let signature = iconName + "|" + (onColorPicked != nil ? "pick" : "tap")
        guard signature != configuredSignature else { return }
        configuredSignature = signature
        iconView.image = UIImage(named: iconName)?.withRenderingMode(.alwaysTemplate)
        if let longPress { removeGestureRecognizer(longPress); self.longPress = nil }
        if let tapGesture { removeGestureRecognizer(tapGesture); self.tapGesture = nil }
        if let shortTapGesture { removeGestureRecognizer(shortTapGesture); self.shortTapGesture = nil }
        if onColorPicked != nil {
            let recognizer = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
            recognizer.minimumPressDuration = 0.22
            recognizer.cancelsTouchesInView = true
            recognizer.delegate = self
            addGestureRecognizer(recognizer)
            longPress = recognizer
            // Short tap (never reaches the long-press): shows the red
            // hint (0.0.0.49 — a quick click used to show nothing
            // because the long-press simply failed silently).
            let shortTap = UITapGestureRecognizer(target: self, action: #selector(handleHintTap))
            shortTap.require(toFail: recognizer)
            shortTap.delegate = self
            addGestureRecognizer(shortTap)
            shortTapGesture = shortTap
        } else {
            let recognizer = UITapGestureRecognizer(target: self, action: #selector(handleTap))
            recognizer.delegate = self
            addGestureRecognizer(recognizer)
            tapGesture = recognizer
        }
    }

    @objc private func handleTap() { onTap?() }

    @objc private func handleHintTap() { showHint() }

    private func showHint() {
        guard let window else { return }
        let anchor = convert(bounds, to: window)
        RedHintPresenter.show(
            in: window,
            text: "Halte mich gedrückt!",
            near: anchor
        )
    }

    @objc private func handleLongPress(_ recognizer: UILongPressGestureRecognizer) {
        guard let window else { return }
        let location = recognizer.location(in: window)
        switch recognizer.state {
        case .began:
            pressStartInWindow = location
            snapshot = Self.capture(window)
            pipetteActive = false
        case .changed:
            if !pipetteActive {
                let distance = hypot(location.x - pressStartInWindow.x,
                                     location.y - pressStartInWindow.y)
                guard distance > 14 else { return }
                pipetteActive = true
                installLoupe(in: window)
            }
            updateLoupe(at: location, in: window)
        case .ended, .cancelled, .failed:
            if pipetteActive, let snapshot {
                if let color = Self.sample(snapshot, at: location, windowBounds: window.bounds) {
                    onColorPicked?(color)
                }
            } else if recognizer.state == .ended {
                // Hold without dragging: the red hint.
                showHint()
            }
            cleanupPipette()
        default:
            break
        }
    }

    /// Magnifier loupe (0.0.0.49 rebuild, owner: the old solid-color
    /// disc read as cheap): a circular lens showing the window
    /// snapshot MAGNIFIED around the touch point, a center mark and
    /// an inner ring tinted with the sampled color.
    private static let loupeDiameter: CGFloat = 84
    private static let loupeZoom: CGFloat = 2.5

    private func installLoupe(in window: UIWindow) {
        let diameter = Self.loupeDiameter
        let container = UIView(frame: CGRect(x: 0, y: 0, width: diameter, height: diameter))
        container.layer.cornerRadius = diameter / 2
        container.layer.masksToBounds = true
        container.layer.borderWidth = 1.5
        container.layer.borderColor = UIColor.white.withAlphaComponent(0.85).cgColor
        container.layer.shadowColor = UIColor.black.cgColor
        container.layer.shadowOpacity = 0.35
        container.layer.shadowRadius = 8
        container.layer.shadowOffset = CGSize(width: 0, height: 3)
        container.backgroundColor = .black
        container.isUserInteractionEnabled = false
        if let snapshot {
            let imageView = UIImageView(image: snapshot)
            imageView.contentMode = .scaleToFill
            imageView.frame = CGRect(origin: .zero, size: snapshot.size)
            container.addSubview(imageView)
            loupeImageView = imageView
        }
        // Center mark.
        let dot = UIView(frame: CGRect(
            x: diameter / 2 - 2.5, y: diameter / 2 - 2.5, width: 5, height: 5
        ))
        dot.layer.cornerRadius = 2.5
        dot.backgroundColor = .white
        dot.layer.borderWidth = 1
        dot.layer.borderColor = UIColor.black.cgColor
        container.addSubview(dot)
        // Ring tinted with the sampled color.
        let ring = UIView(frame: container.bounds.insetBy(dx: 3, dy: 3))
        ring.layer.cornerRadius = (diameter - 6) / 2
        ring.layer.borderWidth = 3
        ring.layer.borderColor = UIColor.white.cgColor
        container.addSubview(ring)
        loupeRing = ring
        window.addSubview(container)
        loupe = container
    }

    private func updateLoupe(at point: CGPoint, in window: UIWindow) {
        guard let loupe, let snapshot, let imageView = loupeImageView else { return }
        let diameter = Self.loupeDiameter
        let zoom = Self.loupeZoom
        // Window point -> snapshot point (both in points), then keep
        // that point centered under the lens center at zoom scale.
        let mapped = CGPoint(
            x: window.bounds.width > 0
                ? point.x / window.bounds.width * snapshot.size.width : 0,
            y: window.bounds.height > 0
                ? point.y / window.bounds.height * snapshot.size.height : 0
        )
        imageView.frame = CGRect(
            x: diameter / 2 - mapped.x * zoom,
            y: diameter / 2 - mapped.y * zoom,
            width: snapshot.size.width * zoom,
            height: snapshot.size.height * zoom
        )
        if let color = Self.sample(snapshot, at: point, windowBounds: window.bounds) {
            loupeRing?.layer.borderColor = color.cgColor
        }
        let radius = diameter / 2
        let clampedX = min(max(point.x, radius + 4), max(radius + 4, window.bounds.width - radius - 4))
        let clampedY = min(max(point.y - radius - 18, radius + 4), max(radius + 4, window.bounds.height - radius - 4))
        loupe.center = CGPoint(x: clampedX, y: clampedY)
    }

    private func cleanupPipette() {
        pipetteActive = false
        snapshot = nil
        loupe?.removeFromSuperview()
        loupe = nil
        loupeImageView = nil
        loupeRing = nil
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { cleanupPipette() }
    }

    private static func capture(_ window: UIWindow) -> UIImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = window.screen.scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(bounds: window.bounds, format: format)
        return renderer.image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: false)
        }
    }

    /// Samples one pixel of a snapshot at a window-space point.
    /// Snapshot bytes are RGBA premultiplied; alpha is un-premultiplied.
    private static func sample(_ image: UIImage, at point: CGPoint, windowBounds: CGRect) -> UIColor? {
        guard windowBounds.width > 0, windowBounds.height > 0,
              let cgImage = image.cgImage else { return nil }
        let pixelX = Int(point.x / windowBounds.width * CGFloat(cgImage.width))
        let pixelY = Int(point.y / windowBounds.height * CGFloat(cgImage.height))
        guard pixelX >= 0, pixelY >= 0,
              pixelX < cgImage.width, pixelY < cgImage.height,
              let provider = cgImage.dataProvider,
              let data = provider.data,
              let bytes = CFDataGetBytePtr(data) else { return nil }
        let components = cgImage.bitsPerPixel / 8
        guard components >= 4 else { return nil }
        let offset = pixelY * cgImage.bytesPerRow + pixelX * components
        guard offset + 3 < CFDataGetLength(data) else { return nil }
        var r = CGFloat(bytes[offset])
        var g = CGFloat(bytes[offset + 1])
        var b = CGFloat(bytes[offset + 2])
        let a = CGFloat(bytes[offset + 3])
        if a > 0, a < 255 {
            r = min(255, r * 255 / a)
            g = min(255, g * 255 / a)
            b = min(255, b * 255 / a)
        }
        return UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: a / 255)
    }
}

private struct PipetteButtonRepresentable: UIViewRepresentable {
    let spec: FloatingWindowLeadingButton

    func makeUIView(context: Context) -> PipetteButtonView {
        let view = PipetteButtonView(frame: CGRect(x: 0, y: 0, width: 36, height: 36))
        view.configure(iconName: spec.iconName, onTap: spec.onTap, onColorPicked: spec.onColorPicked)
        return view
    }

    func updateUIView(_ uiView: PipetteButtonView, context: Context) {
        uiView.configure(iconName: spec.iconName, onTap: spec.onTap, onColorPicked: spec.onColorPicked)
    }
}

// MARK: - Red hint bubble module (0.0.0.48)

/// Reusable red speech-bubble hint: callers pass only a window, the
/// message and an anchor rect — layout, tail, timing and dismissal
/// live here once (owner: several such hints will exist in the app).
enum RedHintPresenter {
    private static var currentView: UIView?
    private static var dismissWorkItem: DispatchWorkItem?

    static func show(in window: UIWindow, text: String, near anchor: CGRect) {
        dismiss()
        let label = UILabel()
        label.text = text
        label.font = AppTypography.uiFont(size: 14)
        label.textColor = .white
        label.numberOfLines = 0
        label.sizeToFit()
        let horizontalPadding: CGFloat = 14
        let verticalPadding: CGFloat = 9
        let bubbleWidth = label.bounds.width + horizontalPadding * 2
        let bubbleHeight = label.bounds.height + verticalPadding * 2
        let red = UIColor(red: 0.86, green: 0.16, blue: 0.14, alpha: 1)

        let bubble = UIView(frame: CGRect(x: 0, y: 0, width: bubbleWidth, height: bubbleHeight))
        bubble.backgroundColor = red
        bubble.layer.cornerRadius = 10
        label.frame = CGRect(
            x: horizontalPadding, y: verticalPadding,
            width: label.bounds.width, height: label.bounds.height
        )
        bubble.addSubview(label)

        let centerX = min(
            max(anchor.midX, bubbleWidth / 2 + 8),
            max(bubbleWidth / 2 + 8, window.bounds.width - bubbleWidth / 2 - 8)
        )
        let placeAbove = anchor.minY - bubbleHeight - 14 >= 8
        let bubbleY = placeAbove
            ? anchor.minY - bubbleHeight - 14
            : anchor.maxY + 14

        // Tail: small rotated square overlapping the bubble edge,
        // pointing at the anchor.
        let tail = UIView(frame: CGRect(x: 0, y: 0, width: 11, height: 11))
        tail.backgroundColor = red
        tail.transform = CGAffineTransform(rotationAngle: .pi / 4)
        let tailX = min(max(anchor.midX - centerX - 5.5, 10), bubbleWidth - 21)
        tail.center = CGPoint(
            x: tailX + 5.5,
            y: placeAbove ? bubbleHeight - 1 : 1
        )
        bubble.addSubview(tail)

        bubble.frame = CGRect(
            x: centerX - bubbleWidth / 2,
            y: bubbleY,
            width: bubbleWidth,
            height: bubbleHeight
        )
        bubble.isUserInteractionEnabled = false
        bubble.alpha = 0
        window.addSubview(bubble)
        currentView = bubble
        UIView.animate(withDuration: 0.18) { bubble.alpha = 1 }

        let workItem = DispatchWorkItem { dismiss() }
        dismissWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4, execute: workItem)
    }

    static func dismiss() {
        dismissWorkItem?.cancel()
        dismissWorkItem = nil
        guard let view = currentView else { return }
        currentView = nil
        UIView.animate(withDuration: 0.15, animations: { view.alpha = 0 }) { _ in
            view.removeFromSuperview()
        }
    }
}
