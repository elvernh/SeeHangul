//
//  LabelDraftTests.swift
//  SeeHangulTests
//

import Foundation
import Testing
@testable import SeeHangul

struct LabelDraftTests {

    /// A well-formed answer for a word the catalog does not carry.
    private func draft(hangul: String = "사다리",
                       romanization: String = "sa-da-ri",
                       gloss: String = "ladder",
                       room: String = "Home",
                       topikLevel: Int = 2,
                       korean: String = "사다리가 높아요.",
                       english: String = "The ladder is tall.",
                       recognised: Bool = true) -> LabelDraft {
        LabelDraft(recognised: recognised,
                   hangul: hangul,
                   romanization: romanization,
                   gloss: gloss,
                   room: room,
                   topikLevel: topikLevel,
                   sentenceKorean: korean,
                   sentenceEnglish: english)
    }

    @Test func buildsAWordFromACompleteAnswer() throws {
        let word = try #require(draft().word)

        #expect(word.hangul == "사다리")
        #expect(word.romanization == "sa-da-ri")
        #expect(word.gloss == "Ladder")
        #expect(word.room == .home)
        #expect(word.topikLevel == 2)
        #expect(word.sentence.korean == "사다리가 높아요.")
        #expect(word.sentence.english == "The ladder is tall.")
        #expect(word.masteryLevel == 0)
        #expect(word.scannedAt == nil)
    }

    @Test func declinesWhenTheModelDeclines() {
        #expect(draft(recognised: false).word == nil)
    }

    @Test func rejectsAnAnswerInTheWrongScript() {
        #expect(draft(hangul: "ladder").word == nil)
        #expect(draft(hangul: "사다리 ladder").word == nil)
    }

    @Test func rejectsAnEmptyOrRamblingWord() {
        #expect(draft(hangul: "   ").word == nil)
        #expect(draft(hangul: String(repeating: "가", count: 13)).word == nil)
    }

    @Test func rejectsAMissingRomanizationGlossOrSentence() {
        #expect(draft(romanization: " ").word == nil)
        #expect(draft(gloss: "").word == nil)
        #expect(draft(korean: "").word == nil)
        #expect(draft(english: "  ").word == nil)
    }

    @Test func rejectsASentenceThatCameBackInEnglish() {
        #expect(draft(korean: "The ladder is tall.").word == nil)
    }

    @Test func trimsSurroundingWhitespace() throws {
        let word = try #require(draft(hangul: "  사다리\n", romanization: " sa-da-ri ").word)
        #expect(word.hangul == "사다리")
        #expect(word.romanization == "sa-da-ri")
    }

    @Test func clampsTheTopikLevelIntoRange() throws {
        #expect(try #require(draft(topikLevel: 0).word).topikLevel == 1)
        #expect(try #require(draft(topikLevel: 99).word).topikLevel == 6)
    }

    @Test func matchesARoomIgnoringCaseAndAccents() throws {
        #expect(try #require(draft(room: "kitchen").word).room == .kitchen)
        #expect(try #require(draft(room: "Cafe").word).room == .cafe)
        #expect(try #require(draft(room: " OUTDOORS ").word).room == .outdoors)
    }

    @Test func fallsBackToHomeForAnUnknownRoom() throws {
        #expect(try #require(draft(room: "Spaceship").word).room == .home)
    }

    /// A curated entry beats anything generated on the fly — the handwritten
    /// sentence and room are better than the model's.
    @Test func prefersTheCuratedEntryForAWordWeAlreadyTeach() throws {
        let curated = try #require(WordCatalog.word(forHangul: "컵"))
        let word = try #require(draft(hangul: "컵",
                                      romanization: "wrong",
                                      gloss: "wrong",
                                      room: "Street",
                                      topikLevel: 6,
                                      korean: "아무 말이나 해요.",
                                      english: "Anything.").word)

        #expect(word == curated)
    }

    @Test func decodesTheJSONTheModelIsAskedFor() throws {
        let json = """
        {"recognised": true, "hangul": "사다리", "romanization": "sa-da-ri",
         "gloss": "ladder", "room": "Home", "topikLevel": 2,
         "sentenceKorean": "사다리가 높아요.", "sentenceEnglish": "The ladder is tall."}
        """

        let decoded = try JSONDecoder().decode(LabelDraft.self, from: Data(json.utf8))
        #expect(decoded == draft())
    }
}
