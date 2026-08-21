//
//  LiveLabelModel.swift
//  SeeHangul
//
//  Owns what the viewfinder is currently naming. Detector passes arrive from
//  the capture queue, get folded into the track set, and come out as a small
//  list of pins the camera screen draws over the feed.
//
//  Also carries a cameraless demo, for the same reason `ScanFlowModel` has one:
//  the simulator and the UI tests still need to see the feature work.
//

import Observation
import QuartzCore
import SwiftUI

@Observable
@MainActor
final class LiveLabelModel {
    /// How often stale tracks are swept, independent of the detector. Without
    /// this a pin would hang around whenever detection stops reporting.
    private static let pruneInterval: Duration = .milliseconds(120)

    private(set) var tracks: [ObjectTrack] = []
    /// The size of the frame the boxes are relative to. Zero until the first
    /// pass lands, which is also the signal that there is nothing to draw yet.
    private(set) var frameSize: CGSize = .zero

    private var trackSet = ObjectTrackSet()
    private var detectionTask: Task<Void, Never>?
    private var sweepTask: Task<Void, Never>?

    var hasTracks: Bool { !tracks.isEmpty }

    // MARK: - The live pass

    func start(camera: CameraSession) {
        guard detectionTask == nil else { return }

        detectionTask = Task { [weak self] in
            for await frame in camera.detections {
                guard !Task.isCancelled else { return }
                self?.apply(frame)
            }
        }
        startSweeping()
    }

    private func apply(_ frame: DetectionFrame) {
        frameSize = frame.frameSize
        trackSet.update(with: frame.sightings, at: CACurrentMediaTime())
        publish()
    }

    private func startSweeping() {
        guard sweepTask == nil else { return }
        sweepTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.pruneInterval)
                guard !Task.isCancelled else { return }
                self?.sweep()
            }
        }
    }

    private func sweep() {
        trackSet.prune(at: CACurrentMediaTime())
        publish()
    }

    private func publish() {
        let next = trackSet.visible
        guard next != tracks else { return }
        tracks = next
    }

    // MARK: - Without a camera

    /// Drifting stand-ins, so the overlay is visible in the simulator and in
    /// previews. Never runs alongside a real feed.
    func startDemo() {
        guard detectionTask == nil else { return }

        frameSize = CGSize(width: 1170, height: 2532)
        let words = Array(WordCatalog.demoWords.prefix(ObjectTrackSet.maxVisible))
        guard !words.isEmpty else { return }

        detectionTask = Task { [weak self] in
            let started = CACurrentMediaTime()
            while !Task.isCancelled {
                let elapsed = CACurrentMediaTime() - started
                let sightings = words.enumerated().map { index, word in
                    ObjectSighting(word: word,
                                   bounds: Self.demoBounds(index: index, elapsed: elapsed),
                                   confidence: 0.7 - Float(index) * 0.1)
                }
                self?.apply(DetectionFrame(sightings: sightings,
                                           frameSize: CGSize(width: 1170, height: 2532)))
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
        startSweeping()
    }

    /// A slow lissajous per word, each starting from its own corner of the
    /// frame so the three of them wander without ever piling up.
    private static func demoBounds(index: Int, elapsed: Double) -> CGRect {
        let home = [CGPoint(x: 0.14, y: 0.62),
                    CGPoint(x: 0.52, y: 0.40),
                    CGPoint(x: 0.22, y: 0.16)][index % 3]
        let phase = elapsed * 0.45 + Double(index) * 2.1
        return CGRect(x: home.x + 0.07 * sin(phase),
                      y: home.y + 0.06 * cos(phase * 0.7),
                      width: 0.24,
                      height: 0.16)
    }

    // MARK: - Teardown

    func stop() {
        detectionTask?.cancel()
        sweepTask?.cancel()
        detectionTask = nil
        sweepTask = nil
        trackSet.removeAll()
        tracks = []
    }
}
