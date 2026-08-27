//
//  ObjectTrackingTests.swift
//  SeeHangulTests
//

import CoreGraphics
import Foundation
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
        #expect(tracks.visible.count == 1)
        #expect(tracks.visible.first?.word == cup)
    }

    @Test func oneWordNeverGetsTwoPins() {
        var tracks = ObjectTrackSet()
        for step in 0..<4 {
            tracks.update(with: [sighting(cup, box), sighting(cup, box.offsetBy(dx: 0.3, dy: 0))],
                          at: Double(step) * 0.2)
        }
        #expect(tracks.visible.count == 1)
    }

    @Test func duplicateWordPinsKeepTheMoreConfidentTrack() {
        var tracks = ObjectTrackSet()
        let otherBox = box.offsetBy(dx: 0.3, dy: 0)
        for step in 0..<2 {
            tracks.update(with: [sighting(cup, box, confidence: 0.4),
                                 sighting(cup, otherBox, confidence: 0.9)],
                          at: Double(step) * 0.2)
        }

        #expect(tracks.visible.count == 1)
        #expect(tracks.visible.first?.confidence == 0.9)
    }

    @Test func theSteadiestPinsComeFirstAndTheRestAreDropped() {
        var tracks = ObjectTrackSet()
        let words = Array(WordCatalog.allWords.prefix(ObjectTrackSet.maxVisible + 2))
        let sightings = words.enumerated().map { index, word in
            sighting(word,
                    CGRect(x: CGFloat(index) * 0.2,
                           y: 0.2,
                           width: 0.15,
                           height: 0.2),
                    confidence: 0.9 - Float(index) * 0.1)
        }
        tracks.update(with: sightings, at: 0)
        tracks.update(with: sightings, at: 0.2)

        #expect(tracks.visible.count == ObjectTrackSet.maxVisible)
        #expect(tracks.visible.first?.word == words.first)
    }

    // MARK: - Following

    @Test func aTrackMovesTowardsItsTargetAtAnElapsedTimeBasedRate() {
        var tracks = ObjectTrackSet()
        let initial = CGRect(x: 0, y: 0, width: 0.2, height: 0.2)
        let target = CGRect(x: 0.08, y: 0.02, width: 0.2, height: 0.2)
        tracks.update(with: [sighting(cup, initial)], at: 0)
        tracks.advance(to: 0)
        tracks.update(with: [sighting(cup, target)], at: 0.01)
        #expect(tracks.tracks[0].bounds == initial)
        tracks.advance(to: 0.1)

        let moved = tracks.tracks[0].bounds.minX
        #expect(moved > 0)
        #expect(moved < target.minX)
    }

    @Test func repeatedSightingsConvergeOnTheNewBox() {
        var tracks = ObjectTrackSet()
        let target = CGRect(x: 0.08, y: 0.02, width: 0.2, height: 0.2)
        tracks.update(with: [sighting(cup, CGRect(x: 0, y: 0, width: 0.2, height: 0.2))], at: 0)
        tracks.advance(to: 0)
        tracks.update(with: [sighting(cup, target)], at: 0.01)
        for step in 1...20 {
            tracks.advance(to: Double(step) * 0.05)
        }
        #expect(abs(tracks.tracks[0].bounds.minX - target.minX) < 0.01)
        #expect(abs(tracks.tracks[0].bounds.minY - target.minY) < 0.01)
    }

    @Test func elapsedMotionDoesNotDependOnHowManyAdvanceStepsItUses() {
        let initial = CGRect(x: 0, y: 0, width: 0.2, height: 0.2)
        let target = CGRect(x: 0.06, y: 0.02, width: 0.25, height: 0.2)

        var oneStep = ObjectTrackSet()
        oneStep.update(with: [sighting(cup, initial)], at: 0)
        oneStep.advance(to: 0)
        oneStep.update(with: [sighting(cup, target)], at: 0.01)
        oneStep.advance(to: 0.1)

        var splitIntoTwo = ObjectTrackSet()
        splitIntoTwo.update(with: [sighting(cup, initial)], at: 0)
        splitIntoTwo.advance(to: 0)
        splitIntoTwo.update(with: [sighting(cup, target)], at: 0.01)
        splitIntoTwo.advance(to: 0.05)
        splitIntoTwo.advance(to: 0.1)

        #expect(abs(oneStep.tracks[0].bounds.minX - splitIntoTwo.tracks[0].bounds.minX) < 0.000001)
        #expect(abs(oneStep.tracks[0].bounds.minY - splitIntoTwo.tracks[0].bounds.minY) < 0.000001)
        #expect(abs(oneStep.tracks[0].bounds.width - splitIntoTwo.tracks[0].bounds.width) < 0.000001)
    }

    @Test func aSteadilyMovingTrackLeadsPlainInterpolation() {
        let initial = CGRect(x: 0.1, y: 0.2, width: 0.2, height: 0.2)
        let firstTarget = initial.offsetBy(dx: 0.04, dy: 0)
        let latestTarget = firstTarget.offsetBy(dx: 0.04, dy: 0)
        var tracks = ObjectTrackSet()
        tracks.update(with: [sighting(cup, initial)], at: 0)
        tracks.advance(to: 0)
        tracks.update(with: [sighting(cup, firstTarget)], at: 0.1)
        tracks.update(with: [sighting(cup, latestTarget)], at: 0.2)
        tracks.advance(to: 0.3)

        let amount = CGFloat(1 - exp(-0.3 / ObjectTrackSet.tau))
        let plainInterpolation = initial.blended(towards: latestTarget, by: amount)
        #expect(tracks.tracks[0].bounds.minX > plainInterpolation.minX)
    }

    @Test func aStationaryTargetHasNoVelocityLead() {
        var tracks = ObjectTrackSet()
        tracks.update(with: [sighting(cup, box)], at: 0)
        tracks.advance(to: 0)
        tracks.update(with: [sighting(cup, box)], at: 0.1)
        tracks.advance(to: 0.2)

        #expect(tracks.tracks[0].bounds == box)
    }

    @Test func aWildJumpCannotLeadTheDrawnBoxPastTheClamp() {
        let initial = CGRect(x: 0.72, y: 0.2, width: 0.2, height: 0.2)
        let target = initial.offsetBy(dx: 0.07, dy: 0)
        var tracks = ObjectTrackSet()
        tracks.update(with: [sighting(cup, initial)], at: 0)
        tracks.advance(to: 0)
        tracks.update(with: [sighting(cup, target)], at: 0.01)
        tracks.advance(to: 0.1)

        let drawn = tracks.tracks[0].bounds
        #expect(drawn.maxX <= 1)
        #expect(drawn.minX <= target.minX + ObjectTrackSet.maximumLead)
    }

    @Test func overlappingBoxesKeepTheirTrackWhenTheWordChanges() {
        var tracks = ObjectTrackSet()
        tracks.update(with: [sighting(cup, box)], at: 0)
        let originalID = tracks.tracks[0].id
        tracks.update(with: [sighting(book, box.offsetBy(dx: 0.02, dy: 0.01))], at: 0.2)

        #expect(tracks.tracks.count == 1)
        #expect(tracks.tracks[0].id == originalID)
        #expect(tracks.tracks[0].word == book)
    }

    @Test func subDeadbandJitterDoesNotChangeTheTargetOrDrawnBounds() {
        var tracks = ObjectTrackSet()
        tracks.update(with: [sighting(cup, box)], at: 0)
        tracks.advance(to: 0)
        tracks.update(with: [sighting(cup, box.offsetBy(dx: 0.002, dy: -0.003))], at: 0.01)
        tracks.advance(to: 0.2)

        #expect(tracks.tracks[0].target == box)
        #expect(tracks.tracks[0].bounds == box)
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
        let bookBox = box.offsetBy(dx: 0.3, dy: 0)
        tracks.update(with: [sighting(cup, box), sighting(book, bookBox)], at: 0)
        tracks.update(with: [sighting(cup, box), sighting(book, bookBox)], at: 0.2)
        for step in 2...6 {
            tracks.update(with: [sighting(cup, box)], at: Double(step) * 0.2)
        }
        #expect(tracks.visible.map(\.word) == [cup])
    }

    @Test func resettingClearsEverything() {
        var tracks = ObjectTrackSet()
        tracks.update(with: [sighting(cup, box)], at: 0)
        tracks.removeAll()
        #expect(tracks.tracks.isEmpty)
    }
}
