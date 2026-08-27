//
//  PracticeSession.swift
//  SeeHangul
//
//  One finished round of practice. The quiz itself is expected to change, so
//  nothing here names a question type or a level in the type system: `levelKey`
//  and `Answer.kindKey` are plain strings, and anything a particular kind wants
//  to keep goes in `Answer.detail` as an opaque blob. A quiz rewrite adds
//  strings, not columns.
//

import Foundation
import SwiftData

@Model
final class PracticeSession {
    /// `PracticeLevel.rawValue` today. Deliberately not the enum — a level the
    /// binary no longer knows about still reads back as history.
    var levelKey: String = ""
    var startedAt: Date = Date.distantPast
    var finishedAt: Date = Date.distantPast
    @Relationship(deleteRule: .cascade, inverse: \Answer.session)
    var answers: [Answer] = []

    init(levelKey: String, startedAt: Date = .now, finishedAt: Date = .now) {
        self.levelKey = levelKey
        self.startedAt = startedAt
        self.finishedAt = finishedAt
    }

    /// `nil` when the level is one this build does not carry.
    var level: PracticeLevel? { PracticeLevel(rawValue: levelKey) }

    var total: Int { answers.count }
    var correct: Int { answers.filter(\.wasCorrect).count }
    /// Matches `SessionResult.xpPerCorrect`.
    var xpEarned: Int { correct * SessionResult.xpPerCorrect }
}
