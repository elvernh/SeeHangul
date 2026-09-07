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
        return AppState(defaults: defaults,
                        scope: .email("\(UUID().uuidString)@example.com"),
                        resettingStore: true)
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
        // The shape the JSON album wrote before quiz tracking: no quiz fields
        // at all. The migration still has to read it.
        let legacy = """
        {"words":[],"xp":40,"todayCount":2,"streakDays":12,"bestStreak":19,
         "day":"2001-01-01T00:00:00Z"}
        """
        let data = Data(legacy.utf8)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let snapshot = try decoder.decode(LegacyAlbum.Snapshot.self, from: data)

        #expect(snapshot.xp == 40)
        #expect(snapshot.answered == 0)
        #expect(snapshot.correctAnswers == 0)
        #expect(snapshot.acknowledgedStickers.isEmpty)
    }

    /// The streak used to sit at whatever the last launch loaded, so a learner
    /// scanning their first word saw a zero until they quit the app.
    @Test func theFirstScanOfTheDayStartsTheStreakStraightAway() {
        let state = makeState()
        #expect(state.streakDays == 0)

        state.save(word("컵", room: .kitchen), photo: nil)

        #expect(state.streakDays == 1)
        #expect(state.bestStreak == 1)
    }

    // MARK: - Finishing a session

    @Test func aCorrectAnswerRaisesMasteryAndAWrongOneLowersIt() {
        let state = makeState()
        state.save(word("컵", room: .kitchen), photo: nil)
        state.save(word("책", room: .desk), photo: nil)

        let saved = state.savedWords
        let cup = saved.first { $0.hangul == "컵" }!
        let book = saved.first { $0.hangul == "책" }!

        state.finish(SessionResult(correct: 1, total: 2, sticker: nil),
                     answers: [QuizAnswer(word: cup, wasCorrect: true),
                               QuizAnswer(word: book, wasCorrect: false)])

        #expect(state.savedWords.first { $0.hangul == "컵" }?.masteryLevel == 1)
        // Already at zero, so a miss cannot push it below.
        #expect(state.savedWords.first { $0.hangul == "책" }?.masteryLevel == 0)
    }

    @Test func masteryStopsAtThree() {
        let state = makeState()
        state.save(word("컵", room: .kitchen), photo: nil)
        let cup = state.savedWords[0]

        for _ in 0..<5 {
            state.finish(SessionResult(correct: 1, total: 1, sticker: nil),
                         answers: [QuizAnswer(word: cup, wasCorrect: true)])
        }
        #expect(state.savedWords[0].masteryLevel == Word.maxMastery)
    }

    @Test func answeringMovesTheAccuracyCounters() {
        let state = makeState()
        state.save(word("컵", room: .kitchen), photo: nil)
        let cup = state.savedWords[0]

        state.finish(SessionResult(correct: 1, total: 2, sticker: nil),
                     answers: [QuizAnswer(word: cup, wasCorrect: true),
                               QuizAnswer(word: cup, wasCorrect: false)])

        #expect(state.answered == 2)
        #expect(state.correctAnswers == 1)
        #expect(state.quizAccuracy == 0.5)
    }

    @Test func aSessionWithNothingRightStillCountsItsAnswers() {
        let state = makeState()
        state.save(word("컵", room: .kitchen), photo: nil)
        let cup = state.savedWords[0]
        let xpBefore = state.xp

        state.finish(SessionResult(correct: 0, total: 1, sticker: nil),
                     answers: [QuizAnswer(word: cup, wasCorrect: false)])

        #expect(state.answered == 1)
        #expect(state.xp == xpBefore)
    }

    @Test func aWrongAnswerLosesAHeartAndCanBlockTheNextRound() {
        let state = makeState()
        state.save(word("컵", room: .kitchen), photo: nil)
        let cup = state.savedWords[0]
        #expect(state.hearts == Hearts.maxHearts)
        #expect(state.canStartPractice)

        for _ in 0..<Hearts.maxHearts {
            state.finish(SessionResult(correct: 0, total: 1, sticker: nil),
                         answers: [QuizAnswer(word: cup, wasCorrect: false)])
        }

        #expect(state.hearts == 0)
        #expect(!state.canStartPractice)
        #expect(state.heartsRefillAt != nil)
    }

    @Test func aStickerIsSurfacedOnceAndNeverAgain() {
        let state = makeState()
        for index in 0..<5 {
            state.save(word("컵\(index)", room: .kitchen), photo: nil)
        }
        let sticker = state.pendingSticker
        #expect(sticker != nil)

        state.finish(SessionResult(correct: 1, total: 1, sticker: sticker), answers: [])

        #expect(state.pendingSticker == nil)
    }
}
