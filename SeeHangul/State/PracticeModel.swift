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
    /// Set when a `.write` answer is submitted: whether handwriting recognition
    /// read it as the word. `nil` until then.
    private(set) var writingWasCorrect: Bool?
    private(set) var answers: [QuizAnswer] = []
    private(set) var isFinished = false
    let drill: PracticeDrill

    /// Lives for the session. A miss costs one; the session ends early at zero
    /// rather than running out the full question list.
    static let maxHearts = 5
    private(set) var hearts = PracticeModel.maxHearts

    init(album: [Word],
         drill: PracticeDrill = .review,
         includesCatalogAnswerPadding: Bool = true) {
        self.drill = drill
        var generator = SystemRandomNumberGenerator()
        questions = Quiz.session(from: album,
                                 drill: drill,
                                 includesCatalogAnswerPadding: includesCatalogAnswerPadding,
                                 using: &generator)
        bank = questions.first?.bank ?? []
    }

    /// Previews and tests hand the questions in directly.
    init(questions: [QuizQuestion], drill: PracticeDrill = .review) {
        self.drill = drill
        self.questions = questions
        bank = questions.first?.bank ?? []
    }

    // MARK: - Reading the session

    /// The object drawn as an icon, for the kinds that show one.
    var showsIcon: Bool { current?.quizKind == .icon }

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
        if current.quizKind == .write || current.quizKind == .spell || current.quizKind == .trace {
            return writingWasCorrect ?? false
        }
        return Quiz.isCorrect(placed, for: current)
    }

    /// Out of lives: the session ends after this question's feedback rather
    /// than running the rest of the list.
    var isOutOfHearts: Bool { hearts <= 0 }

    var canCheck: Bool {
        guard let current, current.isAssembly, !isChecked else { return false }
        return placed.count == current.tokens.count
    }

    /// The current question asks the learner to draw the word.
    var isWriting: Bool { current?.quizKind == .write }

    var correctCount: Int { answers.filter(\.wasCorrect).count }

    var result: SessionResult {
        // Out of hearts ends the session before the full list is asked —
        // "total" reports what was actually attempted, not what was planned.
        SessionResult(correct: correctCount,
                      total: isOutOfHearts ? answers.count : questions.count,
                      sticker: nil,
                      levelKey: drill.rawValue)
    }

    // MARK: - Feedback copy

    var feedbackTitle: String {
        guard let current else { return "" }
        guard !wasCorrect else { return "맞아요!" }
        switch current.quizKind {
        case .build:
            return "아니에요 — \(current.answer.sentence.korean)"
        case .syllable, .spell:
            return "아니에요 — \(current.block ?? current.answer.hangul)"
        default:
            return "아니에요 — \(current.answer.hangul)"
        }
    }

    var feedbackSubtitle: String {
        guard !wasCorrect else { return "+\(SessionResult.xpPerCorrect) XP · you scanned this one yourself" }
        return "Back in tomorrow's review pile"
    }

    /// Says the question out loud. A `.listen` question has no other prompt,
    /// so this is called when it comes up as well as when the learner taps
    /// replay; every other kind only speaks on request.
    func speak(slowly: Bool = false) {
        guard let current else { return }
        SpeechPlayer.shared.speak(current.spokenText, slowly: slowly)
    }

    /// The kinds that have nothing to look at say themselves when they appear.
    func speakIfUnprompted() {
        guard current?.quizKind == .listen else { return }
        speak()
    }

    // MARK: - Answering

    /// Only the first tap counts.
    func pick(_ word: Word) {
        guard let current, !current.isAssembly, !isAnswered else { return }
        picked = word
        let correct = word.hangul == current.answer.hangul
        if !correct { loseHeart() }
        answers.append(QuizAnswer(word: current.answer,
                                  wasCorrect: correct,
                                  kindKey: current.kindKey))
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
        let correct = Quiz.isCorrect(placed, for: current)
        if !correct { loseHeart() }
        answers.append(QuizAnswer(word: current.answer,
                                  wasCorrect: correct,
                                  kindKey: current.kindKey))
    }

    /// The learner has drawn the word and handwriting recognition has read it.
    /// One submission locks the question, like the first tap on a choice.
    func submitWriting(reading: String, matchedGuide: Bool? = nil) {
        guard let current, current.quizKind == .write, !isAnswered else { return }
        let correct = matchedGuide ?? Quiz.matchesWriting(reading, answer: current.answer.hangul)
        if !correct { loseHeart() }
        writingWasCorrect = correct
        isChecked = true
        answers.append(QuizAnswer(word: current.answer,
                                  wasCorrect: correct,
                                  kindKey: current.kindKey))
    }

    /// The learner has retraced the word and handwriting recognition has read
    /// it. Scored the same way `.write` is — tracing over the real shape
    /// makes a miss less likely, but a wrong reading still costs a heart.
    func submitTrace(reading: String, matchedGuide: Bool? = nil) {
        guard let current, current.quizKind == .trace, !isAnswered else { return }
        let correct = matchedGuide ?? Quiz.matchesWriting(reading, answer: current.answer.hangul)
        if !correct { loseHeart() }
        writingWasCorrect = correct
        isChecked = true
        answers.append(QuizAnswer(word: current.answer, wasCorrect: correct, kindKey: current.kindKey))
    }

    /// The learner has drawn the block after practicing its letters, and
    /// handwriting recognition has read it. Scored like `.write`, but against
    /// the one block being spelled rather than the whole word.
    func submitSpell(reading: String) {
        guard let current, current.quizKind == .spell, !isAnswered else { return }
        let target = current.block ?? current.answer.hangul
        let correct = Quiz.matchesWriting(reading, answer: target)
        if !correct { loseHeart() }
        writingWasCorrect = correct
        isChecked = true
        answers.append(QuizAnswer(word: current.answer,
                                  wasCorrect: correct,
                                  kindKey: current.kindKey))
    }

    private func loseHeart() {
        hearts = max(0, hearts - 1)
    }

    func advance() {
        guard isAnswered else { return }
        picked = nil
        isChecked = false
        writingWasCorrect = nil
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
