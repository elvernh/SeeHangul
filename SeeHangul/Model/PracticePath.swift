//
//  PracticePath.swift
//  SeeHangul
//
//  The winding row of nodes on the practice menu: what the learner has already
//  mastered in the room they are working through, the one node that is live,
//  and the room boss at the end. Pure, so the screen stays a layout.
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

    /// `nil` for the room boss at the end, which is about the room, not a word.
    let word: Word?
    /// Which pass through this word the node is — 1…`Word.maxMastery`. `0` for
    /// the room boss. A word earns one node per mastery step, so a room with one
    /// word still has a path to climb.
    let level: Int
    /// What tapping this node actually runs. `glyph` is drawn from this (a
    /// cleared level's tick aside), so the icon can never promise a drill the
    /// tap doesn't deliver.
    let drill: PracticeDrill
    let caption: String
    let glyph: String
    let state: State
    /// How far this node sits off centre, so the row reads as a path.
    let offset: CGFloat

    var id: String { "\(word?.hangul ?? "boss")#\(level)" }
    var isTappable: Bool { state != .locked }
}

enum PracticePath {
    /// The offsets the handoff winds the path by, repeating.
    static let offsets: [CGFloat] = [-74, -20, 44, 10, -58, 6]

    /// About how many nodes a room's path should hold before the boss. A room
    /// with one or two words stretches to fill it; a fuller room gives every
    /// word its own `Word.maxMastery` steps instead.
    static let sectionLevels = 8

    /// How many path nodes each word earns, given how many words share the room.
    static func levelsPerWord(inRoomOf wordCount: Int) -> Int {
        guard wordCount > 0 else { return 0 }
        return max(Word.maxMastery, (sectionLevels + wordCount - 1) / wordCount)
    }

    /// How many of a word's levels are cleared at its current mastery. Mastery
    /// still tops out at `Word.maxMastery`, so on a long path each step fills
    /// several nodes at once.
    private static func clearedLevels(for word: Word, of total: Int) -> Int {
        min(total, word.masteryLevel * total / Word.maxMastery)
    }

    /// What each level in a word's climb actually runs, cycling — a mostly
    /// mixed-review path with a themed check dropped in here and there. The
    /// node's icon is this drill's own, so tapping a pencil-marked level
    /// really does open a writing drill, not the everyday review.
    static let levelDrills: [PracticeDrill] = [.review, .listen, .syllable, .trace, .spell, .write]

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

    /// Every room the learner has words in, so the practice menu can show a path
    /// for each. The room they are working through leads; the rest follow by how
    /// much they hold, ties broken by case order so the list does not reshuffle.
    static func rooms(in words: [Word]) -> [Word.Room] {
        let byRoom = Dictionary(grouping: words, by: \.room)
        guard !byRoom.isEmpty else { return [] }

        let focus = focusRoom(in: words)
        let order = Word.Room.allCases
        let rest = byRoom.keys
            .filter { $0 != focus }
            .sorted { left, right in
                let leftCount = byRoom[left]?.count ?? 0
                let rightCount = byRoom[right]?.count ?? 0
                if leftCount != rightCount { return leftCount > rightCount }
                return (order.firstIndex(of: left) ?? 0) < (order.firstIndex(of: right) ?? 0)
            }

        return [focus].compactMap { $0 } + rest
    }

    /// The room the boss is fought in: the learner's biggest room. The visual
    /// path keeps its own capstone locked until a room is full and mastered,
    /// but the Practice-menu boss is available as soon as there is material to
    /// test, so it is never a hidden or empty destination.
    static func bossRoom(in words: [Word]) -> Word.Room? {
        let byRoom = Dictionary(grouping: words, by: \.room)
        guard !byRoom.isEmpty else { return nil }

        return byRoom
            .max { left, right in
                if left.value.count != right.value.count { return left.value.count < right.value.count }
                let order = Word.Room.allCases
                return (order.firstIndex(of: left.key) ?? 0) > (order.firstIndex(of: right.key) ?? 0)
            }?.key
    }

    /// The nodes for one room, oldest word first. Each word climbs several
    /// levels — `levelsPerWord(inRoomOf:)` of them — so a room with a single
    /// word is still a full path, not one tap. Exactly one node is `.now`: the
    /// first level not yet cleared, or the room boss once every word is mastered.
    static func nodes(in words: [Word], room: Word.Room) -> [PracticePathNode] {
        // `savedWords` is newest first; the path reads oldest to newest.
        let inRoom = words.filter { $0.room == room }.reversed().map { $0 }
        guard !inRoom.isEmpty else { return [] }

        let perWord = levelsPerWord(inRoomOf: inRoom.count)
        var nodes: [PracticePathNode] = []
        var hasLiveNode = false

        for word in inRoom {
            let cleared = clearedLevels(for: word, of: perWord)
            for level in 1...perWord {
                let state: PracticePathNode.State
                if level <= cleared {
                    state = .done
                } else if !hasLiveNode {
                    state = .now
                    hasLiveNode = true
                } else {
                    state = .locked
                }

                let drill = levelDrills[(level - 1) % levelDrills.count]
                nodes.append(PracticePathNode(
                    word: word,
                    level: level,
                    drill: drill,
                    caption: drill == .review
                        ? (level == 1 ? word.gloss : "\(word.gloss), level \(level)")
                        : "\(word.gloss) — \(drill.title)",
                    glyph: state == .done ? "checkmark" : drill.pathGlyph,
                    state: state,
                    offset: offsets[nodes.count % offsets.count]
                ))
            }
        }

        // The room boss closes the room, and only once the room is both full and
        // fully mastered — otherwise there is a live node above it already. It
        // is the same session as the "Room boss" drill on the menu, so it wears
        // the same name.
        let isRoomFull = inRoom.count >= AlbumSummary.wordsPerSticker
        let bossOpen = !hasLiveNode && isRoomFull
        nodes.append(PracticePathNode(
            word: nil,
            level: 0,
            drill: .boss,
            caption: "Room boss",
            glyph: bossOpen ? "crown.fill" : "crown",
            state: bossOpen ? .now : .locked,
            offset: offsets[nodes.count % offsets.count]
        ))

        return nodes
    }

    /// "5 of 8 done" — cleared levels out of every level in the room, so the
    /// counter matches the nodes on the rail.
    static func progress(in words: [Word], room: Word.Room) -> (done: Int, total: Int) {
        let inRoom = words.filter { $0.room == room }
        let perWord = levelsPerWord(inRoomOf: inRoom.count)
        let done = inRoom.reduce(0) { $0 + clearedLevels(for: $1, of: perWord) }
        return (done, inRoom.count * perWord)
    }

    /// How many of the learner's words are due for review: anything not yet
    /// mastered. The number in the review card's ring.
    static func dueCount(in words: [Word]) -> Int {
        words.filter { $0.masteryLevel < Word.maxMastery }.count
    }
}
