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

    private init() {}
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
        state.pose = nil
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
                // Tilt and azimuth are not delivered before iOS 16.4.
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
            state.pose = PencilHoverPoseData(
                location: sender.location(in: view),
                altitude: altitude,
                azimuth: azimuth,
                hoverDistance: hoverDistance,
                roll: roll
            )
        case .ended, .cancelled, .failed:
            state.pose = nil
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
    private static let barrelScale: Float = 2.2

    // UIKit altitude is zero for a stylus parallel to the screen and pi/2 for
    // one perpendicular to it. Zero is a real pose, not missing data. The
    // controller supplies a fallback only on systems without tilt data.
    static func altitude(for pose: PencilHoverPoseData) -> CGFloat {
        guard pose.altitude.isFinite, pose.altitude >= 0 else { return .pi / 3 }
        return min(pose.altitude, .pi / 2)
    }

    // Apply the same node transforms as PencilModelView.Coordinator to an FBX
    // vertex. The barrel's fixed z rotation and non-uniform scale are included;
    // roll is deliberately not part of the pose or its shadow.
    static func modelPoint(_ vertex: SCNVector3, for pose: PencilHoverPoseData) -> SCNVector3 {
        let altitude = Float(altitude(for: pose))
        let azimuth = Float(pose.azimuth)

        // flatSideNode: scale x/y, then rotate z by pi/2.
        let flat = SCNVector3(
            x: -vertex.y * barrelScale,
            y: vertex.x * barrelScale,
            z: vertex.z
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

    // A convex hull is a compact silhouette of the actual FBX mesh. It avoids
    // drawing 1,788 translucent triangles on top of one another while retaining
    // the pencil's tip, barrel and end-cap outline rather than an ellipse.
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

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        context.coordinator.view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.update(pose: pose)
    }

    final class Coordinator: NSObject {
        let view = SCNView()
        private let scene = SCNScene()
        private let poseNode = SCNNode()
        private let tiltNode = SCNNode()
        private let flatSideNode = SCNNode()
        private let cameraNode = SCNNode()

        override init() {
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
            // This fixed barrel rotation puts the model's flat side up. The
            // Pencil roll value is deliberately not used for the shadow.
            flatSideNode.eulerAngles = SCNVector3(x: 0, y: 0, z: .pi / 2)
            flatSideNode.scale = SCNVector3(x: 2.2, y: 2.2, z: 1)
            flatSideNode.addChildNode(makeNode(mesh: PencilModelGeometry.tip(), color: .darkGray))
            flatSideNode.addChildNode(makeNode(mesh: PencilModelGeometry.shaft(), color: .lightGray))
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
            let midpoint = PencilPoseTransform.midpoint(inScene: pose)
            cameraNode.position = SCNVector3(x: midpoint.x, y: midpoint.y, z: 250)
            cameraNode.look(at: SCNVector3(x: midpoint.x, y: midpoint.y, z: 0))
            view.setNeedsDisplay()
        }

        private func makeNode(mesh: PencilMesh, color: UIColor) -> SCNNode {
            let geometry = mesh.makeGeometry()
            let material = SCNMaterial()
            material.diffuse.contents = color
            material.specular.contents = UIColor.white
            material.shininess = 35
            material.lightingModel = .physicallyBased
            material.isDoubleSided = true
            geometry.materials = [material]
            let node = SCNNode(geometry: geometry)
            node.opacity = 0.62
            return node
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

    var body: some View {
        let hull = PencilPoseTransform.convexHull(
            PencilPoseTransform.projectedMeshPoints(for: pose)
        )
        let hoverDistance = min(max(pose.hoverDistance, 0), 1)
        let opacity = 0.08 + ((1 - hoverDistance) * 0.12)
        let blurRadius = 3 + (hoverDistance * 8)
        let center = CGPoint(
            x: PencilPoseTransform.viewSize.width / 2,
            y: PencilPoseTransform.viewSize.height / 2
        )

        return Canvas { context, _ in
            guard hull.count >= 3 else { return }
            var path = Path()
            path.move(to: CGPoint(x: center.x + hull[0].x, y: center.y + hull[0].y))
            for point in hull.dropFirst() {
                path.addLine(to: CGPoint(x: center.x + point.x, y: center.y + point.y))
            }
            path.closeSubpath()
            context.fill(path, with: .color(Color.black.opacity(opacity)))
        }
        .frame(
            width: PencilPoseTransform.viewSize.width,
            height: PencilPoseTransform.viewSize.height
        )
        .blur(radius: blurRadius)
        .offset(PencilPoseTransform.shadowOffset(for: pose))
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
                    PencilShadow(pose: pose)
                        .position(x: pose.location.x, y: pose.location.y)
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
            .opacity(state.pose == nil ? 0 : 1)
            .animation(.easeInOut(duration: 0.18), value: state.pose != nil)
            .allowsHitTesting(false)
            .zIndex(2000)
        }
        .allowsHitTesting(false)
        .zIndex(2000)
    }
}
