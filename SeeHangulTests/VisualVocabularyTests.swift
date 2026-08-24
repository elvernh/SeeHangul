//
//  VisualVocabularyTests.swift
//  SeeHangulTests
//

import Testing
@testable import SeeHangul

struct VisualVocabularyTests {

    private var cup: Word { WordCatalog.word(forHangul: "컵")! }
    private var book: Word { WordCatalog.word(forHangul: "책")! }

    @Test func nearestVectorWins() {
        let vocabulary = VisualVocabulary(entries: [
            .init(word: cup, prompt: "a cup", vector: [1, 0]),
            .init(word: book, prompt: "a book", vector: [0, 1]),
        ])

        let match = vocabulary.match([0.9, 0.1])

        #expect(match?.word == cup)
        #expect((match?.score ?? 0) > 0.9)
    }

    @Test func aScoreBelowTheFloorReturnsNil() {
        let vocabulary = VisualVocabulary(entries: [
            .init(word: cup, prompt: "a cup", vector: [1, 0]),
            .init(word: book, prompt: "a book", vector: [0, 1]),
        ])

        #expect(vocabulary.match([-1, -1]) == nil)
    }

    @Test func nearIdenticalScoresFailTheMarginGate() {
        let vocabulary = VisualVocabulary(entries: [
            .init(word: cup, prompt: "a cup", vector: [1, 0]),
            .init(word: book, prompt: "a book", vector: [0.999, 0.045]),
        ])

        #expect(vocabulary.match([1, 0]) == nil)
    }

    @Test func aMeasuredScoreBetweenTheOldAndNewFloorsNowMatches() {
        let vocabulary = VisualVocabulary(entries: [
            .init(word: cup, prompt: "a cup", vector: [1, 0, 0]),
            .init(word: book, prompt: "a book", vector: [0, 1, 0]),
        ])

        let match = vocabulary.match([0.2, 0, 1])

        #expect(match?.word == cup)
        #expect((match?.score ?? 0) > 0.18)
        #expect((match?.score ?? 0) < 0.22)
    }

    @Test func anUnknownHangulEntryIsSkipped() {
        let vocabulary = VisualVocabulary(entries: [
            .init(hangul: "없는단어", prompt: "an unknown word", vector: [1, 0]),
            .init(word: cup, prompt: "a cup", vector: [0.96, 0.28]),
        ])

        let match = vocabulary.match([1, 0])

        #expect(match?.word == cup)
    }
}
