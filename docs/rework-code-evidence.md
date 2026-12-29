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
- `MainTool.highlighter.assetName` and `Subtool.marker.assetName` use `textmarker`. The source SVG and 1×/2×/3× PNGs are the project-owned `merta-studios/MeanduneIcons` versions. No SF Symbol or Apple substitute is used.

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
