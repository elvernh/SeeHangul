//
//  HangulTests.swift
//  SeeHangulTests
//

import Testing
@testable import SeeHangul

struct HangulTests {

    @Test func decomposesASyllableWithoutAFinal() {
        let letters = Hangul.jamo(of: "가")
        #expect(letters.map(\.glyph) == ["ㄱ", "ㅏ"])
        #expect(letters.map(\.sound) == ["g", "a"])
    }

    @Test func decomposesASyllableWithAFinal() {
        let letters = Hangul.jamo(of: "감")
        #expect(letters.map(\.glyph) == ["ㄱ", "ㅏ", "ㅁ"])
        #expect(letters.map(\.sound) == ["g", "a", "m"])
    }

    @Test func readsEverySyllableOfAWord() {
        #expect(Hangul.jamo(of: "사과").map(\.glyph) == ["ㅅ", "ㅏ", "ㄱ", "ㅘ"])
    }

    @Test func skipsScalarsOutsideTheSyllableBlock() {
        #expect(Hangul.jamo(of: "Mira").isEmpty)
        #expect(Hangul.jamo(of: "안, ok").map(\.glyph) == ["ㅇ", "ㅏ", "ㄴ"])
    }

    @Test func readsEveryLetterOfAMultiSyllableWord() {
        #expect(Hangul.jamo(of: "아침").map(\.glyph) == ["ㅇ", "ㅏ", "ㅊ", "ㅣ", "ㅁ"])
    }

    @Test func groupsLettersBySyllable() {
        let syllables = Hangul.syllables(of: "아침")
        #expect(syllables.map(\.glyph) == ["아", "침"])
        #expect(syllables.map { $0.letters.map(\.glyph) } == [["ㅇ", "ㅏ"], ["ㅊ", "ㅣ", "ㅁ"]])
    }

    @Test func readsASyllableWithoutItsSilentInitial() {
        #expect(Hangul.syllables(of: "아침").map(\.sound) == ["a", "chim"])
        #expect(Hangul.syllables(of: "사과").map(\.sound) == ["sa", "gwa"])
    }

    /// `ForEach` needs one identity per card, and a word repeats its letters.
    @Test func givesRepeatedLettersDistinctIdentities() {
        let letters = Hangul.jamo(of: "사람")
        #expect(letters.map(\.glyph) == ["ㅅ", "ㅏ", "ㄹ", "ㅏ", "ㅁ"])
        #expect(Set(letters.map(\.id)).count == letters.count)
    }

    @Test func acceptsHangulWordsAndSentences() {
        #expect(Hangul.isHangul("컵"))
        #expect(Hangul.isHangul("사다리가 높아요."))
        #expect(Hangul.isHangul("ㄱ"))
    }

    @Test func rejectsAnythingWrittenInAnotherScript() {
        #expect(!Hangul.isHangul("cup"))
        #expect(!Hangul.isHangul("컵 cup"))
        #expect(!Hangul.isHangul("컵1"))
        #expect(!Hangul.isHangul(""))
        #expect(!Hangul.isHangul("   "))
        #expect(!Hangul.isHangul("."))
    }
}
