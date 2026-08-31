//
//  DiscoveredWord.swift
//  SeeHangul
//
//  Vocabulary the labeler produced that the catalog does not carry. Written
//  once, when the learner first saves the word — see `LabelDraft`, which is
//  where a word without a curated entry is invented.
//

import Foundation
import SwiftData

@Model
final class DiscoveredWord {
    @Attribute(.unique) var wordKey: String = ""
    var romanization: String = ""
    var gloss: String = ""
    /// `Word.Room.rawValue`.
    var roomKey: String = Word.Room.home.rawValue
    var topikLevel: Int = 1
    var sentenceKorean: String = ""
    var sentenceEnglish: String = ""
    var discoveredAt: Date = Date.distantPast

    init(wordKey: String,
         romanization: String,
         gloss: String,
         room: Word.Room,
         topikLevel: Int,
         sentenceKorean: String,
         sentenceEnglish: String,
         discoveredAt: Date = .now) {
        self.wordKey = wordKey
        self.romanization = romanization
        self.gloss = gloss
        self.roomKey = room.rawValue
        self.topikLevel = topikLevel
        self.sentenceKorean = sentenceKorean
        self.sentenceEnglish = sentenceEnglish
        self.discoveredAt = discoveredAt
    }

    /// Built from a word the catalog could not supply.
    convenience init(_ word: Word) {
        self.init(wordKey: word.hangul,
                  romanization: word.romanization,
                  gloss: word.gloss,
                  room: word.room,
                  topikLevel: word.topikLevel,
                  sentenceKorean: word.sentence.korean,
                  sentenceEnglish: word.sentence.english)
    }

    var room: Word.Room { Word.Room(rawValue: roomKey) ?? .home }

    /// The vocabulary half of a `Word`. Mastery, photo and date come from the
    /// entry that references it.
    var vocabulary: Word {
        Word(hangul: wordKey,
             romanization: romanization,
             gloss: gloss,
             room: room,
             topikLevel: topikLevel,
             sentence: Word.Sentence(korean: sentenceKorean, english: sentenceEnglish))
    }
}
