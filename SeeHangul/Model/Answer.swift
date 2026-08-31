//
//  Answer.swift
//  SeeHangul
//
//  One question inside a session, and the reason per-word history exists at
//  all: which words keep coming back wrong.
//
//  `kindKey` is a string and `detail` is an opaque blob on purpose. The quiz is
//  being revised; a new question type should not need a schema change, and the
//  store must never import `Quiz.swift`.
//

import Foundation
import SwiftData

@Model
final class Answer {
    var session: PracticeSession?
    /// The word the question was about. Joins the same way `AlbumEntry` does.
    var wordKey: String = ""
    /// Free-form. `"choice"` and `"build"` today; a revision adds its own.
    var kindKey: String = ""
    var wasCorrect: Bool = false
    var answeredAt: Date = Date.distantPast
    /// Whatever the question type wants to remember — the options shown, the
    /// tokens placed. Nothing reads it generically, so its shape is the quiz's
    /// business and can change without touching this model.
    var detail: Data?

    init(wordKey: String,
         kindKey: String,
         wasCorrect: Bool,
         answeredAt: Date = .now,
         detail: Data? = nil) {
        self.wordKey = wordKey
        self.kindKey = kindKey
        self.wasCorrect = wasCorrect
        self.answeredAt = answeredAt
        self.detail = detail
    }
}
