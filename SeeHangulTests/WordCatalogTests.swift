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

    @Test func everyEntryCarriesTeachingContent() {
        for word in WordCatalog.allWords {
            #expect(!word.romanization.isEmpty)
            #expect(!word.gloss.isEmpty)
            #expect(!word.sentence.korean.isEmpty)
            #expect(!word.sentence.english.isEmpty)
        }
    }
}
