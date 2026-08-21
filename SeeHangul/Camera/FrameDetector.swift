//
//  FrameDetector.swift
//  SeeHangul
//
//  The bridge between the capture queue and the screen. Video frames arrive at
//  whatever rate the camera feels like; detection runs on a few of them and the
//  rest are dropped on the floor. What comes out is a stream of plain values,
//  which is the only shape safe to hand to the main actor.
//

import AVFoundation
import CoreMedia
import CoreVideo

/// One detector pass: what was found, and how big the frame was, so the view
/// can place the boxes.
struct DetectionFrame: Sendable, Equatable {
    var sightings: [ObjectSighting]
    var frameSize: CGSize
}

/// `@unchecked Sendable` because every mutation happens on the one serial queue
/// the video output is configured with, and nothing else touches this object.
final class FrameDetector: NSObject, @unchecked Sendable {
    /// Five passes a second. Fast enough that a pin keeps up with a hand-held
    /// phone, slow enough to leave the camera thermal headroom.
    static let interval: CFTimeInterval = 0.2

    let frames: AsyncStream<DetectionFrame>

    private let detector = LiveObjectDetector()
    private let continuation: AsyncStream<DetectionFrame>.Continuation
    private var lastRun: CFTimeInterval = 0
    private var isEnabled = true

    override init() {
        var escaped: AsyncStream<DetectionFrame>.Continuation!
        // Only the newest pass matters; a stale one would drag pins backwards.
        frames = AsyncStream(bufferingPolicy: .bufferingNewest(1)) { escaped = $0 }
        continuation = escaped
        super.init()
    }

    deinit {
        continuation.finish()
    }

    /// Detection pauses during a hold — the still capture and the mascot moment
    /// own the viewfinder then, and the pins would only argue with them.
    func setEnabled(_ enabled: Bool, on queue: DispatchQueue) {
        queue.async { [self] in isEnabled = enabled }
    }
}

extension FrameDetector: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard isEnabled else { return }

        let now = CACurrentMediaTime()
        guard now - lastRun >= Self.interval else { return }
        lastRun = now

        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        // The connection delivers the buffer already upright, so Vision needs
        // no further orientation hint.
        let size = CGSize(width: CVPixelBufferGetWidth(buffer),
                          height: CVPixelBufferGetHeight(buffer))
        let sightings = detector.detect(in: buffer)

        continuation.yield(DetectionFrame(sightings: sightings, frameSize: size))
    }
}
