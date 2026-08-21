//
//  ObjectTrackingTests.swift
//  SeeHangulTests
//

import CoreGraphics
import Testing
@testable import SeeHangul

struct ObjectTrackingTests {

    private var cup: Word { WordCatalog.word(forHangul: "컵")! }
    private var book: Word { WordCatalog.word(forHangul: "책")! }

    private func sighting(_ word: Word,
                          _ bounds: CGRect,
                          confidence: Float = 0.5) -> ObjectSighting {
        ObjectSighting(word: word, bounds: bounds, confidence: confidence)
    }

    private let box = CGRect(x: 0.2, y: 0.2, width: 0.2, height: 0.2)

    // MARK: - Surfacing

    @Test func aSingleSightingIsNotEnoughToDrawAPin() {
        var tracks = ObjectTrackSet()
        tracks.update(with: [sighting(cup, box)], at: 0)
        #expect(tracks.visible.isEmpty)
    }

    @Test func aSecondSightingSurfacesThePin() {
        var tracks = ObjectTrackSet()
        tracks.update(with: [sighting(cup, box)], at: 0)
        tracks.update(with: [sighting(cup, box)], at: 0.2)
        #expect(tracks.visible.map(\.id) == ["컵"])
    }

    @Test func oneWordNeverGetsTwoPins() {
        var tracks = ObjectTrackSet()
        for step in 0..<4 {
            tracks.update(with: [sighting(cup, box), sighting(cup, box.offsetBy(dx: 0.3, dy: 0))],
                          at: Double(step) * 0.2)
        }
        #expect(tracks.visible.count == 1)
    }

    @Test func theSteadiestPinsComeFirstAndTheRestAreDropped() {
        var tracks = ObjectTrackSet()
        let words = Array(WordCatalog.allWords.prefix(ObjectTrackSet.maxVisible + 2))
        let sightings = words.enumerated().map { index, word in
            sighting(word, box, confidence: 0.9 - Float(index) * 0.1)
        }
        tracks.update(with: sightings, at: 0)
        tracks.update(with: sightings, at: 0.2)

        #expect(tracks.visible.count == ObjectTrackSet.maxVisible)
        #expect(tracks.visible.first?.word == words.first)
    }

    // MARK: - Following

    @Test func aTrackMovesPartWayTowardsItsNewBox() {
        var tracks = ObjectTrackSet()
        tracks.update(with: [sighting(cup, CGRect(x: 0, y: 0, width: 0.2, height: 0.2))], at: 0)
        tracks.update(with: [sighting(cup, CGRect(x: 1, y: 0, width: 0.2, height: 0.2))], at: 0.2)

        let moved = tracks.tracks[0].bounds.minX
        #expect(moved > 0)
        #expect(moved < 1)
        #expect(abs(moved - ObjectTrackSet.smoothing) < 0.0001)
    }

    @Test func repeatedSightingsConvergeOnTheNewBox() {
        var tracks = ObjectTrackSet()
        let target = CGRect(x: 0.8, y: 0.5, width: 0.2, height: 0.2)
        tracks.update(with: [sighting(cup, CGRect(x: 0, y: 0, width: 0.2, height: 0.2))], at: 0)
        for step in 1...12 {
            tracks.update(with: [sighting(cup, target)], at: Double(step) * 0.2)
        }
        #expect(abs(tracks.tracks[0].bounds.minX - target.minX) < 0.01)
        #expect(abs(tracks.tracks[0].bounds.minY - target.minY) < 0.01)
    }

    // MARK: - Forgetting

    @Test func aTrackSurvivesOneMissedPass() {
        var tracks = ObjectTrackSet()
        tracks.update(with: [sighting(cup, box)], at: 0)
        tracks.update(with: [sighting(cup, box)], at: 0.2)
        tracks.update(with: [], at: 0.4)
        #expect(tracks.visible.count == 1)
    }

    @Test func aTrackIsDroppedOnceItsMemoryRunsOut() {
        var tracks = ObjectTrackSet()
        tracks.update(with: [sighting(cup, box)], at: 0)
        tracks.update(with: [sighting(cup, box)], at: 0.2)
        tracks.prune(at: 0.2 + ObjectTrackSet.memory + 0.01)
        #expect(tracks.visible.isEmpty)
    }

    @Test func losingOneObjectLeavesTheOthersAlone() {
        var tracks = ObjectTrackSet()
        tracks.update(with: [sighting(cup, box), sighting(book, box)], at: 0)
        tracks.update(with: [sighting(cup, box), sighting(book, box)], at: 0.2)
        for step in 2...6 {
            tracks.update(with: [sighting(cup, box)], at: Double(step) * 0.2)
        }
        #expect(tracks.visible.map(\.id) == ["컵"])
    }

    @Test func resettingClearsEverything() {
        var tracks = ObjectTrackSet()
        tracks.update(with: [sighting(cup, box)], at: 0)
        tracks.removeAll()
        #expect(tracks.tracks.isEmpty)
    }
}
