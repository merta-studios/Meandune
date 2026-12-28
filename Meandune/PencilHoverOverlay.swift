import SwiftUI
import UIKit
import SceneKit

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

    private init() {}

    static func millimetersPerPoint(for view: UIView) -> CGFloat {
        let screen = view.window?.screen ?? UIScreen.main
        return PencilReflectionTransform.millimetersPerPoint(
            nativeScale: screen.nativeScale,
            pixelSize: screen.nativeBounds.size
        )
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
        let mm = millimetersPerPoint > 0 ? millimetersPerPoint : 1
        let isNewSession = pose.map { oldPose in
            let dx = newPose.location.x - oldPose.location.x
            let dy = newPose.location.y - oldPose.location.y
            return sqrt(dx * dx + dy * dy) * mm >= 45
        } ?? false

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

    func hide() {
        isTouching = false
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
        generation += 1
        sessionTransition = false
        pendingPose = nil
        pose = nil
        visibility = 0
        fadeDuration = 0.3
    }

    /// UIKit delivers pencil touches through the window rather than through
    /// UIHoverGestureRecognizer. Route those samples through the same state so
    /// the reflection follows a touching Pencil Pro instead of freezing at the
    /// last hover location.
    func updateTouch(_ touch: UITouch, in view: UIView) {
        guard touch.type == .pencil else { return }
        if touch.phase == .ended || touch.phase == .cancelled {
            hide()
            return
        }
        guard touch.phase == .began || touch.phase == .moved || touch.phase == .stationary else {
            return
        }
        isTouching = true
        let roll: CGFloat
        if #available(iOS 17.5, *) {
            roll = touch.rollAngle
        } else {
            roll = 0
        }
        show(
            PencilHoverPoseData(
                location: touch.location(in: view),
                altitude: touch.altitudeAngle,
                azimuth: touch.azimuthAngle(in: view),
                hoverDistance: 0,
                roll: roll
            ),
            millimetersPerPoint: Self.millimetersPerPoint(for: view)
        )
    }
}

// A single recognizer is attached to the app window. It observes hover events
// without cancelling touches and only accepts Apple Pencil input.
final class PencilHoverController: NSObject {
    let state: PencilHoverOverlayState
    private let recognizer: UIHoverGestureRecognizer
    private weak var attachedView: UIView?

    init(state: PencilHoverOverlayState) {
        self.state = state
        self.recognizer = UIHoverGestureRecognizer()
        super.init()
        recognizer.addTarget(self, action: #selector(handleHover(_:)))
        recognizer.allowedTouchTypes = [UITouch.TouchType.pencil.rawValue as NSNumber]
        recognizer.cancelsTouchesInView = false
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
        state.reset()
    }

    @objc private func handleHover(_ sender: UIHoverGestureRecognizer) {
        guard let view = attachedView else { return }
        switch sender.state {
        case .began, .changed:
            let altitude: CGFloat
            let azimuth: CGFloat
            if #available(iOS 16.4, *) {
                altitude = sender.altitudeAngle
                azimuth = sender.azimuthAngle(in: view)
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
            state.show(
                PencilHoverPoseData(
                    location: sender.location(in: view),
                    altitude: altitude,
                    azimuth: azimuth,
                    hoverDistance: hoverDistance,
                    roll: roll
                ),
                millimetersPerPoint: PencilHoverOverlayState.millimetersPerPoint(for: view)
            )
        case .ended, .cancelled, .failed:
            state.hide()
        default:
            break
        }
    }
}

enum PencilPoseTransform {
    static let modelLength: CGFloat = 166
    static let viewSize = CGSize(width: 200, height: 260)
    // SceneKit's orthographicScale is half of the visible world height. The
    // camera below uses orthographicSize / 2, so this is the matching scale.
    static let orthographicSize: CGFloat = 190
    static let pixelsPerUnit: CGFloat = viewSize.height / orthographicSize

    // UIKit altitude is zero for a stylus parallel to the screen and pi/2 for
    // one perpendicular to it. Zero is a real pose, not missing data. The
    // controller supplies a fallback only on systems without tilt data.
    static func altitude(for pose: PencilHoverPoseData) -> CGFloat {
        guard pose.altitude.isFinite, pose.altitude >= 0 else { return .pi / 3 }
        return min(pose.altitude, .pi / 2)
    }

    static func roll(for pose: PencilHoverPoseData) -> CGFloat {
        // Pencil 1 USB-C and Pencil 2 do not expose Pro barrel roll. Their
        // neutral value is zero; Pro supplies the actual angle on iOS 17.5+.
        guard pose.roll.isFinite else { return 0 }
        return pose.roll
    }

    // Apply the same node transforms as PencilModelView.Coordinator to an FBX
    // vertex. The asset is already uniformly scaled to millimeters. Roll is
    // around its long (local z) axis, before the fixed flat-side rotation.
    // The shadow uses this exact function through the same mesh nodes, so tilt
    // and roll cannot diverge.
    static func modelPoint(_ vertex: SCNVector3, for pose: PencilHoverPoseData) -> SCNVector3 {
        let altitude = Float(altitude(for: pose))
        let azimuth = Float(pose.azimuth)
        let roll = Float(roll(for: pose))
        let rollCos = cos(roll)
        let rollSin = sin(roll)
        let rolled = SCNVector3(
            x: vertex.x * rollCos - vertex.y * rollSin,
            y: vertex.x * rollSin + vertex.y * rollCos,
            z: vertex.z
        )

        // flatSideNode: rotate z by pi/2. The converted FBX asset already
        // contains the uniform meter-to-millimeter scale.
        let flat = SCNVector3(
            x: -rolled.y,
            y: rolled.x,
            z: rolled.z
        )

        // Vertical tilt is intentionally reversed relative to the old
        // pi/2-altitude rotation. cos(theta) keeps the height component
        // positive while the screen's vertical projection changes sign.
        let tilt = altitude - Float.pi / 2
        let tiltCos = cos(tilt)
        let tiltSin = sin(tilt)
        let tilted = SCNVector3(
            x: flat.x,
            y: flat.y * tiltCos - flat.z * tiltSin,
            z: flat.y * tiltSin + flat.z * tiltCos
        )

        // Horizontal azimuth keeps its original x direction. Negating the
        // scene z rotation, together with the reversed tilt, reverses only the
        // vertical screen component instead of rotating the whole pencil.
        let rotation = -azimuth
        let rotationCos = cos(rotation)
        let rotationSin = sin(rotation)
        return SCNVector3(
            x: tilted.x * rotationCos - tilted.y * rotationSin,
            y: tilted.x * rotationSin + tilted.y * rotationCos,
            z: tilted.z
        )
    }

    // Unit projected shaft direction in UIKit coordinates (y points down).
    // This function is shared by the model centering and the mesh shadow.
    static func shaftVector(for pose: PencilHoverPoseData) -> CGVector {
        let end = modelPoint(SCNVector3(x: 0, y: 0, z: Float(modelLength)), for: pose)
        return CGVector(
            dx: CGFloat(end.x) / modelLength,
            dy: -CGFloat(end.y) / modelLength
        )
    }

    static func midpoint(inScene pose: PencilHoverPoseData) -> SCNVector3 {
        modelPoint(SCNVector3(x: 0, y: 0, z: Float(modelLength / 2)), for: pose)
    }

    static func overlayCenterOffset(for pose: PencilHoverPoseData) -> CGSize {
        let vector = shaftVector(for: pose)
        let halfLength = modelLength / 2
        return CGSize(
            width: halfLength * vector.dx * pixelsPerUnit,
            height: halfLength * vector.dy * pixelsPerUnit
        )
    }

    // Project every supplied FBX vertex into the same UIKit coordinate system
    // as the model. The result is relative to the pencil tip at (0, 0).
    static func projectedMeshPoints(for pose: PencilHoverPoseData) -> [CGPoint] {
        PencilModelGeometry.allVertices.map { vertex in
            let point = modelPoint(vertex, for: pose)
            return CGPoint(
                x: CGFloat(point.x) * pixelsPerUnit,
                y: -CGFloat(point.y) * pixelsPerUnit
            )
        }
    }

    // Utility for projected-bounds tests and diagnostics. The rendered shadow
    // uses the SceneKit mesh nodes directly; this hull is not a replacement
    // model and is not used as the shadow's rendering path.
    static func convexHull(_ points: [CGPoint]) -> [CGPoint] {
        guard points.count >= 3 else { return points }
        let sorted = points.sorted {
            $0.x == $1.x ? $0.y < $1.y : $0.x < $1.x
        }
        var lower: [CGPoint] = []
        var upper: [CGPoint] = []

        func cross(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> CGFloat {
            (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
        }

        for point in sorted {
            while lower.count >= 2,
                  cross(lower[lower.count - 2], lower[lower.count - 1], point) <= 0 {
                lower.removeLast()
            }
            lower.append(point)
        }
        for point in sorted.reversed() {
            while upper.count >= 2,
                  cross(upper[upper.count - 2], upper[upper.count - 1], point) <= 0 {
                upper.removeLast()
            }
            upper.append(point)
        }
        lower.removeLast()
        upper.removeLast()
        return lower + upper
    }

    static func shadowOffset(for pose: PencilHoverPoseData) -> CGSize {
        let hoverDistance = min(max(pose.hoverDistance, 0), 1)
        let distance = 6 + (hoverDistance * 18) + ((.pi / 2 - altitude(for: pose)) * 12)
        var direction = shaftVector(for: pose)
        let length = sqrt((direction.dx * direction.dx) + (direction.dy * direction.dy))
        if length < 0.01 {
            direction = CGVector(dx: 0, dy: 1)
        } else {
            direction.dx /= length
            direction.dy /= length
        }
        return CGSize(width: direction.dx * distance, height: direction.dy * distance)
    }
}

struct PencilModelView: UIViewRepresentable {
    let pose: PencilHoverPoseData
    let isShadow: Bool

    init(pose: PencilHoverPoseData, isShadow: Bool = false) {
        self.pose = pose
        self.isShadow = isShadow
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(isShadow: isShadow)
    }

    func makeUIView(context: Context) -> SCNView {
        context.coordinator.view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.update(pose: pose)
    }

    final class Coordinator: NSObject {
        let view = SCNView()
        let isShadow: Bool
        private let scene = SCNScene()
        private let poseNode = SCNNode()
        private let tiltNode = SCNNode()
        private let flatSideNode = SCNNode()
        private let rollNode = SCNNode()
        private let cameraNode = SCNNode()

        init(isShadow: Bool) {
            self.isShadow = isShadow
            super.init()
            view.backgroundColor = .clear
            view.isUserInteractionEnabled = false
            view.allowsCameraControl = false
            view.autoenablesDefaultLighting = false
            view.preferredFramesPerSecond = 60
            // Render on hover-data changes, not continuously while hidden.
            // Multisampling keeps the small FBX silhouette smooth.
            view.rendersContinuously = false
            view.isPlaying = true
            view.antialiasingMode = .multisampling4X

            let camera = SCNCamera()
            camera.usesOrthographicProjection = true
            camera.orthographicScale = Double(PencilPoseTransform.orthographicSize / 2)
            camera.zNear = 0.1
            camera.zFar = 500
            cameraNode.camera = camera
            scene.rootNode.addChildNode(cameraNode)
            view.pointOfView = cameraNode

            poseNode.addChildNode(tiltNode)
            tiltNode.addChildNode(flatSideNode)
            flatSideNode.addChildNode(rollNode)
            // This fixed barrel rotation puts the model's flat side up. Roll
            // is a child transform around the FBX long axis, before this fixed
            // rotation, and is shared by model and shadow. The converted asset
            // already contains the uniform scale, so no additional node scale
            // is applied here.
            flatSideNode.eulerAngles = SCNVector3(x: 0, y: 0, z: .pi / 2)
            rollNode.addChildNode(makeNode(mesh: PencilModelGeometry.tip()))
            rollNode.addChildNode(makeNode(mesh: PencilModelGeometry.shaft()))
            scene.rootNode.addChildNode(poseNode)
            addLighting()
            view.scene = scene
        }

        func update(pose: PencilHoverPoseData) {
            let altitude = PencilPoseTransform.altitude(for: pose)
            poseNode.eulerAngles = SCNVector3(x: 0, y: 0, z: Float(-pose.azimuth))
            tiltNode.eulerAngles = SCNVector3(
                x: Float(altitude - CGFloat.pi / 2),
                y: 0,
                z: 0
            )
            rollNode.eulerAngles = SCNVector3(
                x: 0,
                y: 0,
                z: Float(PencilPoseTransform.roll(for: pose))
            )
            let midpoint = PencilPoseTransform.midpoint(inScene: pose)
            cameraNode.position = SCNVector3(x: midpoint.x, y: midpoint.y, z: 250)
            cameraNode.look(at: SCNVector3(x: midpoint.x, y: midpoint.y, z: 0))
            view.setNeedsDisplay()
        }

        private func makeNode(mesh: PencilMesh) -> SCNNode {
            let geometry = mesh.makeGeometry()
            let material = SCNMaterial()
            if isShadow {
                // A shadow is a silhouette, never a textured copy of the logo.
                material.diffuse.contents = UIColor.black
                material.lightingModel = .constant
                material.specular.contents = nil
            } else {
                if let texture = mesh.texture {
                    material.diffuse.contents = texture
                } else {
                    // The FBX material color is the honest fallback if an
                    // image resource is unavailable; no texture is invented.
                    material.diffuse.contents = uiColor(mesh.material.diffuseColor)
                }
                material.specular.contents = uiColor(mesh.material.specularColor)
                material.specular.intensity = mesh.material.specularIntensity
                material.shininess = mesh.material.shininess
                material.lightingModel = .physicallyBased
            }
            material.isDoubleSided = true
            geometry.materials = [material]
            let node = SCNNode(geometry: geometry)
            node.opacity = isShadow ? 1 : 0.62
            return node
        }

        private func uiColor(_ color: SCNVector3) -> UIColor {
            UIColor(
                red: CGFloat(color.x),
                green: CGFloat(color.y),
                blue: CGFloat(color.z),
                alpha: 1
            )
        }

        private func addLighting() {
            let ambient = SCNNode()
            let ambientLight = SCNLight()
            ambientLight.type = .ambient
            ambientLight.color = UIColor(white: 0.85, alpha: 1)
            ambient.light = ambientLight
            scene.rootNode.addChildNode(ambient)

            let key = SCNNode()
            let keyLight = SCNLight()
            keyLight.type = .omni
            keyLight.color = UIColor.white
            key.light = keyLight
            key.position = SCNVector3(x: 80, y: 120, z: 180)
            scene.rootNode.addChildNode(key)
        }
    }
}

struct PencilShadow: View {
    let pose: PencilHoverPoseData
    let isTouching: Bool

    var body: some View {
        // The reflection is a separate exact-PNC2 renderer. It deliberately
        // does not reuse PencilModelView's roll, silhouette offset, or blur.
        PencilReflectionRepresentable(pose: pose, isTouching: isTouching)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .allowsHitTesting(false)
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
                    PencilShadow(pose: pose, isTouching: state.isTouching)
                    let centerOffset = PencilPoseTransform.overlayCenterOffset(for: pose)
                    PencilModelView(pose: pose)
                        .frame(
                            width: PencilPoseTransform.viewSize.width,
                            height: PencilPoseTransform.viewSize.height
                        )
                        .position(
                            x: pose.location.x + centerOffset.width,
                            y: pose.location.y + centerOffset.height
                        )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .opacity(state.visibility)
            .animation(.easeInOut(duration: state.fadeDuration), value: state.visibility)
            .allowsHitTesting(false)
            .zIndex(4000)
        }
        .allowsHitTesting(false)
        .zIndex(4000)
    }
}
