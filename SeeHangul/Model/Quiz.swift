//
//  Quiz.swift
//  SeeHangul
//
//  A practice session, built from the words the learner scanned. Pure: the
//  random source is injected, so a session is reproducible in a test.
//
//  Nine question kinds. Four ask the learner to pick a word; two ask them to
//  assemble one; three hand them a pen instead. Half the picking kinds put the
//  word inside its sentence rather than on its own — naming a noun from a
//  picture is the easiest thing Korean asks of you, and the album is full of
//  sentences already.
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
    /// Draw the word in Hangul, stroke by stroke, and let handwriting
    /// recognition check it.
    case write
    /// The word's own shape sits underneath, faint, and the learner draws
    /// over it. Scored the same way as `.write` — tracing the real shape
    /// makes a miss less likely, but it's a real check, not an automatic pass.
    case trace
    /// One block, spelled by drawing each of its letters a few times before
    /// the whole thing — a stroke-order card, not a sentence quiz.
    case spell

    /// Whether the learner taps tiles into slots rather than picking a word.
    var isAssembly: Bool { self == .build || self == .syllable }

    /// Whether the learner draws the answer rather than picking or assembling it.
    var isWriting: Bool { self == .write }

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
        case .write: "Writing"
        case .trace: "Tracing"
        case .spell: "Spelling"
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
        case .write: "hand.draw.fill"
        case .trace: "pencil.and.outline"
        case .spell: "square.and.pencil"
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
        case syllable(block: String, blockIndex: Int, tokens: [String], bank: [String])
        /// The learner draws the word; handwriting recognition scores it. The
        /// answer is `QuizQuestion.answer.hangul` — nothing extra is carried.
        case write
        /// The learner retraces the word over its own faint shape. Same
        /// footprint as `.write` — the answer is `QuizQuestion.answer.hangul`.
        case trace
        /// One syllable of the word, drawn letter by letter before the whole
        /// block. `letters` is the order to practice them in; the final block
        /// is scored by handwriting recognition, same as `.write`.
        case spell(block: String, letters: [String])

        var quizKind: QuizKind {
            switch self {
            case .choice: .choice
            case .icon: .icon
            case .blank: .blank
            case .listen: .listen
            case .build: .build
            case .syllable: .syllable
            case .write: .write
            case .trace: .trace
            case .spell: .spell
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
        case .build, .syllable, .write, .trace, .spell:
            []
        }
    }

    var tokens: [String] {
        switch kind {
        case .build(let tokens, _): tokens
        case .syllable(_, _, let tokens, _): tokens
        default: []
        }
    }

    var bank: [String] {
        switch kind {
        case .build(_, let bank): bank
        case .syllable(_, _, _, let bank): bank
        default: []
        }
    }

    /// The sentence with a gap, for `.blank`.
    var maskedSentence: String? {
        if case .blank(let masked, _) = kind { return masked }
        return nil
    }

    /// The syllable being spelled, for `.syllable` and `.spell`.
    var block: String? {
        switch kind {
        case .syllable(let block, _, _, _): block
        case .spell(let block, _): block
        default: nil
        }
    }

    /// Position of the selected syllable in the full word. This matters for
    /// repeated blocks such as the two 나 characters in 바나나.
    var blockIndex: Int? {
        if case .syllable(_, let blockIndex, _, _) = kind { return blockIndex }
        return nil
    }

    /// The letters to draw, in order, before the whole block — `.spell` only.
    var letters: [String] {
        if case .spell(_, let letters) = kind { return letters }
        return []
    }

    /// What the audio button says. A listening question plays its full sentence
    /// without isolating the answer first; the other sentence kinds also read
    /// the sentence, and everything else reads the word.
    var spokenText: String {
        switch quizKind {
        case .listen:
            return answer.sentence.korean
        case .build, .blank:
            return answer.sentence.korean
        default:
            return answer.hangul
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

    /// A session of up to the drill's length, least-known word first. Each level
    /// names the kinds it wants and they are dealt in turn; a kind a given word
    /// cannot support falls back to a plain choice.
    ///
    /// A thin album would ask about one word all session, so catalog words the
    /// learner has not scanned are brought in behind their own — the rooms they
    /// already collect first — to give the round a spread to learn from. A word
    /// is still only ever asked a way it has not been asked yet; once every word
    /// is out of fresh questions the session ends, however short.
    static func session(from album: [Word],
                        drill: PracticeDrill = .review,
                        catalog: [Word] = WordCatalog.allWords,
                        includesCatalogAnswerPadding: Bool = true,
                        using generator: inout some RandomNumberGenerator) -> [QuizQuestion] {
        // The boss draws from one room; everything else from the whole album.
        let pool = drill.subjects(in: album)
        guard !pool.isEmpty else { return [] }

        let wanted = drill.kinds
        guard !wanted.isEmpty else { return [] }

        let target = drill.questionCount(forAlbumOf: pool.count)

        // The learner's own words, least-known first — the order they move
        // through the rows.
        var ordered = pool.shuffled(using: &generator)
            .sorted { $0.masteryLevel < $1.masteryLevel }

        // Not enough scanned words to fill the round: widen it with catalog
        // words from the same rooms the learner is collecting — the section the
        // round belongs to — and only spill into other rooms if that section
        // cannot supply enough.
        if includesCatalogAnswerPadding, ordered.count < target {
            let owned = Set(ordered.map(\.hangul))
            let rooms = Set(pool.map(\.room))
            let pickable = catalog
                .filter { !owned.contains($0.hangul) }
                .shuffled(using: &generator)
            let sameSection = pickable.filter { rooms.contains($0.room) }
            let elsewhere = pickable.filter { !rooms.contains($0.room) }
            ordered.append(contentsOf: (sameSection + elsewhere).prefix(target - ordered.count))
        }

        // The kinds a recurring word may be re-asked with: the drill's own,
        // de-duplicated, then a plain choice as the universal fallback.
        var fillable = wanted.reduce(into: [QuizKind]()) { kinds, kind in
            if !kinds.contains(kind) { kinds.append(kind) }
        }
        if !fillable.contains(.choice) { fillable.append(.choice) }

        var questions: [QuizQuestion] = []
        var askedKinds: [String: Set<QuizKind>] = [:]
        var slot = 0

        // Walk the words round and round; stop when the target is met or a
        // whole lap adds nothing new.
        while questions.count < target {
            let lapStart = questions.count

            for word in ordered where questions.count < target {
                let used = askedKinds[word.hangul, default: []]
                let preferred = wanted[slot % wanted.count]

                let built: QuizQuestion?
                if used.isEmpty {
                    // First time this word comes up: the kind the slot wants,
                    // or a plain choice if the word cannot support it.
                    built = question(preferred, for: word, album: pool, catalog: catalog, using: &generator)
                        ?? choiceQuestion(for: word, album: pool, catalog: catalog, using: &generator)
                } else {
                    // It has come round again — the first kind it has not been
                    // asked yet that this word can actually support.
                    var candidate: QuizQuestion?
                    var seen: Set<QuizKind> = []
                    for kind in [preferred] + fillable where candidate == nil {
                        guard seen.insert(kind).inserted, !used.contains(kind) else { continue }
                        candidate = question(kind, for: word, album: pool, catalog: catalog, using: &generator)
                        askedKinds[word.hangul, default: []].insert(kind)   // asked or declined — don't retry
                    }
                    built = candidate
                }

                guard let built else { continue }   // this word is spent
                questions.append(built)
                askedKinds[word.hangul, default: []].insert(built.quizKind)
                slot += 1
            }

            if questions.count == lapStart { break }
        }

        return questions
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
                                prompt: "Which word did you hear?",
                                kind: .listen(options: options(for: word, album: album, catalog: catalog, using: &generator)))
        case .write:
            return QuizQuestion(answer: word,
                                prompt: "Write it in Hangul.",
                                kind: .write)
        case .trace:
            return QuizQuestion(answer: word,
                                prompt: "Trace it in Hangul.",
                                kind: .trace)
        case .spell:
            return spellQuestion(for: word, album: album, catalog: catalog, using: &generator)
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

    /// Whether a handwriting reading counts as the answer for a `.write`
    /// question. Recognition of a hand-drawn word is rough, so spacing and
    /// punctuation are dropped and only the Hangul is compared — but the
    /// reading still has to land the whole word.
    static func matchesWriting(_ reading: String, answer: String) -> Bool {
        func hangulOnly(_ text: String) -> String {
            String(String.UnicodeScalarView(text.unicodeScalars.filter { scalar in
                (0xAC00...0xD7A3).contains(scalar.value) || (0x3131...0x318E).contains(scalar.value)
            }))
        }
        let target = hangulOnly(answer)
        guard !target.isEmpty else { return false }
        return hangulOnly(reading) == target
    }

    // MARK: - Picking what to ask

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
                            prompt: choicePrompt(for: word, options: options, using: &generator),
                            kind: .choice(options: options))
    }

    private static func choicePrompt(for word: Word,
                                     options: [Word],
                                     using generator: inout some RandomNumberGenerator) -> String {
        if options.allSatisfy({ $0.room == word.room }) { return "From your \(word.room.label) set." }
        let prompts = ["Which one did you scan?", "Name this one."]
        return prompts.randomElement(using: &generator) ?? "Name this one."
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
                            kind: .syllable(block: target.glyph,
                                            blockIndex: target.index,
                                            tokens: correct,
                                            bank: bank))
    }

    /// One block of the word, drawn letter by letter. `nil` when no syllable
    /// of it has at least two letters to practice — same restriction as
    /// `.syllable`, so the two kinds always agree on which words qualify.
    private static func spellQuestion(for word: Word,
                                      album: [Word],
                                      catalog: [Word],
                                      using generator: inout some RandomNumberGenerator) -> QuizQuestion? {
        let candidates = Hangul.syllables(of: word.hangul).filter { $0.letters.count > 1 }
        guard let target = candidates.randomElement(using: &generator) else { return nil }

        return QuizQuestion(answer: word,
                            prompt: "Spell it, letter by letter.",
                            kind: .spell(block: target.glyph, letters: target.letters.map(\.glyph)))
    }
}
