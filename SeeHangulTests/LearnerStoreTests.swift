//
//  LearnerStoreTests.swift
//  SeeHangulTests
//
//  One database per learner. The migration off the JSON album that came before
//  it is `LegacyAlbumTests`.
//

import Foundation
import Testing
import UIKit
@testable import SeeHangul

@Suite(.serialized)
struct LearnerStoreTests {

    private func scope() -> UserScope? { UserScope.email("\(UUID().uuidString)@example.com") }

    private func word(_ hangul: String, room: Word.Room = .kitchen) -> Word {
        Word(hangul: hangul,
             romanization: "ro",
             gloss: "gloss",
             room: room,
             topikLevel: 1,
             sentence: .init(korean: "\(hangul)이 있어요.", english: "There is a thing."))
    }

    // MARK: - The database exists

    /// Opening a store for a learner is what creates their database. Nothing
    /// else has to be called first.
    @Test func openingAStoreCreatesTheLearnersDatabase() throws {
        let store = LearnerStore(scope: scope())
        #expect(store.isOpen)

        let url = try #require(store.storeURL)
        #expect(FileManager.default.fileExists(atPath: url.path(percentEncoded: false)),
                "store.sqlite is created on first open")
        store.reset()
    }

    @Test func everyLearnerGetsTheirOwnFile() throws {
        let mira = LearnerStore(scope: scope())
        let jun = LearnerStore(scope: scope())
        #expect(try #require(mira.storeURL) != (try #require(jun.storeURL)))
        mira.reset()
        jun.reset()
    }

    // MARK: - Separation

    @Test func oneLearnerCannotReadAnother() {
        let mira = LearnerStore(scope: scope())
        mira.save(word("컵"), photoRef: nil, goal: 5)

        let jun = LearnerStore(scope: scope())
        #expect(jun.load().words.isEmpty)
        #expect(mira.load().words.map(\.hangul) == ["컵"])

        mira.reset()
        jun.reset()
    }

    @Test func resettingOneLearnerLeavesTheOtherAlone() {
        let mira = LearnerStore(scope: scope())
        let jun = LearnerStore(scope: scope())
        mira.save(word("컵"), photoRef: nil, goal: 5)
        jun.save(word("책", room: .desk), photoRef: nil, goal: 5)

        mira.reset()

        #expect(mira.load().words.isEmpty)
        #expect(jun.load().words.map(\.hangul) == ["책"])
        jun.reset()
    }

    /// Nobody signed in: there is no database to write into, and a scan that
    /// happens anyway must not land in someone else's.
    @Test func anUnscopedStoreReadsEmptyAndWritesNothing() {
        let nobody = LearnerStore(scope: nil)
        #expect(!nobody.isOpen)
        #expect(nobody.save(word("컵"), photoRef: nil, goal: 5) == false)
        #expect(nobody.load().words.isEmpty)
        #expect(nobody.writePhoto(UIImage()) == nil)
    }

    // MARK: - The album is normalised

    /// The catalog is not copied into the album. A curated word stores a key
    /// and reads its vocabulary back through `WordCatalog`.
    @Test func aCatalogWordIsStoredByKeyNotByCopy() throws {
        let store = LearnerStore(scope: scope())
        let cup = try #require(WordCatalog.word(forHangul: "컵"))
        store.save(cup, photoRef: nil, goal: 5)

        let loaded = try #require(store.load().words.first)
        #expect(loaded.gloss == cup.gloss)
        #expect(loaded.sentence == cup.sentence)
        store.reset()
    }

    /// A word the labeler invented has nowhere else to live, so it brings a row
    /// of its own — and comes back whole.
    @Test func aDiscoveredWordKeepsItsOwnVocabulary() throws {
        let store = LearnerStore(scope: scope())
        let found = word("깍두기")
        #expect(WordCatalog.word(forHangul: found.hangul) == nil, "the fixture must not be curated")
        store.save(found, photoRef: nil, goal: 5)

        let loaded = try #require(store.load().words.first)
        #expect(loaded.hangul == "깍두기")
        #expect(loaded.gloss == "gloss")
        #expect(loaded.sentence.korean == "깍두기이 있어요.")
        store.reset()
    }

    @Test func savingTheSameWordTwiceChangesNothing() {
        let store = LearnerStore(scope: scope())
        #expect(store.save(word("컵"), photoRef: nil, goal: 5))
        #expect(store.save(word("컵"), photoRef: nil, goal: 5) == false)
        #expect(store.load().words.count == 1)
        store.reset()
    }

    @Test func theAlbumComesBackNewestFirst() {
        let store = LearnerStore(scope: scope())
        var older = word("컵")
        older.scannedAt = .distantPast
        var newer = word("책", room: .desk)
        newer.scannedAt = .now
        store.save(older, photoRef: nil, goal: 5)
        store.save(newer, photoRef: nil, goal: 5)

        #expect(store.load().words.map(\.hangul) == ["책", "컵"])
        store.reset()
    }

    // MARK: - Counters are derived, not stored

    @Test func xpFollowsTheRowsBehindIt() {
        let store = LearnerStore(scope: scope())
        store.save(word("컵"), photoRef: nil, goal: 5)
        store.save(word("책", room: .desk), photoRef: nil, goal: 5)

        #expect(store.load().xp == 2 * AppState.saveReward)

        store.recordSession(levelKey: PracticeDrill.review.rawValue,
                            answers: [AnswerRecord(wordKey: "컵", kindKey: "choice", wasCorrect: true)])

        #expect(store.load().xp == 2 * AppState.saveReward + SessionResult.xpPerCorrect)
        store.reset()
    }

    @Test func practiceMovesMasteryAndCountsAccuracy() throws {
        let store = LearnerStore(scope: scope())
        store.save(word("컵"), photoRef: nil, goal: 5)

        store.recordSession(levelKey: PracticeDrill.review.rawValue,
                            answers: [AnswerRecord(wordKey: "컵", kindKey: "choice", wasCorrect: true),
                                      AnswerRecord(wordKey: "컵", kindKey: "build", wasCorrect: false)])

        let snapshot = store.load()
        #expect(snapshot.answered == 2)
        #expect(snapshot.correctAnswers == 1)
        #expect(try #require(snapshot.words.first).masteryLevel == 0, "one right then one wrong nets out")
        store.reset()
    }

    /// A wrong answer costs a heart straight away, and `hearts()` reads it
    /// back without needing the whole album reloaded — same shape as `streak()`.
    @Test func aWrongAnswerCostsAHeart() throws {
        let store = LearnerStore(scope: scope())
        store.save(word("컵"), photoRef: nil, goal: 5)

        store.recordSession(levelKey: PracticeDrill.review.rawValue,
                            answers: [AnswerRecord(wordKey: "컵", kindKey: "choice", wasCorrect: true),
                                      AnswerRecord(wordKey: "컵", kindKey: "choice", wasCorrect: false)])

        #expect(store.hearts().current == Hearts.maxHearts - 1)
        #expect(store.load().hearts == Hearts.maxHearts - 1)
        store.reset()
    }

    /// The store must not know what a question type is — a kind it has never
    /// heard of is recorded verbatim, which is what lets the quiz be revised
    /// without a migration.
    @Test func anUnknownQuestionKindIsStoredAsWritten() {
        let store = LearnerStore(scope: scope())
        store.save(word("컵"), photoRef: nil, goal: 5)
        store.recordSession(levelKey: "listening",
                            answers: [AnswerRecord(wordKey: "컵", kindKey: "dictation", wasCorrect: true)])

        #expect(store.load().answered == 1)
        store.reset()
    }

    @Test func aScanCountsTowardsTheDayAndTheStreak() {
        let store = LearnerStore(scope: scope())
        store.save(word("컵"), photoRef: nil, goal: 5)
        store.save(word("책", room: .desk), photoRef: nil, goal: 5)

        let snapshot = store.load()
        #expect(snapshot.todayCount == 2)
        #expect(snapshot.streakDays == 1)
        store.reset()
    }

    /// Earning is derived from the album; the award records only that the
    /// learner has been shown it, and only once.
    @Test func aStickerIsAcknowledgedOnce() {
        let store = LearnerStore(scope: scope())
        store.acknowledgeSticker(room: .kitchen, glyph: "컵")
        store.acknowledgeSticker(room: .kitchen, glyph: "컵")

        #expect(store.load().acknowledgedStickers == [Word.Room.kitchen.rawValue])
        store.reset()
    }

    // MARK: - Photos

    @Test func aCaptureIsWrittenBesideTheDatabaseAndReadBack() throws {
        let store = LearnerStore(scope: scope())
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4))
        let image = renderer.image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        }

        let name = try #require(store.writePhoto(image))
        #expect(store.readPhoto(name) != nil)
        store.reset()
        #expect(store.readPhoto(name) == nil, "resetting takes the captures with it")
    }
}
