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

    @Test func leadingJamoTakesTheFirstThreeLetters() {
        let letters = Hangul.leadingJamo(of: "사과")
        #expect(letters.count == 3)
        #expect(letters.map(\.glyph) == ["ㅅ", "ㅏ", "ㄱ"])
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
