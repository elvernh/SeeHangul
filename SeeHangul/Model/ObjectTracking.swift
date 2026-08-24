//
//  ObjectTracking.swift
//  SeeHangul
//
//  Detection runs a few times a second; the label has to look like it is glued
//  to the object at sixty. That gap is what this file closes — sightings come
//  in, tracks come out, and a track keeps its identity, eases towards the latest
//  target, and outlives a frame or two of the detector losing sight of it.
//
//  Pure value logic, no Vision, no camera. That is what makes it testable.
//

import CoreGraphics
import Foundation

/// One object the detector named in a single frame. Bounds are Vision's own
/// normalised space — origin bottom-left, relative to the frame it came from.
struct ObjectSighting: Sendable, Equatable {
    var word: Word
    var bounds: CGRect
    var confidence: Float
}

/// A sighting that has survived long enough to be worth drawing, carried
/// forward across frames.
struct ObjectTrack: Identifiable, Equatable {
    /// Stable for the life of this track, including when the detector relabels it.
    let id: UUID

    var word: Word
    /// The box currently drawn by the overlay.
    var bounds: CGRect
    /// The latest detector box. `advance(to:)` eases `bounds` towards it.
    var target: CGRect
    var confidence: Float
    var sightingCount: Int
    var lastSeen: TimeInterval
    /// Normalised box-origin velocity, in units per second, from the latest
    /// pair of detector updates.
    var velocity: CGVector

    init(word: Word,
         bounds: CGRect,
         confidence: Float,
         sightingCount: Int,
         lastSeen: TimeInterval) {
        id = UUID()
        self.word = word
        self.bounds = bounds
        target = bounds
        self.confidence = confidence
        self.sightingCount = sightingCount
        self.lastSeen = lastSeen
        velocity = .zero
    }
}

/// The set of live tracks, updated one detector pass at a time.
struct ObjectTrackSet: Equatable {
    /// Time constant for the frame-rate-independent target interpolation.
    static let tau: TimeInterval = 0.05
    /// Project a recent target forward by roughly one display-sized motion
    /// horizon so a label meets a moving object instead of trailing it.
    static let velocityLeadTime: TimeInterval = 0.05
    /// Bound one bad detector delta to a small normalized movement.
    static let maximumLead: CGFloat = 0.012
    /// Velocity is only predictive while its target observation is recent;
    /// stale velocity must settle back onto the detector target.
    static let velocityMemory: TimeInterval = 0.12
    /// How long a track survives without being seen again. Roughly three
    /// detector passes — enough to ride out a blurred frame, short enough that
    /// a pin does not linger over an object that has left the shot.
    static let memory: TimeInterval = 0.7
    /// A single frame is not evidence. Two in a row is.
    static let minimumSightings = 2
    /// More than this and the viewfinder is a wall of cards.
    static let maxVisible = 3
    /// Ignore tiny normalised box changes so detector noise cannot wobble a
    /// resting card.
    static let targetDeadband: CGFloat = 0.004

    private static let minimumMatchIoU: CGFloat = 0.3

    private(set) var tracks: [ObjectTrack] = []
    private var lastAdvanceTime: TimeInterval? = nil

    /// The tracks worth drawing, steadiest first.
    var visible: [ObjectTrack] {
        var onePerWord: [ObjectTrack] = []
        for track in tracks where track.sightingCount >= Self.minimumSightings {
            if let index = onePerWord.firstIndex(where: { $0.word.hangul == track.word.hangul }) {
                if track.confidence > onePerWord[index].confidence {
                    onePerWord[index] = track
                }
            } else {
                onePerWord.append(track)
            }
        }

        return onePerWord
            .sorted { $0.confidence > $1.confidence }
            .prefix(Self.maxVisible)
            .map { $0 }
    }

    /// Folds one detector pass in and drops whatever has gone stale. Detection
    /// only changes a target; drawing motion happens in `advance(to:)`.
    mutating func update(with sightings: [ObjectSighting], at time: TimeInterval) {
        for sighting in sightings {
            var bestIndex: Int?
            var bestIoU: CGFloat = 0
            for index in tracks.indices {
                let iou = tracks[index].target.intersectionOverUnion(with: sighting.bounds)
                if iou > bestIoU {
                    bestIndex = index
                    bestIoU = iou
                }
            }

            if let index = bestIndex, bestIoU >= Self.minimumMatchIoU {
                let previousTarget = tracks[index].target
                let hasMeaningfulChange = previousTarget.hasMeaningfulChange(to: sighting.bounds,
                                                                               threshold: Self.targetDeadband)
                if hasMeaningfulChange {
                    tracks[index].target = sighting.bounds
                    tracks[index].velocity = Self.velocity(from: previousTarget,
                                                            to: sighting.bounds,
                                                            over: time - tracks[index].lastSeen)
                } else {
                    tracks[index].velocity = .zero
                }
                tracks[index].word = sighting.word
                tracks[index].confidence = sighting.confidence
                tracks[index].sightingCount += 1
                tracks[index].lastSeen = time
            } else {
                tracks.append(ObjectTrack(word: sighting.word,
                                          bounds: sighting.bounds,
                                          confidence: sighting.confidence,
                                          sightingCount: 1,
                                          lastSeen: time))
            }
        }
        prune(at: time)
    }

    /// Advances all drawn boxes by the same elapsed-time interpolation step.
    mutating func advance(to time: TimeInterval) {
        guard let previousTime = lastAdvanceTime else {
            lastAdvanceTime = time
            return
        }

        let dt = min(max(time - previousTime, 0.001), 0.25)
        lastAdvanceTime = time
        let amount = CGFloat(1 - exp(-dt / Self.tau))

        for index in tracks.indices {
            let target = projectedTarget(for: tracks[index], at: time)
            tracks[index].bounds = tracks[index].bounds.blended(towards: target,
                                                               by: amount)
        }
    }

    /// Called on its own between passes so a pin fades on time even when the
    /// detector has stopped reporting entirely.
    mutating func prune(at time: TimeInterval) {
        tracks.removeAll { time - $0.lastSeen > Self.memory }
    }

    mutating func removeAll() {
        tracks.removeAll()
        lastAdvanceTime = nil
    }

    private static func velocity(from previous: CGRect,
                                 to next: CGRect,
                                 over elapsed: TimeInterval) -> CGVector {
        guard elapsed > 0 else { return .zero }
        let seconds = CGFloat(elapsed)
        return CGVector(dx: (next.minX - previous.minX) / seconds,
                        dy: (next.minY - previous.minY) / seconds)
    }

    private func projectedTarget(for track: ObjectTrack,
                                 at time: TimeInterval) -> CGRect {
        let clampedTarget = track.target.clampedToNormalizedFrame()
        guard time - track.lastSeen <= Self.velocityMemory else {
            return clampedTarget
        }

        let leadX = min(max(track.velocity.dx * CGFloat(Self.velocityLeadTime),
                            -Self.maximumLead),
                        Self.maximumLead)
        let leadY = min(max(track.velocity.dy * CGFloat(Self.velocityLeadTime),
                            -Self.maximumLead),
                        Self.maximumLead)
        return clampedTarget.offsetBy(dx: leadX, dy: leadY)
            .clampedToNormalizedFrame()
    }
}

extension CGRect {
    /// The intersection-over-union of two rectangles, or zero when they do
    /// not have positive-area overlap.
    func intersectionOverUnion(with other: CGRect) -> CGFloat {
        guard width > 0, height > 0, other.width > 0, other.height > 0 else {
            return 0
        }

        let intersectionWidth = min(maxX, other.maxX) - max(minX, other.minX)
        let intersectionHeight = min(maxY, other.maxY) - max(minY, other.minY)
        guard intersectionWidth > 0, intersectionHeight > 0 else {
            return 0
        }

        let intersectionArea = intersectionWidth * intersectionHeight
        let unionArea = width * height + other.width * other.height - intersectionArea
        guard unionArea > 0 else { return 0 }
        return intersectionArea / unionArea
    }

    /// Moves each edge a fraction of the way towards `other`.
    func blended(towards other: CGRect, by amount: CGFloat) -> CGRect {
        let t = min(max(amount, 0), 1)
        func lerp(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * t }
        return CGRect(x: lerp(minX, other.minX),
                      y: lerp(minY, other.minY),
                      width: lerp(width, other.width),
                      height: lerp(height, other.height))
    }

    /// Returns whether any box component moved beyond the detector deadband.
    fileprivate func hasMeaningfulChange(to other: CGRect, threshold: CGFloat) -> Bool {
        abs(minX - other.minX) >= threshold ||
            abs(minY - other.minY) >= threshold ||
            abs(width - other.width) >= threshold ||
            abs(height - other.height) >= threshold
    }

    fileprivate func clampedToNormalizedFrame() -> CGRect {
        let clampedWidth = min(max(width, 0), 1)
        let clampedHeight = min(max(height, 0), 1)
        let clampedX = min(max(minX, 0), 1 - clampedWidth)
        let clampedY = min(max(minY, 0), 1 - clampedHeight)
        return CGRect(x: clampedX,
                      y: clampedY,
                      width: clampedWidth,
                      height: clampedHeight)
    }
}
