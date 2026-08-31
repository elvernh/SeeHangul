//
//  SessionResult.swift
//  SeeHangul
//
//  What a finished practice session hands to the reward screen.
//

import Foundation

struct SessionResult: Equatable, Identifiable {
    let id = UUID()

    /// Answers the learner got right.
    var correct: Int
    /// Questions asked. Three per session in the prototype.
    var total: Int
    /// Awarded when the sticker for a room completes, if one did.
    var sticker: Sticker?
    /// Which level the session was played at, as a string. It rides along so
    /// practice history can record it without every screen between here and the
    /// store learning a new parameter — and it stays a string so a revised quiz
    /// can name levels this build has never heard of.
    var levelKey: String = PracticeDrill.review.rawValue

    /// 10 XP per correct answer, applied at the end of the session.
    static let xpPerCorrect = 10

    var xpEarned: Int { correct * Self.xpPerCorrect }

    var isCleanSweep: Bool { correct == total && total > 0 }

    /// `id` is presentation identity only — two sessions with the same score are
    /// the same result.
    static func == (lhs: SessionResult, rhs: SessionResult) -> Bool {
        lhs.correct == rhs.correct && lhs.total == rhs.total && lhs.sticker == rhs.sticker
    }

    /// "Clean sweep" reads as a reward; anything else is still a finished session.
    var title: String { isCleanSweep ? "Clean sweep" : "Session done" }

    /// The prototype spells the perfect round out in words and keeps the rest numeric.
    var summary: String {
        if isCleanSweep {
            "Three of three right, and Ssiat grew a new leaf. Tomorrow's pile is smaller."
        } else {
            "\(correct) of \(total) right, and your streak is safe. The misses come back tomorrow."
        }
    }

    struct Sticker: Equatable {
        /// The Hangul glyph shown in the chip's circle.
        var glyph: String
        /// The room the sticker completes, e.g. "Kitchen".
        var room: String
        var collected: Int
        var total: Int

        var label: String { "New sticker: \(room) \(collected)/\(total)" }
    }
}
