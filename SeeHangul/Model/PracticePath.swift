//
//  PracticePath.swift
//  SeeHangul
//
//  The winding row of nodes on the practice menu: what the learner has already
//  mastered in the room they are working through, the one node that is live,
//  and the set test at the end. Pure, so the screen stays a layout.
//

import Foundation

struct PracticePathNode: Identifiable {
    enum State: Equatable {
        /// Mastered. A tick.
        case done
        /// The one node to tap. Bigger, in `accent`.
        case now
        /// Not reached yet, or a test the room has not earned.
        case locked
    }

    /// `nil` for the set test at the end, which is about the room, not a word.
    let word: Word?
    let caption: String
    let glyph: String
    let state: State
    /// How far this node sits off centre, so the row reads as a path.
    let offset: CGFloat

    var id: String { caption }
    var isTappable: Bool { state != .locked }
}

enum PracticePath {
    /// The offsets the handoff winds the path by, repeating.
    static let offsets: [CGFloat] = [-74, -20, 44, 10, -58, 6]

    /// The room the learner is working through: the one they have most of and
    /// have not finished. A learner who has finished everything keeps working
    /// their biggest room.
    static func focusRoom(in words: [Word]) -> Word.Room? {
        let byRoom = Dictionary(grouping: words, by: \.room)
        guard !byRoom.isEmpty else { return nil }

        let unfinished = byRoom.filter { $0.value.count < AlbumSummary.wordsPerSticker }
        let pool = unfinished.isEmpty ? byRoom : unfinished

        // Ties go to case order, so the path does not reshuffle between launches.
        return pool
            .max { left, right in
                if left.value.count != right.value.count { return left.value.count < right.value.count }
                let order = Word.Room.allCases
                return (order.firstIndex(of: left.key) ?? 0) > (order.firstIndex(of: right.key) ?? 0)
            }?.key
    }

    /// The room the boss is fought in: the biggest room the learner has
    /// actually finished. Deliberately not `focusRoom` — that one skips
    /// finished rooms, because the path is about the room still being filled,
    /// and the boss is about the one that is done.
    static func bossRoom(in words: [Word]) -> Word.Room? {
        let byRoom = Dictionary(grouping: words, by: \.room)
            .filter { $0.value.count >= AlbumSummary.wordsPerSticker }
        guard !byRoom.isEmpty else { return nil }

        return byRoom
            .max { left, right in
                if left.value.count != right.value.count { return left.value.count < right.value.count }
                let order = Word.Room.allCases
                return (order.firstIndex(of: left.key) ?? 0) > (order.firstIndex(of: right.key) ?? 0)
            }?.key
    }

    /// The nodes for one room, oldest word first. Exactly one node is `.now`:
    /// the first word still short of mastery, or the set test once every word
    /// in a full room is mastered.
    static func nodes(in words: [Word], room: Word.Room) -> [PracticePathNode] {
        // `savedWords` is newest first; the path reads oldest to newest.
        let inRoom = words.filter { $0.room == room }.reversed().map { $0 }
        guard !inRoom.isEmpty else { return [] }

        var nodes: [PracticePathNode] = []
        var hasLiveNode = false

        for (index, word) in inRoom.enumerated() {
            let isMastered = word.masteryLevel >= Word.maxMastery
            let state: PracticePathNode.State
            if isMastered {
                state = .done
            } else if !hasLiveNode {
                state = .now
                hasLiveNode = true
            } else {
                state = .locked
            }

            nodes.append(PracticePathNode(
                word: word,
                caption: word.gloss,
                glyph: state == .done ? "✓" : String(word.hangul.prefix(1)),
                state: state,
                offset: offsets[index % offsets.count]
            ))
        }

        // The set test closes the room, and only once the room is both full and
        // fully mastered — otherwise there is a live node above it already.
        let isRoomFull = inRoom.count >= AlbumSummary.wordsPerSticker
        nodes.append(PracticePathNode(
            word: nil,
            caption: "Set test",
            glyph: hasLiveNode || !isRoomFull ? "?" : "★",
            state: hasLiveNode || !isRoomFull ? .locked : .now,
            offset: offsets[inRoom.count % offsets.count]
        ))

        return nodes
    }

    /// "4 of 7 done" — mastered words out of the words in the room.
    static func progress(in words: [Word], room: Word.Room) -> (done: Int, total: Int) {
        let inRoom = words.filter { $0.room == room }
        return (inRoom.filter { $0.masteryLevel >= Word.maxMastery }.count, inRoom.count)
    }

    /// How many of the learner's words are due for review: anything not yet
    /// mastered. The number in the review card's ring.
    static func dueCount(in words: [Word]) -> Int {
        words.filter { $0.masteryLevel < Word.maxMastery }.count
    }
}
