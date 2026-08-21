//
//  ObjectTracking.swift
//  SeeHangul
//
//  Detection runs a few times a second; the label has to look like it is glued
//  to the object at sixty. That gap is what this file closes — sightings come
//  in, tracks come out, and a track keeps its identity, smooths its way to each
//  new box, and outlives a frame or two of the detector losing sight of it.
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
    /// One pin per word. Two cups in frame are still one 컵 to learn.
    var id: String { word.hangul }

    var word: Word
    var bounds: CGRect
    var confidence: Float
    var sightingCount: Int
    var lastSeen: TimeInterval
}

/// The set of live tracks, updated one detector pass at a time.
struct ObjectTrackSet: Equatable {
    /// How far a track moves towards its new box per pass. Low enough to damp
    /// detector jitter, high enough that the pin keeps up with a moving phone.
    static let smoothing: CGFloat = 0.45
    /// How long a track survives without being seen again. Roughly three
    /// detector passes — enough to ride out a blurred frame, short enough that
    /// a pin does not linger over an object that has left the shot.
    static let memory: TimeInterval = 0.7
    /// A single frame is not evidence. Two in a row is.
    static let minimumSightings = 2
    /// More than this and the viewfinder is a wall of cards.
    static let maxVisible = 3

    private(set) var tracks: [ObjectTrack] = []

    /// The tracks worth drawing, steadiest first.
    var visible: [ObjectTrack] {
        tracks
            .filter { $0.sightingCount >= Self.minimumSightings }
            .sorted { $0.confidence > $1.confidence }
            .prefix(Self.maxVisible)
            .map { $0 }
    }

    /// Folds one detector pass in and drops whatever has gone stale.
    mutating func update(with sightings: [ObjectSighting], at time: TimeInterval) {
        for sighting in sightings {
            if let index = tracks.firstIndex(where: { $0.word.hangul == sighting.word.hangul }) {
                tracks[index].bounds = tracks[index].bounds.blended(towards: sighting.bounds,
                                                                   by: Self.smoothing)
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

    /// Called on its own between passes so a pin fades on time even when the
    /// detector has stopped reporting entirely.
    mutating func prune(at time: TimeInterval) {
        tracks.removeAll { time - $0.lastSeen > Self.memory }
    }

    mutating func removeAll() {
        tracks.removeAll()
    }
}

extension CGRect {
    /// Moves each edge a fraction of the way towards `other`.
    func blended(towards other: CGRect, by amount: CGFloat) -> CGRect {
        let t = min(max(amount, 0), 1)
        func lerp(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * t }
        return CGRect(x: lerp(minX, other.minX),
                      y: lerp(minY, other.minY),
                      width: lerp(width, other.width),
                      height: lerp(height, other.height))
    }
}
