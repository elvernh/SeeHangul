//
//  QuizAnswer+Record.swift
//  SeeHangul
//
//  The only place the quiz and the store meet.
//
//  `LearnerStore` does not import `Quiz.swift`, and nothing in the schema names
//  a question type. When the quiz is revised, this file and `Quiz.swift` are
//  what change; the tables do not.
//

import Foundation

extension AnswerRecord {
    init(_ answer: QuizAnswer) {
        self.init(wordKey: answer.word.hangul,
                  kindKey: answer.kindKey,
                  wasCorrect: answer.wasCorrect)
    }
}
