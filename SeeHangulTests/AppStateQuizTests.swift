//
//  AppStateQuizTests.swift
//  SeeHangulTests
//

import Foundation
import Testing
@testable import SeeHangul

@MainActor
@Suite(.serialized)
struct AppStateQuizTests {

    /// Each test gets its own defaults suite and its own store directory, so
    /// nothing leaks between runs.
    private func makeState() -> AppState {
        let defaults = UserDefaults(suiteName: "AppStateQuizTests-\(UUID().uuidString)")!
        return AppState(defaults: defaults, store: ScanStore(), resettingStore: true)
    }

    private func word(_ hangul: String, room: Word.Room) -> Word {
        Word(hangul: hangul,
             romanization: "ro",
             gloss: "gloss",
             room: room,
             topikLevel: 1,
             sentence: .init(korean: "\(hangul)이 있어요.", english: "There is a thing."))
    }

    @Test func accuracyIsUnknownUntilSomethingIsAnswered() {
        #expect(makeState().quizAccuracy == nil)
    }

    @Test func aRoomShortOfFiveWordsOffersNoSticker() {
        let state = makeState()
        for index in 0..<4 {
            state.save(word("컵\(index)", room: .kitchen), photo: nil)
        }
        #expect(state.pendingSticker == nil)
    }

    @Test func aFullRoomOffersItsSticker() {
        let state = makeState()
        for index in 0..<5 {
            state.save(word("컵\(index)", room: .kitchen), photo: nil)
        }
        let sticker = state.pendingSticker
        #expect(sticker?.room == "Kitchen")
        #expect(sticker?.collected == 5)
        #expect(sticker?.total == 5)
        // The oldest saved word in the room carries the glyph.
        #expect(sticker?.glyph == "컵")
    }

    @Test func aSnapshotWrittenBeforeQuizTrackingStillLoads() throws {
        // The shape ScanStore wrote before this change: no quiz fields at all.
        let legacy = """
        {"words":[],"xp":40,"todayCount":2,"streakDays":12,"bestStreak":19,
         "day":"2001-01-01T00:00:00Z"}
        """
        let data = Data(legacy.utf8)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let snapshot = try decoder.decode(ScanStore.Snapshot.self, from: data)

        #expect(snapshot.xp == 40)
        #expect(snapshot.answered == 0)
        #expect(snapshot.correctAnswers == 0)
        #expect(snapshot.acknowledgedStickers.isEmpty)
    }
}
