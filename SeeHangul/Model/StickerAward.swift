//
//  StickerAward.swift
//  SeeHangul
//
//  A sticker the learner has earned, and whether the reward screen has handed
//  it over yet. This replaces a list of acknowledged room names sitting beside
//  the album: earning and acknowledging are two different moments, and now they
//  are two different fields.
//

import Foundation
import SwiftData

@Model
final class StickerAward {
    /// `Word.Room.rawValue`. One sticker per room.
    @Attribute(.unique) var roomKey: String = ""
    /// First letter of the word that started the room's collection.
    var glyph: String = ""
    var earnedAt: Date = Date.distantPast
    /// `nil` while the reward screen still owes it to the learner.
    var acknowledgedAt: Date?

    init(room: Word.Room, glyph: String, earnedAt: Date = .now, acknowledgedAt: Date? = nil) {
        self.roomKey = room.rawValue
        self.glyph = glyph
        self.earnedAt = earnedAt
        self.acknowledgedAt = acknowledgedAt
    }

    var room: Word.Room? { Word.Room(rawValue: roomKey) }
    var isAcknowledged: Bool { acknowledgedAt != nil }
}
