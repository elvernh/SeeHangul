//
//  WordCatalogTests.swift
//  SeeHangulTests
//

import Testing
@testable import SeeHangul

struct WordCatalogTests {

    @Test func mapsAClassifierLabelToAWord() {
        #expect(WordCatalog.word(forLabel: "coffee_cup") != nil)
    }

    @Test func returnsNilForSomethingNotInTheCatalog() {
        #expect(WordCatalog.word(forLabel: "zzz_not_a_real_label") == nil)
    }

    @Test func everyEntryHasAUniqueHangulIdentifier() {
        let ids = WordCatalog.allWords.map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test func everyAliasIsUniqueAcrossTheCatalog() {
        let aliases = WordCatalog.entries.flatMap(\.aliases)
        #expect(Set(aliases).count == aliases.count)
    }

    @Test func everyEntryCarriesTeachingContent() {
        for word in WordCatalog.allWords {
            #expect(!word.romanization.isEmpty)
            #expect(!word.gloss.isEmpty)
            #expect(!word.sentence.korean.isEmpty)
            #expect(!word.sentence.english.isEmpty)
        }
    }

    @Test func everyKoreanSentenceContainsItsWord() {
        for word in WordCatalog.allWords {
            #expect(word.sentence.korean.contains(word.hangul))
        }
    }

    @Test func everyAliasIsLowercaseAndHasNoSpaces() {
        for alias in WordCatalog.entries.flatMap(\.aliases) {
            #expect(alias == alias.lowercased())
            #expect(!alias.contains(" "))
        }
    }

    @Test func catalogHasAtLeastFourHundredEightyWordsAndRoomCoverage() {
        #expect(WordCatalog.allWords.count >= 480)

        for room in Word.Room.allCases {
            let roomCount = WordCatalog.allWords.filter { $0.room == room }.count
            #expect(roomCount >= 10)
        }
    }

    @Test func everyGlossHasAtMostThreeWords() {
        for word in WordCatalog.allWords {
            let wordCount = word.gloss.split(whereSeparator: { $0.isWhitespace }).count
            #expect(wordCount <= 3)
        }
    }

    @Test func everyHangulFieldUsesSyllablesAndAtMostOneSpace() {
        for word in WordCatalog.allWords {
            let spaceCount = word.hangul.filter { $0 == " " }.count
            #expect(spaceCount <= 1)

            let containsOnlyHangulSyllables = word.hangul.unicodeScalars.allSatisfy { scalar in
                let value = Int(scalar.value)
                return value == 0x20 || (0xAC00...0xD7A3).contains(value)
            }
            #expect(containsOnlyHangulSyllables)
        }
    }
}
