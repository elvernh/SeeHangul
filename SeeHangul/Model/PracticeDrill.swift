//
//  PracticeDrill.swift
//  SeeHangul
//
//  What the practice menu offers. Not a difficulty dial: each drill is a
//  different shape of session, and several of them are named on the menu after
//  the one kind of question they ask.
//

import Foundation

enum PracticeDrill: String, CaseIterable, Identifiable, Codable {
    /// The mixed session behind "Start review" — the words that are fading.
    case review
    /// One kind only: hear it, pick it.
    case listen
    /// One kind only: spell the block out of its jamo.
    case syllable
    /// One kind only: retrace the word over its own faint shape.
    case trace
    /// One kind only: draw each letter of a block a few times, then the whole
    /// thing — a stroke-order card, scored on the block.
    case spell
    /// One kind only: draw the whole word in Hangul.
    case write
    /// A complete mixed test of the learner's largest room.
    case boss

    var id: String { rawValue }

    /// The six that sit under "Other drills". Review has its own card.
    static var drills: [PracticeDrill] { [.listen, .syllable, .trace, .spell, .write, .boss] }

    var title: String {
        switch self {
        case .review: "Today's review"
        case .listen: "Listen and pick"
        case .syllable: "Build the block"
        case .trace: "Trace it"
        case .spell: "Letter by letter"
        case .write: "Write it out"
        case .boss: "Room boss"
        }
    }

    var subtitle: String {
        switch self {
        case .review: "Words you scanned that are fading. About two minutes."
        case .listen: "Hear the word, choose the object"
        case .syllable: "Assemble syllables from jamo"
        case .trace: "Retrace the word to learn its shape"
        case .spell: "Draw each letter, then the whole block"
        case .write: "Draw the word stroke by stroke"
        case .boss: "Every question type in your biggest set"
        }
    }

    /// The Hangul glyph in the round badge on the menu row.
    var glyph: String {
        switch self {
        case .review: "복"
        case .listen: "듣"
        case .syllable: "자"
        case .trace: "따"
        case .spell: "낱"
        case .write: "쓰"
        case .boss: "★"
        }
    }

    /// SF Symbol used by a level on the winding practice path. Keep this
    /// separate from `glyph`: the menu badges use compact Hangul labels while
    /// path nodes need recognizable, scalable icons.
    var pathGlyph: String {
        switch self {
        case .review: "arrow.clockwise"
        case .listen: "speaker.wave.2.fill"
        case .syllable: "square.grid.2x2.fill"
        case .trace: "pencil.and.scribble"
        case .spell: "textformat.abc"
        case .write: "pencil.line"
        case .boss: "crown.fill"
        }
    }

    /// What the row's trailing pill says when the drill is open.
    var reward: String {
        switch self {
        case .review: "+10 XP"
        case .listen: "+15 XP"
        case .syllable: "+20 XP"
        case .trace: "+15 XP"
        case .spell: "+20 XP"
        case .write: "+25 XP"
        case .boss: "+30 XP"
        }
    }

    /// The kinds this drill deals, in order and repeating. A kind a particular
    /// word cannot support falls back to a plain choice — see `Quiz.session`.
    var kinds: [QuizKind] {
        switch self {
        case .review:
            [.choice]
        case .listen:
            [.listen]
        case .syllable:
            [.syllable]
        case .trace:
            [.trace]
        case .spell:
            [.spell]
        case .write:
            [.write]
        case .boss:
            QuizKind.allCases
        }
    }

    /// A review is short; the boss deals every quiz type once.
    var questionCount: Int {
        switch self {
        case .review: 3
        case .boss: QuizKind.allCases.count
        default: 8
        }
    }

    /// Album words needed before the drill opens. The boss is measured against
    /// one room rather than the whole album — see `isUnlocked(in:)`.
    var minimumWords: Int {
        switch self {
        case .review: 1
        case .listen: 3
        case .syllable: 3
        // Tracing over the real shape needs no recall, so one word is enough
        // to retrace — unlike the drills that need spread to quiz from.
        case .trace: 1
        // Spelling is genuinely scored (the final block), same bar as write.
        case .spell: 3
        case .write: 3
        case .boss: 1
        }
    }

    /// The session runs the drill's full length whenever there is anything to
    /// ask about; a smaller album just brings its words round again.
    func questionCount(forAlbumOf wordCount: Int) -> Int {
        wordCount == 0 ? 0 : questionCount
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
