//
//  WordIconTests.swift
//  SeeHangulTests
//
//  Practice draws objects as icons, so every word in the catalog has to have
//  one that actually renders.
//

import Foundation
import Testing
import UIKit
@testable import SeeHangul

struct WordIconTests {

    /// The whole point of the table: a learner never meets a blank square.
    @Test func everyCatalogWordResolvesToASymbolThatExists() {
        let missing = WordCatalog.allWords.filter { UIImage(systemName: WordIcon.symbol(for: $0)) == nil }
        #expect(missing.isEmpty, "no symbol for: \(missing.map(\.gloss).prefix(10))")
    }

    @Test func everyCatalogWordIsNamedRatherThanFallingBackToItsRoom() {
        let unnamed = WordCatalog.allWords.filter { WordIcon.glyphs[$0.gloss] == nil }
        #expect(unnamed.isEmpty, "unmapped: \(unnamed.map(\.gloss).prefix(10))")
    }

    @Test func aWordTheTableDoesNotKnowFallsBackToItsRoom() {
        let invented = Word(hangul: "깍두기",
                            romanization: "kkak-du-gi",
                            gloss: "Radish kimchi",
                            room: .kitchen,
                            topikLevel: 2,
                            sentence: .init(korean: "깍두기가 맛있어요.", english: "The kkakdugi is tasty."))
        #expect(WordIcon.glyphs[invented.gloss] == nil, "the fixture must not be in the table")
        #expect(WordIcon.symbol(for: invented) == WordIcon.roomGlyph(.kitchen))
    }

    /// Every room fallback has to render too, or the fallback is no better than
    /// the thing it is catching.
    @Test func everyRoomFallbackExists() {
        for room in Word.Room.allCases {
            #expect(UIImage(systemName: WordIcon.roomGlyph(room)) != nil, "\(room.label)")
        }
        #expect(UIImage(systemName: WordIcon.fallback) != nil)
    }

    /// A recognisable one, so the table is not just internally consistent.
    @Test func aComputerLooksLikeAComputer() throws {
        let computer = try #require(WordCatalog.allWords.first { $0.gloss == "Computer" })
        #expect(WordIcon.symbol(for: computer) == "desktopcomputer")
    }
}
