//
//  PracticePathTests.swift
//  SeeHangulTests
//
//  The practice menu's path: which room the learner is working through, which
//  node is live, and when the set test opens.
//

import Foundation
import Testing
@testable import SeeHangul

struct PracticePathTests {

    /// `savedWords` is newest first, so a fixture is built the same way.
    private func album(_ entries: [(String, Word.Room, Int)]) -> [Word] {
        entries.reversed().map { hangul, room, mastery in
            Word(hangul: hangul,
                 romanization: "ro",
                 gloss: hangul,
                 room: room,
                 topikLevel: 1,
                 sentence: .init(korean: "\(hangul)이 있어요.", english: "There is a thing."),
                 masteryLevel: mastery)
        }
    }

    // MARK: - Which room

    @Test func theFocusRoomIsTheBiggestUnfinishedOne() {
        let words = album([("컵", .kitchen, 0), ("그릇", .kitchen, 0), ("책", .desk, 0)])
        #expect(PracticePath.focusRoom(in: words) == .kitchen)
    }

    /// A room that already earned its sticker is done; the learner is moved on
    /// to the next one they are still filling.
    @Test func aFinishedRoomIsNotTheFocus() {
        var entries: [(String, Word.Room, Int)] = ["컵", "그릇", "접시", "숟가락", "포크"].map { ($0, .kitchen, 3) }
        entries.append(("책", .desk, 0))
        #expect(PracticePath.focusRoom(in: album(entries)) == .desk)
    }

    @Test func anEmptyAlbumHasNoFocusRoom() {
        #expect(PracticePath.focusRoom(in: []) == nil)
    }

    // MARK: - The nodes

    /// Exactly one node is live, and it is the first word short of mastery.
    @Test func theFirstUnmasteredWordIsTheLiveNode() throws {
        let words = album([("컵", .kitchen, 3), ("그릇", .kitchen, 1), ("접시", .kitchen, 0)])
        let nodes = PracticePath.nodes(in: words, room: .kitchen)

        #expect(nodes.filter { $0.state == .now }.count == 1)
        let live = try #require(nodes.first { $0.state == .now })
        #expect(live.caption == "그릇")
        #expect(nodes.first?.state == .done)
        #expect(nodes.first?.glyph == "✓")
    }

    @Test func everyNodeAfterTheLiveOneIsLocked() {
        let words = album([("컵", .kitchen, 0), ("그릇", .kitchen, 0), ("접시", .kitchen, 0)])
        let nodes = PracticePath.nodes(in: words, room: .kitchen)

        #expect(nodes[0].state == .now)
        #expect(nodes[1].state == .locked)
        #expect(nodes[2].state == .locked)
    }

    /// The path always ends with the set test, and it stays shut while there is
    /// still a word to master.
    @Test func theSetTestClosesThePathAndStaysLockedUntilTheRoomIsDone() throws {
        let unfinished = album([("컵", .kitchen, 3), ("그릇", .kitchen, 0)])
        let last = try #require(PracticePath.nodes(in: unfinished, room: .kitchen).last)
        #expect(last.caption == "Set test")
        #expect(last.word == nil)
        #expect(last.state == .locked)
    }

    /// A full room, every word mastered: nothing else is live, so the test is.
    @Test func theSetTestOpensOnAFullMasteredRoom() throws {
        let full = album(["컵", "그릇", "접시", "숟가락", "포크"].map { ($0, Word.Room.kitchen, 3) })
        let nodes = PracticePath.nodes(in: full, room: .kitchen)
        let last = try #require(nodes.last)

        #expect(last.state == .now)
        #expect(last.glyph == "★")
        #expect(nodes.dropLast().filter { $0.state == .now }.isEmpty)
    }

    /// Mastering every word in a room that is not full yet does not open the
    /// test — the room still has empty slots.
    @Test func aMasteredButShortRoomDoesNotOpenTheTest() throws {
        let short = album([("컵", .kitchen, 3), ("그릇", .kitchen, 3)])
        let last = try #require(PracticePath.nodes(in: short, room: .kitchen).last)
        #expect(last.state == .locked)
    }

    @Test func aRoomWithNothingInItHasNoPath() {
        #expect(PracticePath.nodes(in: [], room: .kitchen).isEmpty)
    }

    // MARK: - Counters

    @Test func progressCountsMasteredWordsInTheRoom() {
        let words = album([("컵", .kitchen, 3), ("그릇", .kitchen, 1), ("책", .desk, 3)])
        let progress = PracticePath.progress(in: words, room: .kitchen)
        #expect(progress.done == 1)
        #expect(progress.total == 2)
    }

    /// The number in the review ring: everything not yet mastered, across the
    /// whole album rather than one room.
    @Test func theDueCountIsEverythingStillFading() {
        let words = album([("컵", .kitchen, 3), ("그릇", .kitchen, 1), ("책", .desk, 0)])
        #expect(PracticePath.dueCount(in: words) == 2)
    }
}
