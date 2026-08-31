//
//  Quiz.swift
//  SeeHangul
//
//  A practice session, built from the words the learner scanned. Pure: the
//  random source is injected, so a session is reproducible in a test.
//
//  Six question kinds. Four ask the learner to pick a word; two ask them to
//  assemble one. Half of them put the word inside its sentence rather than on
//  its own — naming a noun from a picture is the easiest thing Korean asks of
//  you, and the album is full of sentences already.
//

import Foundation

/// What a question asks. The vocabulary of kinds lives here, in one place, and
/// its raw values are what practice history records — see `AnswerRecord`.
enum QuizKind: String, CaseIterable, Sendable {
    /// Four words, no visual. The fallback every word can answer.
    case choice
    /// The object drawn as an icon; pick its name.
    case icon
    /// The word's own sentence with the word taken out; pick what fits.
    case blank
    /// The word read aloud; pick what you heard.
    case listen
    /// Arrange the whole sentence from its words.
    case build
    /// Assemble one syllable block from its jamo — the handoff's `2c`.
    case syllable

    /// Whether the learner taps tiles into slots rather than picking a word.
    var isAssembly: Bool { self == .build || self == .syllable }

    /// Short enough for a chip on the level card, so the learner can see what a
    /// level will actually ask before starting it.
    var label: String {
        switch self {
        case .choice: "Choices"
        case .icon: "Icons"
        case .blank: "Fill the gap"
        case .listen: "Listening"
        case .build: "Sentences"
        case .syllable: "Letters"
        }
    }

    var glyph: String {
        switch self {
        case .choice: "list.bullet"
        case .icon: "square.grid.2x2.fill"
        case .blank: "text.append"
        case .listen: "speaker.wave.2.fill"
        case .build: "text.alignleft"
        case .syllable: "character.ko"
        }
    }
}

/// One answered question, on its way to `AppState` to move mastery.
struct QuizAnswer: Equatable {
    var word: Word
    var wasCorrect: Bool
    /// Which kind of question this was, as a string. The store keeps it
    /// verbatim and never interprets it, so a revised quiz can name its own
    /// kinds without a schema change. See `AnswerRecord`.
    var kindKey: String = QuizKind.choice.rawValue
}

struct QuizQuestion: Identifiable {
    var answer: Word
    var prompt: String
    var kind: Kind

    var id: String { answer.hangul + prompt + kindKey }

    enum Kind {
        /// Four words, shuffled, the answer among them.
        case choice(options: [Word])
        /// Same, behind the object's icon.
        case icon(options: [Word])
        /// Same, behind the sentence with a gap where the word belongs.
        case blank(masked: String, options: [Word])
        /// Same, behind the word read aloud.
        case listen(options: [Word])
        /// `tokens` is the sentence in the right order; `bank` is what the
        /// learner taps from, shuffled and padded with tokens that do not belong.
        case build(tokens: [String], bank: [String])
        /// One syllable of the word, spelled from its jamo. `tokens` is the
        /// right order; `bank` is padded with letters that do not belong.
        case syllable(block: String, tokens: [String], bank: [String])

        var quizKind: QuizKind {
            switch self {
            case .choice: .choice
            case .icon: .icon
            case .blank: .blank
            case .listen: .listen
            case .build: .build
            case .syllable: .syllable
            }
        }
    }

    var quizKind: QuizKind { kind.quizKind }
    var kindKey: String { quizKind.rawValue }

    /// Tiles into slots, rather than a row of words to pick from.
    var isAssembly: Bool { quizKind.isAssembly }

    var options: [Word] {
        switch kind {
        case .choice(let options), .icon(let options), .listen(let options):
            options
        case .blank(_, let options):
            options
        case .build, .syllable:
            []
        }
    }

    var tokens: [String] {
        switch kind {
        case .build(let tokens, _): tokens
        case .syllable(_, let tokens, _): tokens
        default: []
        }
    }

    var bank: [String] {
        switch kind {
        case .build(_, let bank): bank
        case .syllable(_, _, let bank): bank
        default: []
        }
    }

    /// The sentence with a gap, for `.blank`.
    var maskedSentence: String? {
        if case .blank(let masked, _) = kind { return masked }
        return nil
    }

    /// The syllable being spelled, for `.syllable`.
    var block: String? {
        if case .syllable(let block, _, _) = kind { return block }
        return nil
    }

    /// What the audio button says. The sentence for a sentence question, the
    /// word otherwise.
    var spokenText: String {
        switch quizKind {
        case .build, .blank: answer.sentence.korean
        default: answer.hangul
        }
    }
}

enum Quiz {
    static let choiceCount = 4
    static let bankDistractors = 2
    /// Extra jamo in a syllable bank. Fewer than a sentence's, because the
    /// alphabet is a smaller space and three wrong letters is already hard.
    static let jamoDistractors = 3
    /// The gap a `.blank` question leaves behind.
    static let gap = "____"

    /// Questions up to the level's count, one per word, least-known first.
    /// Each level names the kinds it wants and they are dealt in turn; a kind a
    /// given word cannot support falls back to a plain choice, so a session is
    /// never short.
    static func session(from album: [Word],
                        drill: PracticeDrill = .review,
                        catalog: [Word] = WordCatalog.allWords,
                        using generator: inout some RandomNumberGenerator) -> [QuizQuestion] {
        // The boss draws from one room; everything else from the whole album.
        let pool = drill.subjects(in: album)
        guard !pool.isEmpty else { return [] }

        let subjects = subjects(in: pool,
                                count: drill.questionCount(forAlbumOf: pool.count),
                                using: &generator)
        let wanted = drill.kinds
        guard !wanted.isEmpty else { return [] }

        return subjects.enumerated().map { index, word in
            let kind = wanted[index % wanted.count]
            return question(kind, for: word, album: pool, catalog: catalog, using: &generator)
                ?? choiceQuestion(for: word, album: pool, catalog: catalog, using: &generator)
        }
    }

    /// `nil` when this word cannot support the kind — a one-word sentence has
    /// nothing to arrange, and a sentence that never says the word has no gap
    /// to leave.
    static func question(_ kind: QuizKind,
                         for word: Word,
                         album: [Word],
                         catalog: [Word],
                         using generator: inout some RandomNumberGenerator) -> QuizQuestion? {
        switch kind {
        case .choice:
            return choiceQuestion(for: word, album: album, catalog: catalog, using: &generator)
        case .icon:
            return QuizQuestion(answer: word,
                                prompt: "Name this one.",
                                kind: .icon(options: options(for: word, album: album, catalog: catalog, using: &generator)))
        case .listen:
            return QuizQuestion(answer: word,
                                prompt: "Which one did you hear?",
                                kind: .listen(options: options(for: word, album: album, catalog: catalog, using: &generator)))
        case .blank:
            guard let masked = masking(word.sentence.korean, hiding: word.hangul) else { return nil }
            return QuizQuestion(answer: word,
                                prompt: "Which word fits?",
                                kind: .blank(masked: masked,
                                             options: options(for: word, album: album, catalog: catalog, using: &generator)))
        case .build:
            return buildQuestion(for: word, album: album, catalog: catalog, using: &generator)
        case .syllable:
            return syllableQuestion(for: word, album: album, catalog: catalog, using: &generator)
        }
    }

    static func tokens(of sentence: String) -> [String] {
        sentence.split(whereSeparator: \.isWhitespace).map(String.init)
    }

    /// The sentence with the first mention of the word replaced by a gap.
    /// `nil` when the sentence never says it — Korean glues particles onto the
    /// noun (컵 → 컵이), so the word is a prefix of the token rather than the
    /// whole of it, and the particle is deliberately left behind as a clue.
    static func masking(_ sentence: String, hiding word: String) -> String? {
        guard let range = sentence.range(of: word) else { return nil }
        return sentence.replacingCharacters(in: range, with: gap)
    }

    /// Both assembly kinds answer the same way: the tiles, in order.
    static func isCorrect(_ placed: [String], for question: QuizQuestion) -> Bool {
        guard question.isAssembly else { return false }
        return placed == question.tokens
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

    /// Four words with the answer among them, the album first so the wrong ones
    /// are also words the learner has met.
    private static func options(for word: Word,
                                album: [Word],
                                catalog: [Word],
                                using generator: inout some RandomNumberGenerator) -> [Word] {
        var options = [word]
        let fromAlbum = album.shuffled(using: &generator)
        let fromCatalog = catalog.shuffled(using: &generator)

        for candidate in fromAlbum + fromCatalog where options.count < choiceCount {
            guard !options.contains(where: { $0.hangul == candidate.hangul }) else { continue }
            options.append(candidate)
        }
        options.shuffle(using: &generator)
        return options
    }

    private static func choiceQuestion(for word: Word,
                                       album: [Word],
                                       catalog: [Word],
                                       using generator: inout some RandomNumberGenerator) -> QuizQuestion {
        let options = options(for: word, album: album, catalog: catalog, using: &generator)
        return QuizQuestion(answer: word,
                            prompt: choicePrompt(for: word, options: options),
                            kind: .choice(options: options))
    }

    private static func choicePrompt(for word: Word, options: [Word]) -> String {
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

    /// One block of the word, spelled out. `nil` when no syllable of it has at
    /// least two letters to arrange.
    private static func syllableQuestion(for word: Word,
                                         album: [Word],
                                         catalog: [Word],
                                         using generator: inout some RandomNumberGenerator) -> QuizQuestion? {
        let candidates = Hangul.syllables(of: word.hangul).filter { $0.letters.count > 1 }
        guard let target = candidates.randomElement(using: &generator) else { return nil }

        let correct = target.letters.map(\.glyph)
        let others = (album + catalog)
            .filter { $0.hangul != word.hangul }
            .shuffled(using: &generator)

        var extras: [String] = []
        for other in others where extras.count < jamoDistractors {
            for letter in Hangul.jamo(of: other.hangul).map(\.glyph) where extras.count < jamoDistractors {
                guard !correct.contains(letter), !extras.contains(letter) else { continue }
                extras.append(letter)
            }
        }

        var bank = correct + extras
        bank.shuffle(using: &generator)

        return QuizQuestion(answer: word,
                            prompt: "Build the block.",
                            kind: .syllable(block: target.glyph, tokens: correct, bank: bank))
    }
}
