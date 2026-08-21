//
//  GeminiLabelerTests.swift
//  SeeHangulTests
//
//  Envelope parsing only — no network. `GeminiLabeler.label` turns every
//  failure into nil, so the part worth testing is what it does with bytes.
//

import Foundation
import Testing
@testable import SeeHangul

struct GeminiLabelerTests {

    private func envelope(_ payload: String) -> Data {
        let escaped = payload
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
        return Data("""
        {"candidates": [{"content": {"parts": [{"text": "\(escaped)"}], "role": "model"},
          "finishReason": "STOP"}],
         "usageMetadata": {"totalTokenCount": 412}}
        """.utf8)
    }

    private let answer = """
    {"recognised": true, "hangul": "사다리", "romanization": "sa-da-ri",
     "gloss": "ladder", "room": "Home", "topikLevel": 2,
     "sentenceKorean": "사다리가 높아요.", "sentenceEnglish": "The ladder is tall."}
    """

    @Test func readsTheWordOutOfAGenerateContentResponse() throws {
        let word = try #require(GeminiLabeler.word(fromResponse: envelope(answer)))
        #expect(word.hangul == "사다리")
        #expect(word.gloss == "Ladder")
        #expect(word.room == .home)
    }

    @Test func joinsAnAnswerSplitAcrossParts() throws {
        let head = String(answer.prefix(40))
        let tail = String(answer.dropFirst(40))
        let data = Data("""
        {"candidates": [{"content": {"parts": [
          {"text": "\(head.replacingOccurrences(of: "\"", with: "\\\""))"},
          {"text": "\(tail.replacingOccurrences(of: "\"", with: "\\\"").replacingOccurrences(of: "\n", with: "\\n"))"}
        ]}}]}
        """.utf8)

        #expect(GeminiLabeler.word(fromResponse: data)?.hangul == "사다리")
    }

    @Test func returnsNilWhenTheModelDeclined() {
        let declined = """
        {"recognised": false, "hangul": "", "romanization": "", "gloss": "",
         "room": "", "topikLevel": 0, "sentenceKorean": "", "sentenceEnglish": ""}
        """
        #expect(GeminiLabeler.word(fromResponse: envelope(declined)) == nil)
    }

    @Test func returnsNilForAnEmptyOrBlockedResponse() {
        #expect(GeminiLabeler.word(fromResponse: Data("{}".utf8)) == nil)
        #expect(GeminiLabeler.word(fromResponse: Data("{\"candidates\": []}".utf8)) == nil)
        #expect(GeminiLabeler.word(fromResponse: Data(#"{"promptFeedback": {"blockReason": "SAFETY"}}"#.utf8)) == nil)
    }

    @Test func returnsNilForAnErrorPayload() {
        let error = Data(#"{"error": {"code": 400, "message": "API key not valid"}}"#.utf8)
        #expect(GeminiLabeler.word(fromResponse: error) == nil)
    }

    @Test func returnsNilWhenTheModelAnsweredWithProse() {
        #expect(GeminiLabeler.word(fromResponse: envelope("Sorry, I can't tell what that is.")) == nil)
    }

    @Test func returnsNilForGarbage() {
        #expect(GeminiLabeler.word(fromResponse: Data()) == nil)
        #expect(GeminiLabeler.word(fromResponse: Data("not json at all".utf8)) == nil)
    }

    /// No key, no labeler — the app stays offline-only.
    @Test func doesNotBuildWithoutAKey() {
        #expect(GeminiLabeler(apiKey: nil) == nil)
        #expect(GeminiLabeler(apiKey: "test-key") != nil)
    }
}
