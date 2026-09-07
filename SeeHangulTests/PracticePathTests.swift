//
//  PracticePathTests.swift
//  SeeHangulTests
//
//  The practice menu's path: which room the learner is working through, which
//  node is live, and when the room boss opens.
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

    /// The menu shows a path for every room the learner has words in, the focus
    /// room first and the rest by how much they hold.
    @Test func everyRoomWithWordsGetsListedFocusFirst() {
        let words = album([("컵", .kitchen, 0), ("그릇", .kitchen, 0),
                           ("책", .desk, 0), ("소파", .home, 0), ("램프", .home, 0), ("담요", .home, 0)])
        #expect(PracticePath.rooms(in: words) == [.home, .kitchen, .desk])
    }

    @Test func anEmptyAlbumHasNoRooms() {
        #expect(PracticePath.rooms(in: []).isEmpty)
    }

    // MARK: - The nodes

    /// One word stretches to a full section-length path, then the boss.
    @Test func oneWordStretchesToAFullSection() {
        let nodes = PracticePath.nodes(in: album([("컵", .kitchen, 0)]), room: .kitchen)

        #expect(nodes.count == PracticePath.sectionLevels + 1, "eight levels, then the boss")
        #expect(nodes.filter { $0.word?.hangul == "컵" }.count == PracticePath.sectionLevels)
        #expect(nodes.filter { $0.state == .now }.count == 1)
        #expect(nodes.first?.state == .now, "the first level is live")
        #expect(Set(nodes.map(\.id)).count == nodes.count, "every node has its own id")
    }

    /// Two words split the section between them — four levels each.
    @Test func twoWordsSplitTheSection() {
        let nodes = PracticePath.nodes(in: album([("컵", .kitchen, 0), ("그릇", .kitchen, 0)]),
                                       room: .kitchen)
        #expect(nodes.filter { $0.word != nil }.count == PracticePath.sectionLevels)
        #expect(nodes.filter { $0.word?.hangul == "컵" }.count == 4)
        #expect(nodes.filter { $0.word?.hangul == "그릇" }.count == 4)
    }

    /// A word mastered to the top fills every one of its levels, however many.
    @Test func aMasteredWordFillsAllOfItsLevels() {
        let nodes = PracticePath.nodes(in: album([("컵", .kitchen, 3)]), room: .kitchen)
        let cupLevels = nodes.filter { $0.word?.hangul == "컵" }
        #expect(cupLevels.count == PracticePath.sectionLevels)
        #expect(cupLevels.allSatisfy { $0.state == .done })
    }

    /// The level nodes do not all wear the same icon.
    @Test func theLevelIconsVaryDownThePath() {
        let nodes = PracticePath.nodes(in: album([("컵", .kitchen, 0)]), room: .kitchen)
        let icons = nodes.filter { $0.word != nil }.map(\.glyph)
        #expect(Set(icons).count >= 4, "a long path shows a spread of icons, not one repeated")
        #expect(nodes.last?.glyph == "crown")
    }

    /// A level's icon has to be the drill tapping it actually runs — an
    /// arbitrary icon that doesn't match what opens is the whole bug this
    /// guards against.
    @Test func everyLevelsIconMatchesTheDrillItRuns() {
        let nodes = PracticePath.nodes(in: album([("컵", .kitchen, 0)]), room: .kitchen)
        for node in nodes where node.word != nil && node.state != .done {
            #expect(node.glyph == node.drill.pathGlyph, "\(node.caption) wears an icon that doesn't match \(node.drill)")
        }
    }

    /// The path's own cycle should draw from more than just the everyday
    /// review, or a "writing" icon on the path is never actually reachable.
    @Test func theLevelCycleIncludesTheWritingDrills() {
        #expect(PracticePath.levelDrills.contains(.trace))
        #expect(PracticePath.levelDrills.contains(.spell))
        #expect(PracticePath.levelDrills.contains(.write))
    }

    /// Exactly one node is live, and it is the first level short of cleared.
    @Test func theFirstUnclearedLevelIsTheLiveNode() throws {
        let words = album([("컵", .kitchen, 3), ("그릇", .kitchen, 1), ("접시", .kitchen, 0)])
        let nodes = PracticePath.nodes(in: words, room: .kitchen)

        #expect(nodes.filter { $0.state == .now }.count == 1)
        let live = try #require(nodes.first { $0.state == .now })
        #expect(live.word?.gloss == "그릇", "그릇 has one mastery step done, so its second level is live")
        #expect(live.level == 2)
        #expect(nodes.first?.state == .done)
        #expect(nodes.first?.glyph == "checkmark", "a cleared level is ticked")
    }

    @Test func everyNodeAfterTheLiveOneIsLocked() {
        let words = album([("컵", .kitchen, 0), ("그릇", .kitchen, 0), ("접시", .kitchen, 0)])
        let nodes = PracticePath.nodes(in: words, room: .kitchen)

        #expect(nodes[0].state == .now, "the first word's first level")
        #expect(nodes.dropFirst().dropLast().allSatisfy { $0.state == .locked })
    }

    /// The path always ends with the room boss, and it stays shut while there is
    /// still a word to master.
    @Test func theRoomBossClosesThePathAndStaysLockedUntilTheRoomIsDone() throws {
        let unfinished = album([("컵", .kitchen, 3), ("그릇", .kitchen, 0)])
        let last = try #require(PracticePath.nodes(in: unfinished, room: .kitchen).last)
        #expect(last.caption == "Room boss")
        #expect(last.word == nil)
        #expect(last.state == .locked)
    }

    /// A full room, every word mastered: nothing else is live, so the boss is.
    @Test func theRoomBossOpensOnAFullMasteredRoom() throws {
        let full = album(["컵", "그릇", "접시", "숟가락", "포크"].map { ($0, Word.Room.kitchen, 3) })
        let nodes = PracticePath.nodes(in: full, room: .kitchen)
        let last = try #require(nodes.last)

        #expect(last.state == .now)
        #expect(last.glyph == "crown.fill")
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

    @Test func progressCountsClearedLevelsInTheRoom() {
        let words = album([("컵", .kitchen, 3), ("그릇", .kitchen, 1), ("책", .desk, 3)])
        let progress = PracticePath.progress(in: words, room: .kitchen)
        // Kitchen holds two words, so four levels each. 컵 is topped out (4/4);
        // 그릇 is one mastery step of three (1×4/3 = 1).
        #expect(progress.total == 8)
        #expect(progress.done == 5)
    }

    /// The number in the review ring: everything not yet mastered, across the
    /// whole album rather than one room.
    @Test func theDueCountIsEverythingStillFading() {
        let words = album([("컵", .kitchen, 3), ("그릇", .kitchen, 1), ("책", .desk, 0)])
        #expect(PracticePath.dueCount(in: words) == 2)
    }
}
