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
    static let orthographicSize: CGFloat = 190

    // UIKit's altitude is zero for a stylus parallel to the screen and pi/2
    // for one perpendicular to it. Zero can also mean unsupported data; use a
    // readable three-dimensional fallback in that case.
    static func altitude(for pose: PencilHoverPoseData) -> CGFloat {
        guard pose.altitude > 0.01 else { return .pi / 3 }
        return min(max(pose.altitude, 0), .pi / 2)
    }

    static func shaftVector(for pose: PencilHoverPoseData) -> CGVector {
        let altitude = altitude(for: pose)
        let projectedLength = cos(altitude)
        // SceneKit's y axis points up, UIKit's points down. The fixed pose
        // rotation therefore uses the azimuth directly in UIKit coordinates.
        return CGVector(
            dx: projectedLength * sin(pose.azimuth),
            dy: projectedLength * cos(pose.azimuth)
        )
    }

    static func midpoint(inScene pose: PencilHoverPoseData) -> SCNVector3 {
        let altitude = altitude(for: pose)
        let projectedLength = cos(altitude)
        let halfLength = modelLength / 2
        return SCNVector3(
            x: Float(halfLength * projectedLength * sin(pose.azimuth)),
            y: Float(-halfLength * projectedLength * cos(pose.azimuth)),
            z: Float(halfLength * sin(altitude))
        )
    }

    static func overlayCenterOffset(for pose: PencilHoverPoseData) -> CGSize {
        let vector = shaftVector(for: pose)
        let pixelsPerUnit = viewSize.height / orthographicSize
        let halfLength = modelLength / 2
        return CGSize(
            width: halfLength * vector.dx * pixelsPerUnit,
            height: halfLength * vector.dy * pixelsPerUnit
        )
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
            poseNode.eulerAngles = SCNVector3(x: 0, y: 0, z: Float(pose.azimuth))
            tiltNode.eulerAngles = SCNVector3(
                x: Float(CGFloat.pi / 2 - altitude),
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
        let altitude = PencilPoseTransform.altitude(for: pose)
        // Shadow direction and size use altitude, azimuth and hover distance.
        // roll is intentionally absent: barrel roll must not rotate the shadow.
        let distance = 8 + (pose.hoverDistance * 18) + ((.pi / 2 - altitude) * 20)
        let offset = CGSize(
            width: cos(pose.azimuth) * distance,
            height: sin(pose.azimuth) * distance
        )
        let width = 24 + ((.pi / 2 - altitude) * 18) + (pose.hoverDistance * 8)
        let height = 7 + (pose.hoverDistance * 4)
        return Ellipse()
            .fill(Color.black.opacity(0.10 + ((1 - pose.hoverDistance) * 0.10)))
            .frame(width: width, height: height)
            .blur(radius: 4 + (pose.hoverDistance * 8))
            .offset(offset)
            .allowsHitTesting(false)
    }
}

struct PencilHoverOverlay: View {
    @ObservedObject private var state = PencilHoverOverlayState.shared
    @State private var lastPose: PencilHoverPoseData?

    var body: some View {
        GeometryReader { proxy in
            let pose = state.pose ?? lastPose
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
            .opacity(state.pose == nil ? 0 : 1)
            .animation(.easeInOut(duration: 0.18), value: state.pose != nil)
            .allowsHitTesting(false)
            .zIndex(2000)
            .onChange(of: state.pose) { newPose in
                if let newPose { lastPose = newPose }
            }
        }
        .allowsHitTesting(false)
        .zIndex(2000)
    }
}
