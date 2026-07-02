import Vision
import CoreVideo
import CoreGraphics
import QuartzCore

/// A single frame of body-pose keypoints in Vision's normalized coordinate space
/// (origin bottom-left, x/y in 0...1). Body-only for the P0 spike — no hands.
struct PoseSnapshot {
    let timestamp: TimeInterval
    let nose: CGPoint?
    let neck: CGPoint?
    let leftShoulder: CGPoint?
    let rightShoulder: CGPoint?
    let leftElbow: CGPoint?
    let rightElbow: CGPoint?
    let leftWrist: CGPoint?
    let rightWrist: CGPoint?
    let leftHip: CGPoint?
    let rightHip: CGPoint?
    let leftKnee: CGPoint?
    let rightKnee: CGPoint?
    let leftAnkle: CGPoint?
    let rightAnkle: CGPoint?

    /// True when we can see at least one full leg — the minimum needed to
    /// measure a knee angle for squat counting.
    var hasLowerBody: Bool {
        (leftHip != nil && leftKnee != nil && leftAnkle != nil) ||
        (rightHip != nil && rightKnee != nil && rightAnkle != nil)
    }

    /// (parent, child) joint pairs that form the drawable skeleton.
    static let skeletonEdges: [(KeyPath<PoseSnapshot, CGPoint?>, KeyPath<PoseSnapshot, CGPoint?>)] = [
        (\.neck, \.nose),
        (\.neck, \.leftShoulder),
        (\.neck, \.rightShoulder),
        (\.leftShoulder, \.leftElbow),
        (\.leftElbow, \.leftWrist),
        (\.rightShoulder, \.rightElbow),
        (\.rightElbow, \.rightWrist),
        (\.leftShoulder, \.leftHip),
        (\.rightShoulder, \.rightHip),
        (\.leftHip, \.rightHip),
        (\.leftHip, \.leftKnee),
        (\.leftKnee, \.leftAnkle),
        (\.rightHip, \.rightKnee),
        (\.rightKnee, \.rightAnkle),
    ]

    static let allJoints: [KeyPath<PoseSnapshot, CGPoint?>] = [
        \.nose, \.neck,
        \.leftShoulder, \.rightShoulder,
        \.leftElbow, \.rightElbow,
        \.leftWrist, \.rightWrist,
        \.leftHip, \.rightHip,
        \.leftKnee, \.rightKnee,
        \.leftAnkle, \.rightAnkle,
    ]
}

/// Interior angle (degrees) at vertex `b` formed by segments b→a and b→c.
/// Coordinate-system agnostic, so preview mirroring/rotation don't affect it.
func angleDeg(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> Double {
    let v1 = CGPoint(x: a.x - b.x, y: a.y - b.y)
    let v2 = CGPoint(x: c.x - b.x, y: c.y - b.y)
    let dot = v1.x * v2.x + v1.y * v2.y
    let m1 = hypot(v1.x, v1.y)
    let m2 = hypot(v2.x, v2.y)
    guard m1 > 0, m2 > 0 else { return .nan }
    let cosv = max(-1, min(1, dot / (m1 * m2)))
    return acos(cosv) * 180 / .pi
}

/// Runs `VNDetectHumanBodyPoseRequest` on camera frames off the main thread and
/// returns a lightweight `PoseSnapshot`. Adapted from Senbon's detector.
final class PoseDetector {
    private let bodyRequest = VNDetectHumanBodyPoseRequest()
    private let queue = DispatchQueue(label: "ascend.pose", qos: .userInitiated)

    func detect(in pixelBuffer: CVPixelBuffer,
                orientation: CGImagePropertyOrientation = .leftMirrored,
                completion: @escaping (PoseSnapshot?) -> Void) {
        queue.async { [bodyRequest] in
            let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer,
                                                orientation: orientation,
                                                options: [:])
            do {
                try handler.perform([bodyRequest])
                guard let obs = bodyRequest.results?.first else {
                    completion(nil)
                    return
                }
                completion(Self.snapshot(from: obs))
            } catch {
                completion(nil)
            }
        }
    }

    private static func snapshot(from observation: VNHumanBodyPoseObservation) -> PoseSnapshot {
        func point(_ joint: VNHumanBodyPoseObservation.JointName) -> CGPoint? {
            guard let recognized = try? observation.recognizedPoint(joint),
                  recognized.confidence > 0.3 else { return nil }
            return CGPoint(x: recognized.location.x, y: recognized.location.y)
        }
        return PoseSnapshot(
            timestamp: CACurrentMediaTime(),
            nose: point(.nose),
            neck: point(.neck),
            leftShoulder: point(.leftShoulder),
            rightShoulder: point(.rightShoulder),
            leftElbow: point(.leftElbow),
            rightElbow: point(.rightElbow),
            leftWrist: point(.leftWrist),
            rightWrist: point(.rightWrist),
            leftHip: point(.leftHip),
            rightHip: point(.rightHip),
            leftKnee: point(.leftKnee),
            rightKnee: point(.rightKnee),
            leftAnkle: point(.leftAnkle),
            rightAnkle: point(.rightAnkle)
        )
    }
}
