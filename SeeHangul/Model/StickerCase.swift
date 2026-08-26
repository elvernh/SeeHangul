//
//  StickerCase.swift
//  SeeHangul
//
//  One sticker per room, earned at five words. This is the whole case: what has
//  been earned, what is still locked, and how far along each locked room is.
//  Pure, so the profile and the avatar read the same list.
//

import Foundation

/// A sticker the learner owns. The glyph is the first letter of the oldest word
/// in the room — the one that started the collection.
struct EarnedSticker: Identifiable, Equatable {
    let room: Word.Room
    let glyph: String

    var id: String { room.rawValue }
    var label: String { "\(room.label) sticker" }
}

enum StickerCase {
    /// Every room, in case order, earned ones first. The profile draws this
    /// straight through: filled circles, then dashed slots.
    struct Slot: Identifiable, Equatable {
        let room: Word.Room
        /// `nil` while the room is still locked.
        let glyph: String?
        let collected: Int

        var id: String { room.rawValue }
        var isEarned: Bool { glyph != nil }
        var progress: String { "\(min(collected, AlbumSummary.wordsPerSticker))/\(AlbumSummary.wordsPerSticker)" }
    }

    static func earned(in words: [Word]) -> [EarnedSticker] {
        Word.Room.allCases.compactMap { room in
            let inRoom = words.filter { $0.room == room }
            guard inRoom.count >= AlbumSummary.wordsPerSticker else { return nil }
            return EarnedSticker(room: room, glyph: glyph(of: inRoom))
        }
    }

    static func slots(in words: [Word]) -> [Slot] {
        let all = Word.Room.allCases.map { room -> Slot in
            let inRoom = words.filter { $0.room == room }
            let isEarned = inRoom.count >= AlbumSummary.wordsPerSticker
            return Slot(room: room,
                        glyph: isEarned ? glyph(of: inRoom) : nil,
                        collected: inRoom.count)
        }
        // Earned first, then the closest room to earning: the case reads as a
        // row of trophies followed by the next one to go for.
        return all.filter(\.isEarned) + all.filter { !$0.isEarned }.sorted { $0.collected > $1.collected }
    }

    /// `savedWords` is newest first, so the room's oldest word is its last.
    private static func glyph(of wordsInRoom: [Word]) -> String {
        wordsInRoom.last.map { String($0.hangul.prefix(1)) } ?? "한"
    }
}
