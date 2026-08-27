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

    /// A base directory of this suite's own. There is one unscoped
    /// `album.json` per device and the first store to open adopts it, so a
    /// store pointed at the real base moves that file out from under whatever
    /// else is running.
    private static let legacyBase: URL = {
        let url = URL.temporaryDirectory.appending(path: "LearnerStoreTests-\(UUID().uuidString)",
                                                   directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    private func newStore(scope: UserScope?) -> LearnerStore {
        LearnerStore(scope: scope, legacyBase: Self.legacyBase)
    }

    private func word(_ hangul: String) -> Word {
        Word(hangul: hangul,
             romanization: "ro",
             gloss: "gloss",
             room: .kitchen,
             topikLevel: 1,
             sentence: .init(korean: "\(hangul)이 있어요.", english: "There is a thing."))
    }

    // MARK: - Separation

    @Test func oneLearnerCannotReadAnother() {
        let mira = newStore(scope: scope())
        mira.save(word("컵"), photoRef: nil, goal: 5)

        let jun = newStore(scope: scope())
        #expect(jun.load().words.isEmpty)
        #expect(mira.load().words.map(\.hangul) == ["컵"])

        mira.reset()
        jun.reset()
    }

    @Test func resettingOneLearnerLeavesTheOtherAlone() {
        let mira = newStore(scope: scope())
        let jun = newStore(scope: scope())
        mira.save(word("컵"), photoRef: nil, goal: 5)
        jun.save(word("책"), photoRef: nil, goal: 5)

        mira.reset()

        #expect(mira.load().words.isEmpty)
        #expect(jun.load().words.map(\.hangul) == ["책"])
        jun.reset()
    }

    /// Nobody signed in: there is no database to write into, and a scan that
    /// happens anyway must not land in someone else's.
    @Test func anUnscopedStoreReadsEmptyAndWritesNothing() {
        let nobody = newStore(scope: nil)
        #expect(nobody.save(word("컵"), photoRef: nil, goal: 5) == false)
        #expect(nobody.load().words.isEmpty)
        #expect(nobody.writePhoto(UIImage()) == nil)
    }

    // MARK: - The album is normalised

    /// The catalog is not copied into the album. A curated word stores a key
    /// and reads its vocabulary back through `WordCatalog`.
    @Test func aCatalogWordIsStoredByKeyNotByCopy() throws {
        let store = newStore(scope: scope())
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
        let store = newStore(scope: scope())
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
        let store = newStore(scope: scope())
        #expect(store.save(word("컵"), photoRef: nil, goal: 5))
        #expect(store.save(word("컵"), photoRef: nil, goal: 5) == false)
        #expect(store.load().words.count == 1)
        store.reset()
    }

    // MARK: - Counters are derived, not stored

    @Test func xpFollowsTheRowsBehindIt() {
        let store = newStore(scope: scope())
        store.save(word("컵"), photoRef: nil, goal: 5)
        store.save(word("책"), photoRef: nil, goal: 5)

        #expect(store.load().xp == 2 * AppState.saveReward)

        store.recordSession(levelKey: PracticeLevel.easy.rawValue,
                            answers: [AnswerRecord(wordKey: "컵", kindKey: "choice", wasCorrect: true)])

        #expect(store.load().xp == 2 * AppState.saveReward + SessionResult.xpPerCorrect)
        store.reset()
    }

    @Test func practiceMovesMasteryAndCountsAccuracy() throws {
        let store = newStore(scope: scope())
        store.save(word("컵"), photoRef: nil, goal: 5)

        store.recordSession(levelKey: PracticeLevel.easy.rawValue,
                            answers: [AnswerRecord(wordKey: "컵", kindKey: "choice", wasCorrect: true),
                                      AnswerRecord(wordKey: "컵", kindKey: "build", wasCorrect: false)])

        let snapshot = store.load()
        #expect(snapshot.answered == 2)
        #expect(snapshot.correctAnswers == 1)
        #expect(try #require(snapshot.words.first).masteryLevel == 0, "one right then one wrong nets out")
        store.reset()
    }

    /// The store must not know what a question type is — a kind it has never
    /// heard of is recorded verbatim, which is what lets the quiz be revised
    /// without a migration.
    @Test func anUnknownQuestionKindIsStoredAsWritten() {
        let store = newStore(scope: scope())
        store.save(word("컵"), photoRef: nil, goal: 5)
        store.recordSession(levelKey: "listening",
                            answers: [AnswerRecord(wordKey: "컵", kindKey: "dictation", wasCorrect: true)])

        #expect(store.load().answered == 1)
        store.reset()
    }

    @Test func aScanCountsTowardsTheDay() {
        let store = newStore(scope: scope())
        store.save(word("컵"), photoRef: nil, goal: 5)
        store.save(word("책"), photoRef: nil, goal: 5)

        let snapshot = store.load()
        #expect(snapshot.todayCount == 2)
        #expect(snapshot.streakDays == 1)
        store.reset()
    }
}
