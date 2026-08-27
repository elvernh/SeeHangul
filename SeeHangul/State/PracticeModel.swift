//
//  PracticeModel.swift
//  SeeHangul
//
//  One practice session. The first tap on a choice locks it; a built sentence
//  is locked by "Check". Nothing here persists — `AppState.finish(_:answers:)`
//  is handed the answers when the session ends.
//

import Foundation
import Observation

@Observable
@MainActor
final class PracticeModel {
    private(set) var questions: [QuizQuestion]
    private(set) var index = 0
    private(set) var picked: Word?
    /// Tokens on the answer line, in the order the learner placed them.
    private(set) var placed: [String] = []
    /// What is left to tap, in bank order.
    private(set) var bank: [String] = []
    private(set) var isChecked = false
    private(set) var answers: [QuizAnswer] = []
    private(set) var isFinished = false
    let level: PracticeLevel

    init(album: [Word], level: PracticeLevel = .easy) {
        self.level = level
        var generator = SystemRandomNumberGenerator()
        questions = Quiz.session(from: album, level: level, using: &generator)
        bank = questions.first?.bank ?? []
    }

    /// Previews and tests hand the questions in directly.
    init(questions: [QuizQuestion], level: PracticeLevel = .easy) {
        self.level = level
        self.questions = questions
        bank = questions.first?.bank ?? []
    }

    // MARK: - Reading the session

    var showsPhoto: Bool { level.showsPhoto }

    var isEmpty: Bool { questions.isEmpty }

    var current: QuizQuestion? {
        index < questions.count ? questions[index] : nil
    }

    var counterLabel: String {
        "\(min(index + 1, questions.count))/\(questions.count)"
    }

    /// Fills as questions are answered, not as they are shown.
    var progress: Double {
        guard !questions.isEmpty else { return 0 }
        return Double(index + (isAnswered ? 1 : 0)) / Double(questions.count)
    }

    var isAnswered: Bool { picked != nil || isChecked }

    var wasCorrect: Bool {
        guard let current else { return false }
        if let picked { return picked.hangul == current.answer.hangul }
        guard isChecked else { return false }
        return Quiz.isCorrect(placed, for: current)
    }

    var canCheck: Bool {
        guard let current, current.isBuild, !isChecked else { return false }
        return placed.count == current.tokens.count
    }

    var correctCount: Int { answers.filter(\.wasCorrect).count }

    var result: SessionResult {
        SessionResult(correct: correctCount, total: questions.count, sticker: nil)
    }

    // MARK: - Feedback copy

    var feedbackTitle: String {
        guard let current else { return "" }
        guard !wasCorrect else { return "맞아요!" }
        return current.isBuild
            ? "아니에요 — \(current.answer.sentence.korean)"
            : "아니에요 — \(current.answer.hangul)"
    }

    var feedbackSubtitle: String {
        wasCorrect
            ? "+\(SessionResult.xpPerCorrect) XP · you scanned this one yourself"
            : "Back in tomorrow's review pile"
    }

    // MARK: - Answering

    /// Only the first tap counts.
    func pick(_ word: Word) {
        guard let current, !current.isBuild, !isAnswered else { return }
        picked = word
        answers.append(QuizAnswer(word: current.answer,
                                  kindKey: current.kind.key,
                                  wasCorrect: word.hangul == current.answer.hangul))
    }

    func place(at bankIndex: Int) {
        guard !isChecked, bank.indices.contains(bankIndex) else { return }
        placed.append(bank.remove(at: bankIndex))
    }

    func removePlaced(at placedIndex: Int) {
        guard !isChecked, placed.indices.contains(placedIndex) else { return }
        bank.append(placed.remove(at: placedIndex))
    }

    func check() {
        guard canCheck, let current else { return }
        isChecked = true
        answers.append(QuizAnswer(word: current.answer,
                                  kindKey: current.kind.key,
                                  wasCorrect: Quiz.isCorrect(placed, for: current)))
    }

    func advance() {
        guard isAnswered else { return }
        picked = nil
        isChecked = false
        placed = []
        index += 1

        if index >= questions.count {
            isFinished = true
            bank = []
        } else {
            bank = questions[index].bank
        }
    }
}
