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
import Foundation
import os

/// One detector pass: what was found, and how big the frame was, so the view
/// can place the boxes.
struct DetectionFrame: Sendable, Equatable {
    var sightings: [ObjectSighting]
    var frameSize: CGSize
}

/// `@unchecked Sendable` because every mutation happens on the one serial queue
/// the video output is configured with, and nothing else touches this object.
final class FrameDetector: NSObject, @unchecked Sendable {
    /// The documented cadence floor. It gives a cheap pass about 16 Hz while
    /// leaving enough capture-queue and thermal headroom for the camera.
    static let interval: CFTimeInterval = 0.06
    /// Keep detection from occupying the capture queue continuously when a
    /// pass becomes expensive.
    static let headroom: CFTimeInterval = 1.5

    let frames: AsyncStream<DetectionFrame>

    private let detector = LiveObjectDetector()
    private let continuation: AsyncStream<DetectionFrame>.Continuation
    private let signposter = OSSignposter(subsystem: "com.elvernh.SeeHangul",
                                          category: "detection")
    private let logger = Logger(subsystem: "com.elvernh.SeeHangul",
                                category: "detection")
    private let logsDetectionRate = ProcessInfo.processInfo.arguments.contains("-logDetectionRate")
    private var lastRun: CFTimeInterval = 0
    private var lastDuration: CFTimeInterval = 0
    private var rateWindowStart: CFTimeInterval?
    private var ratePassCount = 0
    private var rateDuration: CFTimeInterval = 0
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
        let nextInterval = max(Self.interval, lastDuration * Self.headroom)
        guard now - lastRun >= nextInterval else { return }
        lastRun = now

        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let passStart = CACurrentMediaTime()
        let signpostID = signposter.makeSignpostID()
        let signpostState = signposter.beginInterval("Detection pass", id: signpostID)
        defer {
            let endedAt = CACurrentMediaTime()
            lastDuration = endedAt - passStart
            recordDetectionRate(duration: lastDuration, endedAt: endedAt)
            signposter.endInterval("Detection pass", signpostState)
        }

        // The connection delivers the buffer already upright, so Vision needs
        // no further orientation hint.
        let size = CGSize(width: CVPixelBufferGetWidth(buffer),
                          height: CVPixelBufferGetHeight(buffer))
        let sightings = detector.detect(in: buffer)

        continuation.yield(DetectionFrame(sightings: sightings, frameSize: size))
    }

    private func recordDetectionRate(duration: CFTimeInterval,
                                     endedAt: CFTimeInterval) {
        guard logsDetectionRate else { return }

        rateWindowStart = rateWindowStart ?? endedAt
        ratePassCount += 1
        rateDuration += duration

        guard let windowStart = rateWindowStart,
              endedAt - windowStart >= 1 else { return }

        let elapsed = endedAt - windowStart
        let passesPerSecond = Double(ratePassCount) / elapsed
        let meanDurationMilliseconds = rateDuration / Double(ratePassCount) * 1_000
        logger.info("detection rate: \(passesPerSecond, privacy: .public) passes/s; mean pass duration: \(meanDurationMilliseconds, privacy: .public) ms")

        rateWindowStart = endedAt
        ratePassCount = 0
        rateDuration = 0
    }
}
