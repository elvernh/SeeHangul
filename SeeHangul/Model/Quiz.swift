//
//  Quiz.swift
//  SeeHangul
//
//  A practice session, built from the words the learner scanned. Pure: the
//  random source is injected, so a session is reproducible in a test.
//

import Foundation

/// One answered question, on its way to `AppState` to move mastery.
struct QuizAnswer: Equatable {
    var word: Word
    /// Which kind of question this was — `QuizQuestion.Kind.key`. Carried as a
    /// string so the store can record it without knowing what a question is.
    var kindKey: String
    var wasCorrect: Bool
}

struct QuizQuestion: Identifiable {
    var answer: Word
    var prompt: String
    var kind: Kind

    var id: String { answer.hangul + prompt }

    enum Kind {
        /// Four words, shuffled, the answer among them.
        case choice(options: [Word])
        /// `tokens` is the sentence in the right order; `bank` is what the
        /// learner taps from, shuffled and padded with tokens that do not belong.
        case build(tokens: [String], bank: [String])

        /// The name the store files an answer under. Free-form on purpose: a
        /// new question type names itself here and the schema does not move.
        var key: String {
            switch self {
            case .choice: return "choice"
            case .build: return "build"
            }
        }
    }

    var isBuild: Bool {
        if case .build = kind { return true }
        return false
    }

    var options: [Word] {
        if case .choice(let options) = kind { return options }
        return []
    }

    var tokens: [String] {
        if case .build(let tokens, _) = kind { return tokens }
        return []
    }

    var bank: [String] {
        if case .build(_, let bank) = kind { return bank }
        return []
    }
}

enum Quiz {
    static let questionsPerSession = PracticeLevel.easy.questionCount
    static let choiceCount = 4
    static let bankDistractors = 2

    /// Questions asked up to the level's count, one per word, least-known first.
    /// Easy and medium levels use choice questions; hard levels use build questions
    /// when the word's sentence can be split into more than one token.
    static func session(from album: [Word],
                        level: PracticeLevel = .easy,
                        catalog: [Word] = WordCatalog.allWords,
                        using generator: inout some RandomNumberGenerator) -> [QuizQuestion] {
        guard !album.isEmpty else { return [] }

        let subjects = subjects(in: album, count: level.questionCount(forAlbumOf: album.count), using: &generator)
        var questions: [QuizQuestion] = []

        for word in subjects {
            if level.prefersBuild, let build = buildQuestion(for: word, album: album, catalog: catalog, using: &generator) {
                questions.append(build)
            } else {
                questions.append(choiceQuestion(for: word, album: album, catalog: catalog, using: &generator))
            }
        }
        return questions
    }

    static func tokens(of sentence: String) -> [String] {
        sentence.split(whereSeparator: \.isWhitespace).map(String.init)
    }

    static func isCorrect(_ placed: [String], for question: QuizQuestion) -> Bool {
        guard case .build(let tokens, _) = question.kind else { return false }
        return placed == tokens
    }

    // MARK: - Picking what to ask

    /// Shuffle first, then sort by mastery: the least-known words come up, and
    /// words on the same footing take turns.
    private static func subjects(in album: [Word],
                                 count: Int,
                                 using generator: inout some RandomNumberGenerator) -> [Word] {
        let shuffled = album.shuffled(using: &generator)
        return Array(shuffled.sorted { $0.masteryLevel < $1.masteryLevel }.prefix(count))
    }

    private static func choiceQuestion(for word: Word,
                                       album: [Word],
                                       catalog: [Word],
                                       using generator: inout some RandomNumberGenerator) -> QuizQuestion {
        var options = [word]
        let fromAlbum = album.shuffled(using: &generator)
        let fromCatalog = catalog.shuffled(using: &generator)

        for candidate in fromAlbum + fromCatalog where options.count < choiceCount {
            guard !options.contains(where: { $0.hangul == candidate.hangul }) else { continue }
            options.append(candidate)
        }
        options.shuffle(using: &generator)

        return QuizQuestion(answer: word,
                            prompt: choicePrompt(for: word, options: options),
                            kind: .choice(options: options))
    }

    private static func choicePrompt(for word: Word, options: [Word]) -> String {
        if word.photoRef != nil { return "Which one did you scan?" }
        if options.allSatisfy({ $0.room == word.room }) { return "From your \(word.room.label) set." }
        return "Name this one."
    }

    /// `nil` when the sentence is a single token — there is nothing to arrange.
    private static func buildQuestion(for word: Word,
                                      album: [Word],
                                      catalog: [Word],
                                      using generator: inout some RandomNumberGenerator) -> QuizQuestion? {
        let correct = tokens(of: word.sentence.korean)
        guard correct.count > 1 else { return nil }

        let others = (album + catalog)
            .filter { $0.hangul != word.hangul }
            .shuffled(using: &generator)

        var extras: [String] = []
        for other in others where extras.count < bankDistractors {
            for token in tokens(of: other.sentence.korean) where extras.count < bankDistractors {
                guard !correct.contains(token), !extras.contains(token) else { continue }
                extras.append(token)
            }
        }

        var bank = correct + extras
        bank.shuffle(using: &generator)

        return QuizQuestion(answer: word,
                            prompt: "Put the sentence together.",
                            kind: .build(tokens: correct, bank: bank))
    }
}
