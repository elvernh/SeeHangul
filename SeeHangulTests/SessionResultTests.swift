//
//  SessionResultTests.swift
//  SeeHangulTests
//

import Testing
@testable import SeeHangul

struct SessionResultTests {

    @Test func awardsTenXPPerCorrectAnswer() {
        #expect(SessionResult(correct: 3, total: 3).xpEarned == 30)
        #expect(SessionResult(correct: 0, total: 3).xpEarned == 0)
    }

    @Test func aPerfectRoundIsACleanSweep() {
        #expect(SessionResult(correct: 3, total: 3).title == "Clean sweep")
        #expect(SessionResult(correct: 2, total: 3).title == "Session done")
    }

    @Test func anEmptySessionIsNotACleanSweep() {
        #expect(SessionResult(correct: 0, total: 0).isCleanSweep == false)
    }

    @Test func summaryCountsTheMissesForAPartialRound() {
        #expect(SessionResult(correct: 2, total: 3).summary.hasPrefix("2 of 3 right"))
    }

    @Test func identityDoesNotAffectEquality() {
        #expect(SessionResult(correct: 2, total: 3) == SessionResult(correct: 2, total: 3))
    }

    @Test func stickerLabelReadsAsProgress() {
        let sticker = SessionResult.Sticker(glyph: "한", room: "Kitchen", collected: 5, total: 5)
        #expect(sticker.label == "New sticker: Kitchen 5/5")
    }
}
