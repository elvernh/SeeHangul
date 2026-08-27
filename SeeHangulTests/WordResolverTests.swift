//
//  WordResolverTests.swift
//  SeeHangulTests
//
//  The join between the catalog everyone shares and the words one learner
//  found. This is what lets an album entry store a key instead of a copy.
//

import Foundation
import Testing
@testable import SeeHangul

struct WordResolverTests {

    private let found = Word(hangul: "깍두기",
                             romanization: "kkak-du-gi",
                             gloss: "Radish kimchi",
                             room: .kitchen,
                             topikLevel: 2,
                             sentence: .init(korean: "깍두기가 맛있어요.", english: "The kkakdugi is tasty."))

    @Test func theCatalogAnswersForACuratedWord() throws {
        let resolver = WordResolver()
        let cup = try #require(resolver.vocabulary(for: "컵"))
        #expect(cup.gloss == "Cup")
    }

    @Test func aLearnersOwnFindAnswersForItself() throws {
        let resolver = WordResolver(discovered: [found])
        #expect(try #require(resolver.vocabulary(for: "깍두기")).gloss == "Radish kimchi")
    }

    /// The catalog wins. A word that later becomes curated is served from there
    /// without the stored row having to move.
    @Test func theCatalogWinsOverAStaleDiscoveredCopy() throws {
        var stale = try #require(WordCatalog.word(forHangul: "컵"))
        stale.gloss = "Stale"
        let resolver = WordResolver(discovered: [stale])

        #expect(try #require(resolver.vocabulary(for: "컵")).gloss == "Cup")
    }

    @Test func anEntrysOwnFieldsAreWornOverTheVocabulary() throws {
        let resolver = WordResolver()
        let word = try #require(resolver.word(forKey: "컵",
                                              masteryLevel: 2,
                                              photoRef: "a.jpg",
                                              scannedAt: .distantPast))
        #expect(word.gloss == "Cup")
        #expect(word.masteryLevel == 2)
        #expect(word.photoRef == "a.jpg")
    }

    /// A discovered word whose row went missing. The album skips it rather than
    /// inventing vocabulary for it.
    @Test func anUnknownKeyResolvesToNothing() {
        let resolver = WordResolver()
        #expect(resolver.word(forKey: "없는말", masteryLevel: 0, photoRef: nil, scannedAt: nil) == nil)
    }

    @Test func onlyAnUncuratedWordNeedsARowOfItsOwn() throws {
        #expect(WordResolver.source(of: try #require(WordCatalog.word(forHangul: "컵"))) == .catalog)
        #expect(WordResolver.source(of: found) == .discovered)
    }
}
