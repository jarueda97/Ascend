import SwiftUI
import AVFoundation

/// SwiftUI wrapper around an `AVCaptureVideoPreviewLayer`. Keeps the front-camera
/// preview horizon-level and mirrored (natural "selfie" view).
///
/// Orientation is driven by `AVCaptureDevice.RotationCoordinator` rather than a
/// hardcoded angle: the session is configured *after* this view is created, so at
/// `makeUIView` the preview connection doesn't exist yet and a one-shot angle set
/// silently no-ops — which left the front preview inverted. The coordinator applies
/// the correct angle reactively (and we retry on `updateUIView`) once the
/// connection is live.
struct CameraView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> CameraPreviewView {
        let view = CameraPreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        context.coordinator.refresh(previewLayer: view.previewLayer, session: session)
        return view
    }

    func updateUIView(_ uiView: CameraPreviewView, context: Context) {
        // The parent re-renders at pose FPS; retry until the session has an input
        // and the preview connection is ready, then keep orientation correct.
        context.coordinator.refresh(previewLayer: uiView.previewLayer, session: session)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        private weak var previewLayer: AVCaptureVideoPreviewLayer?
        private var rotationCoordinator: AVCaptureDevice.RotationCoordinator?
        private var observation: NSKeyValueObservation?

        /// Idempotent: sets up the rotation coordinator once the camera input
        /// exists, then applies the current horizon-level angle + mirroring.
        func refresh(previewLayer: AVCaptureVideoPreviewLayer, session: AVCaptureSession) {
            self.previewLayer = previewLayer

            if rotationCoordinator == nil {
                guard let device = session.inputs
                    .compactMap({ ($0 as? AVCaptureDeviceInput)?.device })
                    .first(where: { $0.hasMediaType(.video) }) else { return }  // input not ready yet
                let rc = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: previewLayer)
                rotationCoordinator = rc
                observation = rc.observe(\.videoRotationAngleForHorizonLevelPreview,
                                         options: [.initial, .new]) { [weak self] rc, _ in
                    self?.apply(angle: rc.videoRotationAngleForHorizonLevelPreview)
                }
            }
            if let rc = rotationCoordinator { apply(angle: rc.videoRotationAngleForHorizonLevelPreview) }
        }

        private func apply(angle: CGFloat) {
            guard let connection = previewLayer?.connection else { return }
            if connection.isVideoRotationAngleSupported(angle) {
                connection.videoRotationAngle = angle
            }
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = true   // selfie mirror
            }
        }
    }
}

final class CameraPreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
}
