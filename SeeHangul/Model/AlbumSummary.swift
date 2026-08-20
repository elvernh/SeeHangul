//
//  AlbumSummary.swift
//  SeeHangul
//
//  What the album screen reads off a list of saved words: which room chips to
//  offer, what a chip selects, and the counts in the subtitle. Pure, so the
//  screen stays a layout.
//

import Foundation

enum AlbumSummary {
    /// Words in one room before its sticker is earned. The reward screen spells
    /// the same total out — "Kitchen 5/5".
    static let wordsPerSticker = 5

    /// The room chips to offer, in `Word.Room` case order. A room the learner
    /// has never scanned gets no chip: an empty list behind a chip is a dead end.
    static func rooms(in words: [Word]) -> [Word.Room] {
        let present = Set(words.map(\.room))
        return Word.Room.allCases.filter(present.contains)
    }

    /// `nil` is the "All" chip.
    static func words(_ words: [Word], in room: Word.Room?) -> [Word] {
        guard let room else { return words }
        return words.filter { $0.room == room }
    }

    /// One sticker per room the learner has filled.
    static func stickerCount(in words: [Word]) -> Int {
        Dictionary(grouping: words, by: \.room)
            .filter { $0.value.count >= wordsPerSticker }
            .count
    }

    static func subtitle(for words: [Word]) -> String {
        let objects = words.count == 1 ? "1 object named" : "\(words.count) objects named"
        let stickers = stickerCount(in: words)
        let sticker = stickers == 1 ? "1 sticker earned" : "\(stickers) stickers earned"
        return "\(objects) · \(sticker)"
    }
}
