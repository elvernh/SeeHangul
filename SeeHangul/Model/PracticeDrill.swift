//
//  PracticeDrill.swift
//  SeeHangul
//
//  What the practice menu offers. Not a difficulty dial: each drill is a
//  different shape of session, and two of them are named on the menu after the
//  one kind of question they ask.
//

import Foundation

enum PracticeDrill: String, CaseIterable, Identifiable, Codable {
    /// The mixed session behind "Start review" — the words that are fading.
    case review
    /// One kind only: hear it, pick it.
    case listen
    /// One kind only: spell the block out of its jamo.
    case syllable
    /// The whole room, every kind, once the room is full.
    case boss

    var id: String { rawValue }

    /// The three that sit under "Other drills". Review has its own card.
    static var drills: [PracticeDrill] { [.listen, .syllable, .boss] }

    var title: String {
        switch self {
        case .review: "Today's review"
        case .listen: "Listen and pick"
        case .syllable: "Build the block"
        case .boss: "Room boss"
        }
    }

    var subtitle: String {
        switch self {
        case .review: "Words you scanned that are fading. About two minutes."
        case .listen: "Hear the word, choose the object"
        case .syllable: "Assemble syllables from jamo"
        case .boss: "Every word in a finished room"
        }
    }

    /// The Hangul glyph in the round badge on the menu row.
    var glyph: String {
        switch self {
        case .review: "복"
        case .listen: "듣"
        case .syllable: "자"
        case .boss: "★"
        }
    }

    /// What the row's trailing pill says when the drill is open.
    var reward: String {
        switch self {
        case .review: "+10 XP"
        case .listen: "+15 XP"
        case .syllable: "+20 XP"
        case .boss: "+30 XP"
        }
    }

    /// The kinds this drill deals, in order and repeating. A kind a particular
    /// word cannot support falls back to a plain choice — see `Quiz.session`.
    var kinds: [QuizKind] {
        switch self {
        case .review:
            [.blank, .icon, .blank, .listen, .blank]
        case .listen:
            [.listen]
        case .syllable:
            [.syllable]
        case .boss:
            [.build, .blank, .syllable, .listen, .icon]
        }
    }

    var questionCount: Int {
        switch self {
        case .review: 5
        case .listen: 4
        case .syllable: 4
        case .boss: 5
        }
    }

    /// Album words needed before the drill opens. The boss is measured against
    /// one room rather than the whole album — see `isUnlocked(in:)`.
    var minimumWords: Int {
        switch self {
        case .review: 1
        case .listen: 3
        case .syllable: 3
        case .boss: AlbumSummary.wordsPerSticker
        }
    }

    /// Clamped to what the album can actually fill.
    func questionCount(forAlbumOf wordCount: Int) -> Int {
        min(questionCount, wordCount)
    }

    /// The boss counts the biggest room; everything else counts the album.
    func isUnlocked(in words: [Word]) -> Bool {
        available(in: words) >= minimumWords
    }

    func wordsNeeded(in words: [Word]) -> Int {
        max(0, minimumWords - available(in: words))
    }

    /// The words this drill draws from.
    func subjects(in words: [Word]) -> [Word] {
        switch self {
        case .boss:
            guard let room = PracticePath.bossRoom(in: words) else { return [] }
            return words.filter { $0.room == room }
        default:
            return words
        }
    }

    private func available(in words: [Word]) -> Int {
        subjects(in: words).count
    }
}
