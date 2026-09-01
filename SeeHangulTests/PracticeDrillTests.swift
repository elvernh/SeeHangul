//
//  PracticeDrillTests.swift
//  SeeHangulTests
//
//  What the menu offers, and what each drill is waiting for.
//

import Foundation
import Testing
@testable import SeeHangul

struct PracticeDrillTests {

    private func album(_ entries: [(String, Word.Room)]) -> [Word] {
        entries.map { hangul, room in
            Word(hangul: hangul,
                 romanization: "ro",
                 gloss: hangul,
                 room: room,
                 topikLevel: 1,
                 sentence: .init(korean: "\(hangul)이 있어요.", english: "There is a thing."))
        }
    }

    @Test func theMenuListsTheOtherDrillsBesideTheReviewCard() {
        #expect(PracticeDrill.drills == [.listen, .syllable, .trace, .spell, .write, .boss])
        #expect(!PracticeDrill.drills.contains(.review), "the review has its own card")
    }

    /// The boss is about one room, not the album: five words spread across five
    /// rooms is not a finished room.
    @Test func theBossCountsARoomRatherThanTheAlbum() {
        let scattered = album([("컵", .kitchen), ("책", .desk), ("문", .home),
                               ("커피", .cafe), ("비누", .bathroom)])
        #expect(scattered.count >= AlbumSummary.wordsPerSticker)
        #expect(!PracticeDrill.boss.isUnlocked(in: scattered))

        let oneRoom = album(["컵", "그릇", "접시", "숟가락", "포크"].map { ($0, Word.Room.kitchen) })
        #expect(PracticeDrill.boss.isUnlocked(in: oneRoom))
    }

    @Test func theBossOnlyDrawsFromItsRoom() {
        var entries: [(String, Word.Room)] = ["컵", "그릇", "접시", "숟가락", "포크"].map { ($0, .kitchen) }
        entries.append(("책", .desk))
        let subjects = PracticeDrill.boss.subjects(in: album(entries))

        #expect(subjects.count == 5)
        #expect(subjects.allSatisfy { $0.room == .kitchen })
    }

    @Test func everyOtherDrillDrawsFromTheWholeAlbum() {
        let words = album([("컵", .kitchen), ("책", .desk)])
        for drill in PracticeDrill.allCases where drill != .boss {
            #expect(drill.subjects(in: words).count == words.count, "\(drill.title)")
        }
    }

    @Test func aLockedDrillSaysHowManyWordsAreLeft() {
        let one = album([("컵", .kitchen)])
        #expect(PracticeDrill.listen.wordsNeeded(in: one) == 2)
        #expect(PracticeDrill.listen.isUnlocked(in: one) == false)

        let three = album([("컵", .kitchen), ("그릇", .kitchen), ("접시", .kitchen)])
        #expect(PracticeDrill.listen.wordsNeeded(in: three) == 0)
        #expect(PracticeDrill.listen.isUnlocked(in: three))
    }

    @Test func theQuestionCountFollowsTheDrillWheneverThereIsAnythingToAsk() {
        for drill in PracticeDrill.allCases {
            #expect(drill.questionCount(forAlbumOf: 0) == 0)
            #expect(drill.questionCount(forAlbumOf: 2) == drill.questionCount)
            #expect(drill.questionCount(forAlbumOf: 99) == drill.questionCount)
        }
    }

    /// The named drills have to keep doing what their row says they do.
    @Test func theNamedDrillsAskOnlyTheirOwnKind() {
        #expect(PracticeDrill.listen.kinds == [.listen])
        #expect(PracticeDrill.syllable.kinds == [.syllable])
        #expect(PracticeDrill.trace.kinds == [.trace])
        #expect(PracticeDrill.spell.kinds == [.spell])
        #expect(PracticeDrill.write.kinds == [.write])
    }
}
