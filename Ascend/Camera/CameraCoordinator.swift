@preconcurrency import AVFoundation
import Foundation
import QuartzCore
import UIKit

/// Owns the capture session, runs pose detection at a throttled FPS, and feeds
/// each snapshot to the squat counter + overlay presenter. Adapted from Senbon's
/// coordinator, trimmed to body-pose-only for the P0 spike.
@MainActor
final class CameraCoordinator: NSObject, ObservableObject {

    let session = AVCaptureSession()

    private let videoOutput = AVCaptureVideoDataOutput()
    private let queue = DispatchQueue(label: "ascend.camera", qos: .userInitiated)
    nonisolated(unsafe) private let detector = PoseDetector()

    private let counter: ExerciseCounter
    private let presenter: PosePresenter

    // Throttle Vision to ~15 FPS — plenty for squat cadence, far cheaper than 30/60.
    private let frameLock = NSLock()
    nonisolated(unsafe) private var _lastFrameTime: TimeInterval = 0
    nonisolated private let frameInterval: TimeInterval = 1.0 / 15.0

    @Published private(set) var isRunning = false
    @Published private(set) var hasPermission = AVCaptureDevice.authorizationStatus(for: .video) == .authorized
    @Published private(set) var configurationFailed = false

    init(counter: ExerciseCounter, presenter: PosePresenter) {
        self.counter = counter
        self.presenter = presenter
        super.init()
    }

    func requestAccessAndConfigure() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            hasPermission = true
        case .notDetermined:
            hasPermission = await AVCaptureDevice.requestAccess(for: .video)
        default:
            hasPermission = false
        }
        guard hasPermission else { return }
        configure()
    }

    func start() {
        guard hasPermission, !configurationFailed else { return }
        let session = self.session
        queue.async {
            if !session.isRunning { session.startRunning() }
        }
        isRunning = true
        // Keep the screen awake during a workout — the user isn't touching it
        // while doing reps, so the idle timer would otherwise dim + lock it.
        UIApplication.shared.isIdleTimerDisabled = true
    }

    func stop() {
        let session = self.session
        queue.async {
            if session.isRunning { session.stopRunning() }
        }
        isRunning = false
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func configure() {
        session.beginConfiguration()
        session.sessionPreset = .hd1280x720   // 720p is plenty for body pose

        for input in session.inputs { session.removeInput(input) }
        for output in session.outputs { session.removeOutput(output) }

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                   for: .video,
                                                   position: .front),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            configurationFailed = true
            return
        }
        session.addInput(input)

        videoOutput.setSampleBufferDelegate(self, queue: queue)
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        videoOutput.alwaysDiscardsLateVideoFrames = true
        if session.canAddOutput(videoOutput) {
            session.addOutput(videoOutput)
        }

        // Keep the raw buffer un-mirrored for Vision; the preview layer mirrors itself.
        if let connection = videoOutput.connection(with: .video),
           connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = false
        }

        session.commitConfiguration()
    }
}

extension CameraCoordinator: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(_ output: AVCaptureOutput,
                                   didOutput sampleBuffer: CMSampleBuffer,
                                   from connection: AVCaptureConnection) {
        let now = CACurrentMediaTime()

        frameLock.lock()
        let shouldProcess = now - _lastFrameTime >= frameInterval
        if shouldProcess { _lastFrameTime = now }
        frameLock.unlock()

        guard shouldProcess,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        // Front camera in portrait: raw buffer is landscape; .leftMirrored gives
        // Vision a portrait, mirrored view matching what the user sees on screen.
        detector.detect(in: pixelBuffer, orientation: .leftMirrored) { [weak self] snap in
            guard let snap, let self else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.counter.ingest(snap)
                self.presenter.ingest(snap)
            }
        }
    }
}
