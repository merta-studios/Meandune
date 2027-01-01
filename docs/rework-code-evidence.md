# Meandune rework — code evidence and acceptance checklist

## Status

- Implementation commit for the successful IPA check: `3adff25` on `arena/cd91f49c-meandune` (tag `v0.0.0.11-sideloadly-cd91-2`).
- IPA run `52541576876` completed successfully. Its release asset is `Meandune-0.0.0.11-Sideloadly.ipa` (872,730 bytes), and workflow artifact `Meandune-Sideloadly-Beta-0.0.0.11` is also present.
- The earlier run `52538723833` exposed four `Int`/`CGFloat` multiplication errors and two invalid `renderingMode` chains. Commit `3adff25` fixes those errors; the successful run validates the resulting archive and IPA package.
- The rejected `0f06295`/PR #15 reflection-only port is not restored. The visible high-resolution Pencil Pro mesh remains in use.
- Physical Pencil haptics, hover, orientation, shadow appearance, visual corner comparison and iPad installation remain hardware checks.

## Input and toolbar structure

- `Meandune/MeanduneApp.swift`: `SingleInputGate` admits one touch sequence. `SingleInputWindow.sendEvent` forwards only admitted Pencil samples to `PencilHoverOverlayState.updateTouch`; ended/cancelled cleanup goes through `finishEndedTouches`.
- `ToolbarInteractionRegistry.target` receives whether the point is inside a floating window. Only the close-button target has `allowsInsideFloatingWindow = true`; underlying toolbar targets are filtered out inside a mini-window.
- `MainTool.allCases` retains eight tools and `Subtool.allCases` retains seven. Non-Pencil pages remain empty; no drawing, notes or storage feature was added.
- `MainTool.highlighter.assetName` and `Subtool.marker.assetName` use `textmarker`. The source SVG and 1×/2×/3× PNGs are the project-owned `merta-studios/MeanduneAssets` versions. No SF Symbol or Apple substitute is used.

## Top bar

- `ContentView.AppTopBarShape` is the closed fill. Its right and left lower curves use cubic controls with vertical tangents at the side endpoints and horizontal tangents at the higher inner edge.
- `ContentView.AppTopBarBorderShape` is a separate open path: left side endpoint → left corner → inner bottom edge → right corner → right side endpoint. It is not closed, so there is no gray rim on the top, left or right.
- `AppTopBar` fills and strokes those separate shapes. The decorative bar is below the full-window toolbar, mini-window host and Pencil overlay; the top bar is offset by the actual safe-area top inset.
- The uploaded JPEG's green concave example is the target; the red convex/pill example is not. A local ImageMagick rendering was inspected, but final visual validation on the app remains required.

## Gripper, selection, hover and haptics

- `ToolbarLayout.gripperBackdrop*` keeps the decorative backdrop inside the inner rim. `GripperView` uses an explicit 2×3 grid with `gripperGridWidth`/`gripperGridHeight`; only the glyph gets `gripperDotHorizontalOffset`. The backdrop and 40×96 hit frame do not move with the dots.
- `ToolbarInteractionTarget` has separate begin/release intensities. The gripper uses weaker values; toolbar buttons, history controls and the mini-window close button have down/up feedback. The existing iOS 17.5 canvas alignment/path feedback remains available for dragging.
- `ToolbarButtonStyle` keeps transient neutral press feedback separate from the persistent accent selection. Main-tool, subtool and thickness buttons use the shared matched-geometry selection rather than creating a second blue circle. The transient circle has a stronger scale animation.
- `MagneticHoverModifier.motionEnabled` disables displacement without disabling hover tracking. `ToolbarButtonStyle` enables magnetic movement only when `magneticHoverEnabled` is true; `ColorButton` is the only control that opts in.
- `ColorButton.triggerBounce` and `ColorDot` retain the color bounce and fading white selection ring.

## Dragging, docking and scrolling

- `ToolbarDockGeometry.dragCenter` returns finite requested coordinates without an active-drag clamp. The gripper is the drag anchor.
- `ToolbarDockGeometry.triangleVertices` constructs invisible right-isosceles triangles with the shorter screen dimension as hypotenuse, centered on each edge. `triangleContains` is hit geometry only; no triangle view is drawn.
- `dockSide(forGripperPoints:)` scores the six dot positions, then uses nearest-edge fallback for middle/off-screen releases. `settledCenter` always applies an edge dock and clamps only the travel axis.
- `ToolbarDockGeometry.rotation` is determined by the dock side: leading/trailing use 90 degrees, top/bottom use zero. `toolbarContentRotation` counter-rotates button artwork and the six-dot glyph; dividers and the bar rotate with the layout.
- `ToolbarDockPositionMemory` stores normalized travel along the actual free edge range. Resize updates use `withAnimation(nil)`.
- `ToolbarLayout.visibleSize` reserves margins on both axes; `toolbarScrollContent` enables horizontal and vertical `ScrollView` axes when either dimension is insufficient.
- `MeanduneTests/MeanduneGeometryTests.swift` adds coverage for triangle shape/containment, unrestricted drag and release snapping, side rotation, position memory, six-dot centering, two-axis scrolling and mini-window animation constants. Existing layout, mesh and transform tests remain.

## Mini-windows

- `FloatingWindowAnimation.duration = 0.14` and `openingScale = 0.72` replace the slower 0.22/0.88 animation. Opening and dismissal use the same duration and reverse scale/opacity.
- `FloatingWindow` uses `AppTypography.floatingWindowTitleFont(size: 16, emphasized: false)` and reserves horizontal space for the close button.
- `LiquidGlassCloseButton` is a 40-point circular target with a 22-point `platzhalter` image. It uses `.glassEffect(.regular.interactive(), in: Circle())` on iOS 26 and a round fallback background on older systems.
- Its action calls `FloatingWindowManager.shared.dismiss()`, the same animated dismissal path as other close routes. Its interaction probe supplies down/up feedback without activating toolbar controls underneath.

## Pencil Pro representation and shadow

- `PencilModelGeometry` continues to load the bundled high-resolution `PencilProGeometry.bin` and `apple_pencil_pro_albedo.png`; the visible model is not removed.
- `PencilModelView.Coordinator.makeNode` keeps the visible node opaque and single-sided. The shadow uses the supplied mesh hierarchy as a black silhouette with translucency/blur, rather than a replacement model.
- `PencilPoseTransform.modelPoint`, `PencilModelView.Coordinator.update` and `PencilShadow` share the same roll/tilt/azimuth hierarchy and center offset. Neutral roll is retained for Pencil generations without Pro roll.
- `PencilHoverOverlayState.updateTouch` handles admitted Pencil began/moved/stationary samples, including tilt/azimuth fallbacks and Pro roll where available. Ended/cancelled and scene/input reset clear the pose.
- `PencilHoverOverlay` and the full-window host use `zIndex(4000)`, above the mini-window host at `3000`; hit testing remains disabled.

## Validation and release

Completed locally:

- `python3 scripts/check_repository.py` — passed.
- `python3 scripts/version.py check` — passed at the IPA metadata version `0.0.0.11`/build 11.
- `python3 scripts/test_version.py` — 5 tests passed.
- `git diff --check` — passed before the final source and documentation commits.
- A lexical Swift delimiter audit (`/tmp/meandune_swift_lint.py`) — passed for app and test sources; this is not a Swift compiler.
- The remote Xcode 26 Release archive and all IPA packaging checks passed in run `52541576876`; this is a remote build result, not a local XCTest run.
- Textmarker source/assets were compared with the fetched upstream files.

Not completed locally:

- No `swift`, `swiftc`, `xcodebuild` or iPad simulator is available in this Linux workspace. Local XCTest execution and a local app archive require macOS/Xcode; the successful remote archive does not substitute for XCTest.
- XCTest, visual validation and physical Pencil/iPad validation remain unperformed and are not claimed.

The branch metadata was synchronized to `0.0.0.11`/build 11 for the successful IPA check. The required single regular-pass increment to `0.0.0.12`/build 12 is applied with this final documentation/version commit. Final PR/merge checks remain explicit; no visual or hardware validation is inferred from the IPA.

## Agent4 pass (0.0.0.36) — Agent3's last list, reworked architecturally

Base: Agent3's final user list in `AgentHistory/Agent3` (lines 2232–2256,
tested against 0.0.0.34; Agent3 answered with 0.0.0.35 claims that were
never confirmed on device). Agent4 did not add an eleventh dismissal net;
the five parallel nets plus SwiftUI gestures and button-action backups
were collapsed into one deterministic path.

### Code evidence (responsible locations before the change)

- Five simultaneous touch-begin dismissal nets existed:
  `MeanduneApplication.sendEvent` (touch loops),
  `MultiTouchWindow.sendEvent` (began loop),
  `MultiTouchWindow.hitTest` (`handleTouch(at:in:)`),
  `MiniWindowDismissGestureRecognizer` on the window, and
  `CanvasCatcherView.touchesBegan` — plus SwiftUI DragGestures on the
  canvas rectangle and the top bar, plus `dismiss()` backups in
  `ToolbarButton`'s action, the gripper drag start and the eraser-size
  selection. Action-time backups fire on touch-up: they both explain
  "closes only via the bar" and the .34 open+close-together bug.
- The bubble rect came from a UIKit probe with plausibility checks
  (`bubbleFrameForHitTesting`), falling back to computed geometry — two
  rect sources that could disagree, in three coordinate conversions.
- `MultiTouchWindow.hitTest` only returned the canvas catcher for
  `nil`/window hits. When SwiftUI's hosting view returned *itself* for
  empty-canvas points, the catcher starved — the dead zone below the
  top bar outside the toolbar (no touches, no Pencil hover).
- ContentArea fed location-only SwiftUI hover poses (stale angles)
  alongside the recognizers' full-angle poses: alternating sources.
- Top bar: `belowSystemBar` padding was -6 (center 12pt); comments
  claimed 16pt. Shaft albedo 0.60 with a 0.54 light floor read almost
  black at the edges; the seam cuff was only 0.35 dark over 9mm.
- Eraser size circles: hover phase was a Bool jump (no true shimmer
  animation); press feedback was a weak opacity-only flash.

### Changes

- `Meandune/MeanduneApp.swift`: dismissal touch-begin now runs ONLY in
  `MultiTouchWindow.hitTest` (before any dispatch, hence before any
  touch-up Button action — open+close-by-construction impossible);
  hover poses are also fed there for `.hover` events. The window returns
  the canvas catcher when the hit is nil, the window, or the SwiftUI
  hosting view itself. App-level tap feeds hover only.
  `MiniWindowDismissGestureRecognizer` and the catcher's touch
  reporting were deleted. `UIWindow.sendEvent` keeps only the
  touch-end/cancel loops so the X button still closes on input END.
- `Meandune/FloatingWindow.swift`: one bubble rect,
  `FloatingWindowGeometry.frame(anchor:anchorFrame, container:
  window.bounds.size)`, read live by the single net. Probe observer,
  `handleTouch(at:)` point variants and the 0.5s `lastDismissal`
  blanket lock (anchor tap appeared dead after a quick outside close)
  removed.
- `Meandune/ContentView.swift`: canvas/top-bar dismissal gestures and
  the container location-only hover feed removed. Below-system-bar
  top-bar padding -6 -> -8 (row center 10pt); on-system-bar position
  (center 42pt) untouched.
- `Meandune/ToolbarView.swift`: action-time `dismiss()` backups
  removed (gripper, generic button, eraser-size selection). Eraser
  size circles: animated shimmer phase (0 <-> 6pt), rotation wobble
  8deg, stronger glow; press feedback is opacity + brightness dip.
  No `scaleEffect` exists in `EraserSizeCircleButton`,
  `EraserSizeCheckerboard` or `EraserSizeButtonStyle` (verified by
  grep) — size/growth animation remains impossible there.
- `Meandune/PencilReflectionGeometry.swift`: shaft albedo
  0.60/0.63/0.69 -> 0.78/0.81/0.86; light floor 0.54 -> 0.66;
  seam cuff darker and narrower (0.55 over 7mm); physical tip gap
  4.5mm -> 6.0mm; hover location snap 0.7 -> 0.35 (touch unchanged).

### Executed / not executed

- Executed locally: `python3 scripts/check_repository.py`,
  `python3 scripts/version.py check`, lexical brace-balance audit of
  all Swift sources, grep audits above, `git diff --check`.
- Not executable in this Linux workspace (no Xcode/iPad): Swift
  compilation, XCTest, and on-device Pencil/touch behaviour. The
  existing IPA workflow (`00-ipa.yml`, workflow_dispatch on the
  feature branch) is used as the compile/package check before merge;
  the release is published from the `v0.0.0.36` tag on merged `main`.
  On-device verification of hover/dismissal remains required and is
  not claimed.

## Agent4 regression fix (0.0.0.37) — .36 killed all buttons

User report on 0.0.0.36: "kein button reagiert mehr so kann ich kaum was
testen" (no button reacts at all).

Cause (introduced by Agent4 in .36): `MultiTouchWindow.hitTest`
returned `canvasCatcher` whenever the hit view was "nil, the window,
or the SwiftUI hosting view itself", based on the wrong assumption
that a real SwiftUI control is always a platform *subview* of the
hosting view. In fact SwiftUI buttons and gestures are dispatched
through the hosting view itself — for a working SwiftUI control the
hit result IS the hosting view. Returning the inert catcher for
hosting-self hits therefore stole every SwiftUI button/drag touch,
and nothing responded.

Fix (0.0.0.37): the catcher is returned only for nil/window hits
(truly empty canvas, where SwiftUI reports nothing hittable). The
rest of the .36 architecture is unchanged and does not depend on the
hit view: the dismissal began-net and the hover feed run point-based
at the top of hitTest before any dispatch, the bubble rect is the
deterministic computed one, and hover over hosting-view hits is
covered by the window/root recognizers. The faulty assumption is
documented at the return site in `MeanduneApp.swift` so it is not
reintroduced.

Verification: same local checks as .36 plus the IPA workflow compile
check on a temporary non-release tag, then PR #42-style flow again:
PR to main, merge, release tag `v0.0.0.37`. On-device verification
(gestures/buttons reacting again) remains required and is not claimed
from the sandbox.

## Agent4 empty-canvas architecture (0.0.0.38) — topmost interaction view

User report after .37: tapping the empty visible area still does not
close the mini-window, and the Pencil shadow still does not appear
there ("Bereich unter der Leiste außerhalb der Bar").

### Root-cause analysis (why 15+ attempts could not work)
- Over the bar, the hit view is a real UIKit platform view (the
  toolbar ScrollView): UIKit recognizers fire, hover works, and every
  net placed below worked there.
- On empty canvas, the hit view is the SwiftUI hosting view ITSELF
  (the full-window clear ContentArea rectangle is hittable). UIKit
  gesture recognizers do not receive events dispatched through the
  hosting view's SwiftUI forwarding, and any catcher installed
  BELOW the hosting view is never reached at all. That single fact
  explains the entire history: hover only on the bar, canvas touches
  reaching no canvas-level handler, and every window-level net
  either starving silently or (my .36) stealing control touches.
- Returning the catcher for hosting-self hits (.36) is equally
  wrong: SwiftUI buttons/gestures are also hosting-self hits.

### Change: CanvasInteractionView (topmost subview)
`Meandune/MeanduneApp.swift` — a real UIKit view installed ABOVE the
hosting view, reached first in every hit-test traversal:
1. Nets first, point-based: touch-begin dismissal
   (`FloatingWindowManager.touchBegan`) and the Pencil hover feed
   (`updateHoverTouch`) fire in its `hitTest` for every event.
2. Pass-through (return nil) when the point is on the bubble frame,
   on a real platform subview below the hosting view (scroll view),
   or on any registered control frame
   (`ToolbarInteractionRegistry.containsAnyFrame`, covering buttons,
   gripper, top bar, close button and — newly registered via a
   disabled frame-only probe — the eraser size circles). Controls
   keep receiving touches exactly as before (no .36-style steal).
3. Otherwise (empty canvas) it returns itself: it becomes the
   touch/hover target, and its own `UIHoverGestureRecognizer`
   receives Pencil hover by normal UIKit delivery to the hit view.
The bottom catcher and the window-level nets were removed.
`Meandune/FloatingWindow.swift` — `FloatingWindowHost` now renders
from `FloatingWindowManager.currentBubbleFrame` (the same rect the
classification uses), so drawn bubble and hit rect cannot diverge.
Version 0.0.0.37 -> 0.0.0.38 (single bump, synchronized).

### Verification performed / not performed
Executed: repository/version/python checks, lexical brace balance,
grep audits (single began-net caller, no catcher remains, no
`scaleEffect` in eraser structs, hosting-self steal removed). The
existing IPA workflow compile-checks the change before merge and
publishes `v0.0.0.38` after. Not executable here: on-device
verification (empty-canvas tap closes, hover appears below the top
bar) — still required on the iPad and not claimed from the sandbox.

## Agent4 pass (0.0.0.39) — dismissal/hover delivery, bar scroll+drag, top bar, pencil brightness

User report after .38: mini-windows close only via X (must also close
on any outside click and on app-size change); bar position jumps
when interacted with after a resize; bar over-scrolls for every tool
except pen, crossfades instead of sliding, gripper drag sometimes
hangs; top bar above the system bar way too high (below perfect);
Pencil shadow still only on bar/buttons, jittery, shaft darkens
surroundings, all too grey/dark.

### Dismissal + hover delivery (MeanduneApp.swift, PencilHoverOverlay.swift)
- Root cause of the recurring canvas failure: every net/recognizer
  ever placed depended on hit-test traversal reaching a specific
  view. On empty canvas that traversal was not reliable (the .38
  topmost view apparently was not consulted / not frontmost in
  practice), while bar input (platform scroll view) worked.
- Dismissal: the single began-net moved into
  `MultiTouchWindow.sendEvent` (every touch event, before dispatch,
  hit-test independent). CanvasInteractionView keeps only the
  pass-through classification for its own hover recognizer.
- Frontmost guarantee: `layoutSubviews` forces
  `canvasInteractionView` to the front (install order is not a
  guarantee) and tracks bounds size: any real size change dismisses
  the mini-window (new requirement).
- Hover sources consolidated: app-level feed (with touches(for:)
  fallback) + topmost-view recognizer + controller recognizers
  (bar-proven, kept). Removed: window-sendEvent feed, hitTest feed,
  instant-hide paths (`swiftUILocationEnded`, `hoverBegan/Ended`).
  All recognizer ends now funnel into one generation+idle guarded
  `scheduleHideIfIdle()` — no source can kill another's live poses
  (the flicker/jitter mechanism). `hoverRecognizerActive` renamed
  `hoverSessionActive` (feed-driven).

### Bar (ToolbarView.swift)
- Over-scroll: scroll content is padded to the widest (pen) page;
  added `clampScrollOffset` (iOS 17 scrollPosition binding, guarded)
  on scroll-idle + tool change + resize: max offset = current page
  end, so narrower pages can no longer rest in pen padding.
- Position jump after resize: removed the plain-stack <->
  ScrollView hierarchy swap (single always-present ScrollView;
  total content width is fixed, scrollDisabled when not scrollable).
- Crossfade: tool pages now SLIDE (`.move(edge: .trailing)`),
  page animation synchronized to the 0.28s width animation.
- Drag hang: DragGesture cancellation never calls onEnded, leaving
  isDragging stuck true. Extracted `finishGripperDrag` (shared by
  onEnded and a probe-session watchdog with token guard, 0.15s).

### Top bar (ContentView.swift)
- Full-screen ("on/above the system bar") allowance 24 -> 40
  (row center 42 -> 58pt) in padding, bar frame height and toolbar
  contentTop, branched so floating mode (24, center 10pt via -8) is
  byte-identical.

### Pencil brightness (PencilReflection.metal + PencilReflectionGeometry.swift)
- Metal path disagreed with CPU: ambient floor 0.22 + top-down key
  rendered the shaft mid-grey. Aligned to the CPU model: floor
  0.62, viewer-side key, brighter albedos (shaft 0.97/0.98/1.00,
  tip 0.95/0.96/0.98), cuff parity added. CPU shaft albedo
  0.78/0.81/0.86 -> 0.94/0.96/0.99, light floor 0.66 -> 0.74.
  The "dark surroundings" read was the grey shaft mass + dark
  silhouette edges; product-white shading removes both.

### Verification performed / not performed
Executed: version/repository/python checks, brace balance, grep
audits (single touchBegan caller in sendEvent, no stale hover APIs,
no scaleEffect in eraser structs), cloud compile-check via the
existing IPA workflow before merge. Not executable here: on-device
verification of every item above — still required on the iPad and
not claimed from the sandbox.

## Agent4 pass (0.0.0.40) — three concrete no-op bugs found (.39 "90% unchanged")

User report after .39: ~90% unchanged — mini-window still does not
close on empty-area tap; bar still over-scrolls (also does not slide
back when smaller); top bar above system bar still way too high;
Pencil shadow still bar/buttons only, jittery, shaft still darkens
surroundings, and now: no edge shadow from the front light anymore.

### Bug 1 (top bar): .39's min(inset, 40) could never engage
Full-screen top inset IS ~24pt, so min(24, 40) = 24 — padding stayed
42pt center. Now FLAT 40 in full screen (padding, bar height and
toolbar contentTop, branched); floating mode unchanged.

### Bug 2 (bar clamp): stale ScrollViewProxy swallowed every scrollTo
The proxy was captured once via onAppear into a box; after hierarchy
rebuilds that copy no-ops silently, so the clamp never fired. Now:
fresh builder proxy feeds the scroll-idle clamp directly, stored
proxy refreshed on every render for tool/resize clamps.

### Bug 3 (canvas hover): platform pass-through starved the recognizer
CanvasInteractionView.hitTest returned nil for hover events whenever
the hosting view's internal hit result was a platform subview —
handing canvas hover to a view with no recognizers, every version.
Hover events now skip the platform check (bubble + registered-frame
pass-through only): canvas hover lands on this view's own recognizer;
bar hover still passes through registered frames to the scroll view.

### Dismissal delivery redundancy (0.0.0.40)
Geometry/predicates verified sane (frame = configuration size at the
anchor; close zone = 36pt corner; tail small). Nets now fire at
three guaranteed points, all calling the idempotent touchBegan:
UIApplication.sendEvent (pre-dispatch), CanvasInteractionView.
touchesBegan (the actual canvas hit view), MultiTouchWindow.sendEvent.

### Pencil edge shadow / surroundings
No blob shadow exists in the renderer — "darkens surroundings" was
the shaft's dark modelling. Rebalanced: Metal light 0.62+0.55k ->
0.45+0.72k; CPU 0.74+0.50k -> 0.66+0.58k. Bright front (saturates),
soft visible falloff at silhouette edges.

### Verification
Executed: version/repository checks, brace balance, compile-check
in the existing IPA workflow. On-device verification still required
per item; not claimed from the sandbox. MeanduneApplication wiring
verified (UIApplicationPrincipalClass in Info.plist).

## Agent4 pass (0.0.0.41) — top-bar mapping corrected, end-net, hover-state, bar tracking v2

User report after .40: again ~90% unchanged + new bugs (top-bar rim
too thin; toolbar floats too far above the top bar sometimes).

### Top bar (ContentView.swift) — mode mapping corrected
Evidence review: full screen at center 42pt was "PERFEKT" for many
versions (pre-.39 history), and Agent3's own comment admits ten
versions of mode confusion. Corrected mapping applied:
- FULL SCREEN ("unter der Systemleiste: perfekt"): padding back to
  inset-capped 24 (center 42pt); .39/.40 flat-40 experiment reverted.
- FLOATING ("ueber der Systemleiste: viel zu hoch"): padding -8 ->
  flat 10 (center 28pt, level with traffic lights). Shape height and
  toolbar contentTop follow the same per-mode allowance, which also
  removes the .40 "toolbar floats too far above the top bar" gap in
  full screen. Top-bar border stroke 1.25 -> 2.0pt ("Rand zu duenn").

### Dismissal: independent end-net (FloatingWindow.swift, MeanduneApp.swift)
touchEnded now also closes point-based on any release outside the
bubble (off the close button), independent of began recording —
covers the empty-canvas case even if began routing misses the touch.
App-level twin added. Toggle/switch semantics preserved via
present()'s pendingPresentation/isDismissing branches (runs after
sendEvent dispatch in the same event).

### Hover state (PencilHoverOverlay.swift)
- regionExited no longer hides instantly (delayed idle-hide): hover
  touch identity across region events is not guaranteed; instant
  hides between regionMoved samples read as flicker/bar-only hover.
- regionEntered/Moved while not touching clears stale
  suppressHoverUntilExit — a fresh feed pose can never be blocked by
  suppression left over from an earlier contact.

### Bar scroll tracking v2 (ToolbarView.swift)
Named-coordinate-space tracking replaced by dual global-origin
readers (content + viewport backgrounds write a reference box every
render; offset = viewport - content, mapped through the dock
rotation via inverseRotatedOffset). Invariant under whole-bar drags
and rotations; no publishes during scrolling. Clamp triggers and
fresh-proxy plumbing from .40 unchanged.

### Verification
Executed: version/repository checks, brace balance, cloud
compile-check via the existing IPA workflow. On-device verification
per item still required; not claimed from the sandbox. Top-bar
mapping is called out explicitly in the report so any remaining
terminology mismatch is one word to correct.

## Agent4 pass (0.0.0.42) — immediate outside-dismissal with touch-swallowing, symmetric bar clamp, floating top-bar center 22, hover hitTest feed + brighter pencil

User report after .41: again ~90% unchanged (mini-window does not
close on free-area click; bar scroll bugs; bar floats too far above
bar/edge sometimes; Pencil shadow only over bar/buttons, jittery,
shaft darkens surroundings) + floating top-bar now too deep.

### Mini-window dismissal (FloatingWindow.swift, MeanduneApp.swift)
Root causes found against the original spec (Agent1:4634/4753):
1. Outside dismissal used the ANIMATED reverse path (~0.19s). In that
   window the same touch still reached the toolbar button underneath;
   its release action called present() and reopened/switched the
   window — net effect "does not close". Spec: outside click closes
   WITHOUT triggering the underlying button and WITHOUT animation.
2. Floating-mode coordinate poisoning: two `.global` fallbacks
   (FloatingWindowHost visibleFrame, ContentArea.onAppear) could set
   the window frame to SCREEN coordinates, shifting the rendered
   bubble away from its hit-test rect exactly in floating windows.
Fixes:
- touchBegan/touchEnded outside nets now dismissImmediately()
  (record + swallow set restored after the immediate clear);
  resize dismissal in MultiTouchWindow.layoutSubviews likewise.
  X-button close stays animated and release-deferred.
- New swallowedTouchIDs: CanvasInteractionView.hitTest returns itself
  for exactly those touches, so they land as no-ops (press feedback
  still plays via the window probe session; no button action, no
  selection change, no reopen). Opening taps and inside/X touches
  are never in the set.
- Both .global fallbacks replaced by zero-origin rects sized like
  the host/area (hosts fill the window at origin zero).

### Bar scroll (ToolbarView.swift)
- naturalWidth changes now clamp too: subtool/detail shrink (pen ->
  marker) fires only naturalWidth, never selectedMainTool — that was
  "gets smaller but does not slide under maximum".
- Symmetric maxima: scroll content pads BOTH ends by edgeMargin, so
  maxX/maxY now count 2*edgeMargin — trailing rest distance equals
  leading (was flush 0pt, "side distances always different").
- Version-independent settle clamp: the content-origin reader now
  debounces a clamp 0.35s after the last offset change (token in
  ScrollTrackingBox). The iOS-18-only idle hook remains on top.

### Top bar (ContentView.swift)
- Floating ("über der Systemleiste"): padding 10 -> 4, button-row
  center 28pt -> 22pt (raised 6pt; .41 overshot downward). Full
  screen ("unter der Systemleiste: perfekt") untouched at center 42.

### Pencil (Geometry/Metal/Overlay)
- Hover feed in both hitTests (window + CanvasInteractionView):
  hitTest runs for every hover point decision, so canvas hover can
  no longer starve behind hit-view routing (the canvas catcher is a
  sibling of the hosting view, outside the root recognizer subtree).
- Rest jitter: hover smoothing taus raised (location .075->.10,
  lean .09->.12), wider hover deadband in show() (1.5pt / 0.05 rad).
- Brightness: light 0.66+0.58k -> 0.80+0.32k+0.08f (CPU + Metal
  parity), slot 0.78->0.68, cuff 0.55->0.38. Front saturates bright
  white; only silhouette edges fall off softly. No shadow blob
  exists in either renderer (verified by grep).

### Verification
Executed: version/repository checks, brace balance, cloud
compile-check via the existing IPA workflow (temp validation tag,
deleted after). On-device verification per item still required;
not claimed from the sandbox. Behavior note for the owner: a first
tap outside the mini-window now closes it instantly and does not
trigger the control beneath (press feedback still shows); a second
tap acts normally.

## Agent4 pass (0.0.0.43) — animated dismissal restored + touch-identity guard, per-page bar maxima, MeanduneAssets rename, PencilSpiegel22 shadow module integrated

User report after .42: mini-window still does not close on free-area
click; NEW BUG no closing animation; bar too small + scroll bugs
(pages need their own/smartly determined maximum, eraser included,
no hard scroll-disable, check maxima + scroll back when the bar
shrinks); top bar FINALLY PERFECT (untouched this pass);
icon repository renamed to MeanduneAssets everywhere in the repo; finally use the
entire PencilShadowModul packet (PencilSpiegel22.swiftpm.zip) for
the shadow, its settings too, in an improvised button window.

### Mini-window (FloatingWindow.swift, MeanduneApp.swift, ToolbarView.swift)
- Closing animation restored everywhere (outside begin/end nets and
  resize): .42's instant disappearance was a regression per owner.
- The actual reopen path is closed by touching identity instead of
  time/distance heuristics: dismissalStartedForTouch now stores the
  dismissing touch's ObjectIdentifier; ToolbarInteractionTarget
  records beginTouchIdentifier at begin(); present() refuses the
  identical touch unconditionally (before the <1s/<120pt fallback).
  The .42 hitTest swallow set remains as the first line.
- X behaviour unchanged (release-deferred, animated).

### Bar scroll (ToolbarView.swift)
Smart per-page maximum as requested: the fixed widest-page dead
padding is gone; scroll content is exactly the current page's
natural width + edge pads, so UIScrollView's physical maximum IS
each page's maximum (eraser included, computed from its own page
width). Scrolling is never hard-disabled (only drag/gripper guard);
the symmetric clamp glides back on idle (iOS 18+) and on every
natural-width/tool/resize change (shrink check). The .42 debounce
reader (which could fight a held finger) is removed.

### Top bar
Untouched — owner: "ENDLICH PERFEKT".

### Icon repository rename
The former repository name was replaced by MeanduneAssets in
AGENTS.md, README.md, Meandune/Icons/README.md, this evidence file
and the AgentHistory archive logs, so no stale name or URL remains
anywhere in the working tree.

### Pencil shadow: PencilSpiegel22 packet integrated
Downloaded PencilSpiegel22.swiftpm.zip from
merta-studios/MeanduneAssets (PencilShadowModul) and integrated the
whole packet for the shadow rendering/tracking:
- Verbatim: MirrorSettings, MirrorMath, PencilMotion (PencilPose +
  CalmFollower), PencilTracker, FlatSide.
- Adapted: MirrorRenderer (meshes/lettering embedded as base64 in
  PencilMirrorData.swift instead of bundle resources; one shared
  renderer per app start; alpha blending instead of the package's
  opaque backdrop pass), MirrorShaders (transparent overlay output,
  lighting/lettering/slot/fog unchanged), MirrorSurface (fed from
  Meandune's hit-independent pose pipeline with lifted() transition
  handling instead of its own recognizers; fallible Metal with the
  previous CPU view as fallback in PencilMirrorContainerView).
- Settings: the package panel (minus the photo/background section,
  which cannot apply over the app) lives in PencilShadowSettings-
  View as the content of the improvised Extras mini-window
  (Extras selected -> tap again -> "Pencil-Schatten", 340x430).
  Settings persist via MirrorSettings (UserDefaults) through the
  shared MirrorOptions; FrameMeter.shared feeds the footer.
- Overlay now renders PencilMirrorRepresentable and observes
  MirrorOptions.shared so slider changes redraw a live shadow.

### Verification
Executed: version/repository checks (incl. pbxproj reference
validation for the 12 new files), Tests (5), brace balance,
cloud compile-check via the existing IPA workflow (temp validation
tag, deleted after). On-device verification per item still
required; not claimed from the sandbox. Risks called out: Metal
path was abandoned in an earlier version of this app for a device
abort — the package renderer is used as-is with the CPU view as
automatic fallback if renderer creation fails; first hover compiles
the runtime shader once.

## Agent4 pass (0.0.0.44) — shadow-system dismissal feeds, real alpha, bar-hover arbitration, top-bar hover strip, shadow settings button, color palette reorder + grid/spectrum picker

User report after .43: mini-window still does not close on free-area
click; bar scroll when large enough is explicitly NOT to be "fixed"
(left untouched); Pencil shadow finally appears everywhere — reuse
that delivery system for mini-window closing; shadow fog/fade reads
as white instead of real transparency; settings button missing;
shadow jitters over the bar; shadow does not reliably fade out;
top-bar buttons lost their hover effect; colors should be
press-and-hold rearrangeable with the typical Apple mechanism
(native drag/drop, not hand-rolled), palette not persisted yet;
color mini-window gets a Gitter/Spektrum segmented choice, a 12x10
grid (row 1 white->black, hues below with saturation growing
downward), click recolors the opening slot, nearest-cell selection
with contrast frame, and a spectrum field (hues stacked, vivid left
to black right) with a filled-circle selection marker.

### Mini-window dismissal (MeanduneApp.swift)
Owner's hint applied literally: the delivery points that make the
Pencil shadow appear everywhere now also feed dismissal.
- CanvasInteractionView.hitTest: began-touch dismissal feed added
  (same point as the proven hitTest hover feed).
- MultiTouchWindow.hitTest: began-touch dismissal feed added (runs
  before subview routing).
- MiniWindowOutsideTouchRecognizer (passive, never transitions,
  cancels nothing) attached to window + root view by
  MiniWindowDismissalTouchController — the same attach pattern as
  PencilHoverController's hover recognizers — forwarding
  began/ended/cancelled to the same idempotent manager methods
  (X-button deferral and inside-bubble no-op unchanged).
Existing sendEvent nets and the touch-identity reopen guard remain.

### Pencil shadow (PencilHoverOverlay.swift, MirrorShaders.swift,
MirrorRenderer.swift, PencilMirrorSurface.swift)
- Real transparency: fragment now returns premultiplied color and
  the pipeline uses one/oneMinusSourceAlpha for RGB and alpha.
  Previously straight color + sourceAlpha factors stored alpha^2
  next to color*alpha, washing every partial-alpha pixel (fog,
  fade-in) toward white.
- Bar jitter: source arbitration — UIHoverGestureRecognizer poses
  (fresh zOffset) now mark lastRecognizerHoverTime via
  showRecognizerHover; the sendEvent touch feed (reused stale
  height) is ignored while a recognizer pose is <0.1s old. Over the
  bar the two sources alternated heights every sample.
- Fade-out reliability: scheduleHideIfIdle now re-checks in bounded
  steps instead of dying on the first token mismatch (a stray pose
  after regionExited cancelled the only scheduled hide forever),
  and clears stale hover-touch identities before hiding.

### Top bar (ContentView.swift) — geometry untouched
Hover effect restored without moving anything: the full-window
canvas Rectangle in ContentArea (z3000, above AppTopBar z2000) now
insets its hit rect by toolbarInsets.top, so SwiftUI continuous
hover reaches the top-bar buttons again; probe press feedback was
never broken. Docking paddings/centers unchanged.

### Shadow settings button (ContentView.swift)
Improvised floating button added per request: round UIButton
(bottom-trailing corner, Extras icon) presenting
PencilShadowSettingsView in a 340x430 mini-window anchored at the
button, identifier "Extras" (consistent with the Extras tool path).

### Colors (ToolbarView.swift, ColorPalettePickerView.swift)
- Slots now carry editable UIColor values (initialUIColor table);
  ColorDot renders the slot color with a darker computed rim.
- Reorder: native SwiftUI .draggable/.dropDestination on the color
  grid (press-and-hold pick-up) — no custom drag geometry. Palette
  order is @State only; not persisted (per request, not yet).
- Color mini-window: 360x440, content ColorPalettePickerView with
  Gitter/Spektrum segmented control under the title. Grid 12x10:
  row 1 white->black, hues across, saturation 0.12->1.0 downward;
  tap sets the opening slot's color; nearest cell framed white or
  black by neighbor luminance. Spectrum: hue gradient stacked over
  black fade-to-right, tap/drag to pick, selection is a filled
  circle with contrast rim at the nearest field point (sampled
  search). Switching views shows the selection immediately.

### Bar scroll
Untouched per request (no scroll-system changes this pass).

### Verification
Executed: check_repository.py (incl. pbxproj for the new file),
version check after bump, test_version.py (5), git diff --check,
brace balance. Cloud compile via existing 00-ipa.yml temp tag.
On-device verification still required for every item; not claimed.

## Agent4 pass (0.0.0.45) — dismissal swallow/present hardening, window content clearance, observable color store, combined grid field, spectrum saturation axis, live drag reorder

User report after .44: mini-window still does not close on free-area
click (bar scroll again explicitly not to be fixed); color reorder
needs a different Apple arranging style; ALL windows need more
content distance from title and X; spectrum selection does not
update and grid selection is invisible; grid must be one combined
rounded field with shadow instead of a background frame;
saturation must grow downward (not upward) and simultaneously play
brightness (normal from the middle, darker below); spectrum does
not represent saturation.

### Mini-window (FloatingWindow.swift, MeanduneApp.swift)
- CanvasInteractionView.hitTest dismissal feed now uses the hitTest
  `point` argument (guaranteed window location) and re-checks the
  swallow set after feeding: a just-dismissed touch lands on the
  catcher as a no-op and can no longer pass through to the control
  underneath. MultiTouchWindow.hitTest feed likewise uses `point`.
- present() refuses every call while an outside-touch dismissal is
  animating (any identifier) — the release-action reopen/switch
  path is closed even if a button still received the touch.
- Extra responder-chain forwarding: MeanduneApplication
  touchesBegan/Ended and MultiTouchWindow.touchesBegan forward to
  the same idempotent manager methods.

### Every window: content clearance (FloatingWindow.swift)
Host content padding is now 20pt sides / 28pt below the title /
16pt bottom (was 12pt all around), keeping picker/settings content
clear of the title and the top-trailing X in all mini-windows.

### Colors (ToolbarView.swift, ColorPalettePickerView.swift)
- Root cause of the stale selection markers: the picker was built
  with a manual Binding(get/set:) captured into stored AnyView
  content; the floating-window host never re-evaluates stored
  content, so the marker never moved. Palette now lives in
  ToolbarColorPaletteStore (ObservableObject: order + colors);
  bar dots and picker both observe it.
- Reorder, other Apple style: native drag session (.onDrag with
  lifted ColorDot preview) + LIVE swapping via dropDestination
  isTargeted as the drag enters each cell (Photos/Home-Screen
  feel), replacing .44's drop-only swap.
- Grid: one combined field — cells adjacent (spacing 0), outer
  corners rounded, shadow instead of background frame. Rows:
  saturation 0.20->1.0 downward; brightness 1.0 until the middle
  color row, then down to 0.45. Selection frame 3pt, white/black by
  neighbor luminance.
- Spectrum: horizontal axis now encodes saturation AND brightness
  (both 1-t, vivid left to full black right, hues stacked), drawn
  per-strip on Canvas; tap/drag picks point colors; selection is a
  30pt filled circle with contrast rim at the nearest sampled
  field point, updated live via the store.

### Verification
Executed: check_repository.py, test_version.py (5), git diff
--check, brace balance. Cloud compile via existing 00-ipa.yml temp
tag. On-device verification still required; not claimed.

## Agent4 pass (0.0.0.46) — color-window crash fix, rendered-frame dismissal classification, no-badge long-press reorder, right-anchored crossfade tool pages, sign-safe fog

User report after .45: mini-window still does not close on free-area
taps (borrow a piece from the now-everywhere shadow system); bar
scrolling again explicitly not to be fixed; NEW: tool switching lost
its right-anchored crossfade ("war schon so, jetzt nicht mehr");
shadow fog/fade-in still white, not real transparency; reorder
shows a "+" badge — wants another Apple arrangement without it;
the color window crashes the app.

### Color window crash (ColorPalettePickerView.swift) — ROOT CAUSE FOUND
`rows` was declared 10 while `makeGridColors()` generates 9 rows
(1 gray + 8 color). The grid and nearest-cell search index
`gridColors[row]` for row 9 → out-of-bounds crash on open. Fixed:
rows = 9, nearest-cell loop bounded by the generated array count,
grid height matched to the 12:9 field (248pt).

### Mini-window dismissal (FloatingWindow.swift, MeanduneApp.swift)
Five delivery nets existed and classification was statically
consistent, yet on device render and hit rect evidently diverge.
- The host now reports the ACTUALLY RENDERED bubble frame (window
  coordinates) to the manager on appear/change; classification
  (inside/X/tail) prefers that rendered rect over the
  anchor-recomputed geometry frame, which stays as fallback until
  the first report. Render and hit-test are now the same rect by
  construction, whatever the anchor inputs do on device.
- Window sendEvent began-dismissal loop now iterates the
  UNFILTERED touch set (like its ended reliability net below)
  instead of the belongsToWindow-filtered subset — that filter is
  session cleanup, not dismissal routing.
- finishDismissal clears dismissalStartedForTouch: UITouch
  ObjectIdentifiers can be recycled by later touches, and a stale
  record could block legitimate present() calls.

### Reorder without the "+" badge (ToolbarView.swift)
45's .onDrag opened a system drag session whose copy badge is the
"+" the owner saw. Replaced with a long-press-sequenced DragGesture:
hold lifts the dot in place (offset + scale + zIndex), dragging
swaps it live into the nearest fixed-grid cell (5-column centers
computed from ToolbarLayout constants). No NSItemProvider, no
dropDestination, no badge. Plain taps never recognize the long
press, so picker opening/selection are unaffected.

### Tool pages (ToolbarView.swift)
Restored the pre-0.0.0.39 presentation the owner asked for: ZStack
.trailing alignment (right edge stays put while the container
width animates) + .opacity crossfade, replacing .39's
slide-from-trailing. Bar scrolling untouched (explicit owner
instruction).

### Pencil shadow fog = real transparency (MirrorShaders.swift,
PencilMirrorSurface.swift, PencilReflectionGeometry.swift)
- Metal fragment: fog now smoothsteps abs(world.z). The mirrored
  pose in this integration runs toward negative z (eye z is
  negated when filling uniforms), so smoothstep(fog, z) sat at 0
  forever — fog never engaged and the bright tail stayed solid
  white. abs() engages it under either convention.
- Surface fill clamps the fog range (persisted settings can
  violate start < end since didSet does not run while decoding).
- CPU fallback hidden() made sign-safe the same way.

### Verification
Executed: check_repository.py, brace balance, git diff --check.
Cloud compile via existing 00-ipa.yml temp tag. On-device
verification still required (dismissal, color window no longer
crashing, reorder without badge, tool crossfade, fog transparency);
not claimed. Which shadow path (Metal vs CPU fallback) a given
device takes remains unobservable from here.

## Agent4 pass (0.0.0.47) — finger dismissal + began-outside-only rule, full-bleed bubble when no room, bar clamp after resize, depth-resolved fog, picker frame/spectrum fixes, custom-colors preparation

User report after .46: mini-window STILL does not close for finger
(pencil works — new finding); close only when input STARTED outside,
never when dragged from inside out. Contents may sit a bit higher.
If the app window is too small (multitasking), the bubble fills the
screen displaced — instead fill the whole app edge-to-edge (no
margin/border/shadow) when the bubble has no room. Bar scrolling
again explicitly not to be fixed; tool-switch crossfade/right-anchor
still reported broken; bar slides too far up/left after
enlarge-from-tiny and shrink-tool-grow sequences (crown bug: widens
further left on switching to a longer tool). Shadow does not appear
hovering free area; fog makes the MODEL transparent (far side shows
through) instead of the final image. Reorder: keep trying Apple
systems without the plus (the wanted one gives Pencil haptics).
Color window: selection frame instant (no hover/click animation),
rounded, not clipped by the field (sole exception); spectrum circle
jitters while dragging and cannot reach edges with its center;
spectrum center = normal hue, left = complete white; compress
spectrum to grid size. Preparation for own colors: "Eigene Farben:"
label + 3-row grid, initially one special gray-bordered plus
rectangle (last position, disappears when full); tap adds current
slot color; not persisted; delete/reorder later by owner spec;
selected custom color carries the selection frame and is tappable.

### Dismissal (FloatingWindow.swift, MeanduneApp.swift)
- Removed the 0.0.0.41 release-outside end-net: closing now happens
  only for touches that BEGAN outside (plus the X deferral) — a
  begun-inside drag-out release no longer closes (owner spec).
- hitTest feeds (canvas + window) fall back to event.touches(for:)
  when allTouches is unavailable at hit-test time. Working theory
  for the pencil/finger asymmetry: the Pencil's touch is
  pre-associated by preceding hover hit-tests, a finger's is not,
  so allTouches-dependent feeds can miss finger began events.
### Full-bleed bubble (FloatingWindow.swift)
Geometry returns the full container rect when the configured bubble
size no longer fits beside margins; the view then renders without
rounded corners, border, shadow or tail (Rectangle fill).
### Bar position after resize (ToolbarView.swift)
systemInsets changes now also run clampScrollOffset after
resizeContainer: when the content fits after growing, maxima
collapse to 0 and the offset returns to center instead of keeping a
leftover small-window offset (the left/up drift in the
enlarge/shrink/tool/grow sequences). Scroll behavior itself
untouched per owner instruction.
### Shadow fog on the final image (MirrorRenderer.swift,
PencilMirrorSurface.swift)
Depth attachment (.depth32Float, lessEqual, depth write) on the
Metal pipeline (with painter fallback if creation fails): the
nearest fragment owns each pixel, so fog alpha now fades the
composed image instead of letting fogged far-side fragments tint
over the front surface. MTKView surface requests the depth format.
### Picker (ColorPalettePickerView.swift, ToolbarView.swift)
- Grid selection frame: rounded-rectangle stroke as an unclipped
  sibling overlay above the field, transaction animation stripped
  (instant, no hover/click animation).
- Spectrum: height = grid height; mapping white (left) -> normal
  hue (center) -> black (right); marker follows the exact drag
  point while scrubbing (no sampling jitter) and its center may
  reach the field edges (inset clamp removed).
- Custom colors: store.customColors (in-memory, capacity 15 =
  3 rows x 5); label "Eigene Farben:" under grid/spectrum; plus
  rectangle (own "plus" asset, gray inner border) always last,
  gone when full; tap appends current slot color; collected colors
  tappable with selection frame. Color window grows to 360x480.
- Reorder iteration: Home-Screen jiggle added to the long-press
  drag (stationary dots wiggle, dragged one steady). Still no
  system drag session (no plus); the Pencil-haptic system-drag
  variant needs UIKit drag interaction on the dots and remains a
  deliberate next iteration, not risked alongside the crash fixes.

### Verification
Executed: check_repository.py, test_version.py (5), git diff
--check, brace balance. Cloud compile via existing 00-ipa.yml temp
tag. On-device verification still required for every item above;
the finger/pencil asymmetry theory is explicitly marked as theory.

## Agent4 pass (0.0.0.48) — intermittent-input hardening, displaced-bubble full-bleed + crossfade-only, deferred bar clamp, system-drag reorder with .move proposal (researched), picker darkening/gray-marker/contrast fixes, custom grid in exact grid style with Bearbeiten/Entfernen, Farbcode tab, pipette window button + red-hint module, strict AppTypography rule

User report after .47: dismissal still misses intermittently ("as
if something blocks input now and then", correlating with the shadow
not always appearing); full-bleed helps but a bubble still displaces
when the app is wide but not tall enough, and full-bleed must arrive
with a crossfade only (no size animation); bar scroll cannot be
started from the color dots; bar position-after-resize bugs persist
(incl. crown bug); reorder: keep trying Apple systems without the
plus, research allowed (the wanted one gives Pencil haptics); color
cells darken on click (no click animation); spectrum needs the
grid's shadow, a pure-gray color hides the circle completely until
touched, circle rim/fill must not clip at edges; custom grid exactly
like the normal grid with 3 rows, field border without in/out
animation, plus cell inner border + transparent, "Eigene Farben:"
title in the app font (rule to be made stricter: ONLY this font),
centered with a round liquid-glass "Bearbeiten" button on the right
that becomes green "Fertig", states restored on reopen; edit mode
tap shows "Entfernen" with the MeanduneAssets trash icon; reordering
customs not yet; new third segment "Farbcode" (swatch with
contrast shadow white/black when near background, "HEX:" label, gray
textbox); new pipette: optional top-leading round liquid-glass
button in ALL windows via the window module (tell module + give
icon), placeholder icon first; short press shows red speech-bubble
"Halte mich gedrückt!" — reusable module taking only position +
message; hold-drag = pipette, color applied in the window on
release, no other input while dragging.

### Research (reorder)
SwiftUI .draggable ALWAYS proposes copy, hence always the green
plus [1](https://www.reddit.com/r/SwiftUI/comments/1hd0f6t/has_anyone_succeeded_in_making_manual_reordering/).
The documented removal: .onDrag + .onDrop(of:delegate:) whose
DropDelegate.dropUpdated returns DropProposal(operation: .move)
[2](https://www.reddit.com/r/SwiftUI/comments/1jb6mse/how_to_remove_the_plus_button_when_dragging_ios_14/).
Implemented exactly that (system session incl. Pencil haptics, live
swap on dropEntered, lifted ColorDot preview); custom long-press
gesture + jiggle removed.

### Intermittent input / shadow hardening (MeanduneApp.swift)
Window sendEvent falls back to event.touches(for:) when allTouches
is nil; canvas catcher is brought to front at hit-test time (not
only in layout), so a SwiftUI-inserted sibling above it cannot
starve canvas hover/touch feeds between layouts. No single cause
could be proven from here; both are cheap guarantees at the proven
delivery points.

### Full-bleed completeness (FloatingWindow.swift)
Geometry now also returns the full container when the DESIRED
anchor-side rect would be displaced by clamping (wide-but-short
app windows included). Full-bleed views skip the opening scale
animation (crossfade only).

### Bar (ToolbarView.swift)
- clampScrollOffset is now deferred one runloop turn: the scroll
  tracking origins it reads are only fresh after the layout that
  follows a resize/tool change; synchronously it read stale origins
  and returned (the .47 clamp-after-resize therefore often did
  nothing — consistent with the unchanged reports).
- Color dots lost the custom gesture entirely (system drag now),
  so bar scrolling can start from them again like from every cell.

### Fonts rule (AGENTS.md, AppTypography.swift, settings view)
AGENTS.md gained a strict "Schriftart" section: only AppTypography
(Helvetica Neue) everywhere; dynamic-type text styles and direct
.system fonts outside AppTypography's documented fallback are
forbidden. All 7 legacy violations fixed (settings view + picker);
AppTypography.uiFont(size:) added as the single UIKit source.

### Picker (ColorPalettePickerView.swift)
- Grid/custom cells use TapGesture instead of Button: no press
  darkening/animation anywhere on cells.
- Spectrum: field carries the grid's exact clip+shadow; the marker
  is an unclipped sibling (rim/fill never cut); a pure gray slot
  color (max-min RGB < 0.02) hides the marker until the field is
  touched again.
- Custom grid restyled to mirror the normal grid (adjacent squares,
  outer rounding + shadow, 3 rows x 12, capacity 36); plus cell
  transparent with inner gray strokeBorder, always last, gone when
  full; field border animation stripped via transaction. Header:
  "Eigene Farben:" in AppTypography, centered, glass "Bearbeiten"
  button right (green "Fertig" when active; state in the STORE, so
  reopening restores it). Edit mode: tap arms "Entfernen" (own
  loeschen.imageset fetched from merta-studios/MeanduneAssets
  KlassischeBearbeitung/loeschen.svg); tapping removes. Custom
  reordering deliberately not built.
- Farbcode tab: 56pt swatch (white/black contrast shadow only when
  near the window background), "HEX:" label, gray rounded textbox;
  valid 6-digit hex applies live; external color changes resync the
  text unless the field is being edited. Color window 360x540.

### Window module: pipette + red hint (FloatingWindow.swift)
- FloatingWindowLeadingButton spec on the configuration (icon name
  + callbacks; module renders it top-leading in EVERY window when
  told to). PipetteButtonView (UIKit, blur-glass circle): long-press
  captures a window snapshot, drag shows a loupe with the sampled
  color (un-premultiplied pixel sampling), release applies via
  onColorPicked; recognizer cancels other touches during the drag;
  short press shows the hint. Color windows wire it with the
  placeholder asset and setColor on the store.
- RedHintPresenter: reusable module — show(in:text:near:) builds a
  red bubble with tail, clamps to window margins, auto-dismisses
  after 2.4s; one hint at a time.

### Verification
Executed: check_repository.py, test_version.py (5), git diff
--check, brace balance, font-violation grep (clean outside
AppTypography). Cloud compile via existing 00-ipa.yml temp tag.
On-device verification still required for all items; the
intermittent-input cause is hardened against, not proven.

## 0.0.0.49 (this pass, on top of the 0.0.0.48 state above)

Owner report after 0.0.0.48: again ~90% unchanged on the listed
points, plus new corrections. Implemented from that list:

### Fit decision + small app windows (FloatingWindow.swift)
- The "displaced desired rect -> edge-to-edge fullscreen" fallback
  is REMOVED. A tall window anchored low on a side-docked bar used
  to go huge-fullscreen; the desired rect is now clamped into the
  margins and the bubble stays a bubble. Fullscreen remains only
  when the window itself is larger than the app window.
- Edge-to-edge windows never stretch content wider than the
  window's desired width: content stays normal-sized, centered,
  with side spacing when the app window is wider.

### Auto-height module feature (new, general)
- FloatingWindowConfiguration.fluidHeight + FloatingWindowContentHeightKey:
  content reports its root height; the manager stores it per
  configuration; geometry uses report + 84pt chrome (min 150,
  clamped to the container). Enabled for windows WITH content
  (color picker, shadow settings). The color picker reports its
  root height, and its custom-colors grid height follows the
  occupied rows (aspect 12:rows) — so the window adapts
  automatically to how many rows of custom colors exist.

### Intermittent dead input (evidence-based hardening)
- swallowedTouchIDs is now [ObjectIdentifier: Date]: UITouch
  objects are recycled by UIKit, so a bare identity set could
  match a brand-new touch and swallow a legitimate tap in
  CanvasInteractionView.hitTest (before the dismissal feed).
  isSwallowedTouch now rejects recycled hits: at .began only the
  inserting dispatch itself (age < 0.25s) may swallow; entries
  expire after 2s. Not proven on device; the mechanism is real
  and the fix is narrow.

### Pipette button: real glass, working hint, real loupe
- Leading button now uses UIGlassEffect (iOS 26) like the X
  button (.glass), systemMaterial fallback below — no longer a
  plain blur disc. Icon: pipette.imageset fetched from
  MeanduneAssets MehrereMiniFenster/pipette.svg (was placeholder).
- Short tap shows the red hint: a tap recognizer requiring the
  long-press to fail now handles quick clicks (previously the
  long-press simply failed silently, so NO hint appeared).
- Loupe rebuilt: circular magnifier showing the window snapshot
  magnified 2.5x around the touch point, center mark, and an
  inner ring tinted with the sampled color (was a solid disc).

### Color picker (ColorPalettePickerView.swift)
- Grid scrubbing: DragGesture(minimumDistance: 0) on the field —
  dragging starting on a color live-updates the slot; tap is a
  zero-distance drag on the same path. Per-cell tap gestures gone.
- Selection frame corners match the field: per-corner radii
  (field radius 14 where the selected cell touches a field
  corner, 6 elsewhere) — grid and custom highlight.
- "Eigene Farben:" title LEFT-aligned again (supersedes .48
  centered). "Bearbeiten" hidden and editing forced off while
  the custom list is empty; real Liquid Glass (.glass capsule
  on iOS 26, green "Fertig" while editing) like the X button.
- Edit mode: long-press a custom color opens Apple's context
  menu with destructive "Entfernen" (own loeschen icon). The
  bottom Entfernen bar is gone. (Public API has no
  tap-to-present context menu; long-press is the system way.)
- Custom field corner rounding follows OCCUPANCY
  (OccupiedFieldShape staircase outline): a lone color rounds
  top-left + bottom-left, the plus cell top-right +
  bottom-right; interior step corners stay sharp.
- Plus cell border now exactly on the cell edge (no inset),
  clipped by the field outline; new plus icon
  (plus-neu.imageset from MehrereMiniFenster/plus.svg).
- Farbcode tab: free space below the input fills the block to
  the grid tab's height, so "Eigene Farben" keeps its height.

### Bar (ToolbarView.swift)
- Fast finger taps: evidence — the probe session played the
  press visual, but the commit lived only in SwiftUI's Button
  action, which very fast taps can miss. Fix: ToolbarInteractionTarget
  records whether the ended touch released inside the expanded
  frame; ToolbarButton's commit logic moved to commitAction()
  (Button calls it); if the Button never fired, the session-end
  path commits after 60ms from the recorded signal. No change to
  press visuals/haptics.
- Eraser subtool title: rotation animation removed (both docks).
- Eraser SIZE circles: hover rotation (8deg wobble) removed —
  no rotation animation on sizes (shimmer/shadow/border stay).
- Side-docked eraser section spacing reduced (title-grid 8->4,
  section padding 10->6).
- Gripper dots CENTERED when side-docked (the horizontal-dock
  optical offset is skipped for leading/trailing docks).
- Reorder keeps Apple's system drag session (.onDrag +
  DropProposal .move — no plus badge, verified in code) and now
  adds lift/swap/landing feedback via public generators (light
  impact at pickup and drop, selection tick per swap). Research
  conclusion: there is no second public Apple system with
  automatic Pencil drag haptics — UIDragInteraction is the same
  system SwiftUI wraps; on-device feel check still required.

### Verification
Executed locally: check_repository.py OK, test_version.py (5) OK,
git diff --check clean, brace/paren balance 0/0/0 on all three
edited files, font grep clean outside AppTypography, presence
checklist for every item above. Cloud compile via the existing
00-ipa.yml on a temporary tag; on-device verification still
required (especially: fast-tap switch, hint on tap, loupe,
fluid heights, context menu, swallow-recycling fix).
