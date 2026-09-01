//
//  QuizKindTests.swift
//  SeeHangulTests
//
//  The five question kinds beyond a plain choice, and the rules that decide
//  when each one can be asked.
//

import Foundation
import Testing
@testable import SeeHangul

struct QuizKindTests {

    private func word(_ hangul: String,
                      gloss: String = "gloss",
                      room: Word.Room = .kitchen,
                      sentence: String = "컵이 책상 위에 있어요.") -> Word {
        Word(hangul: hangul,
             romanization: "ro",
             gloss: gloss,
             room: room,
             topikLevel: 1,
             sentence: .init(korean: sentence, english: "The cup is on the desk."))
    }

    private func make(_ kind: QuizKind, for word: Word, album: [Word] = []) -> QuizQuestion? {
        var generator = SeededGenerator(seed: 7)
        return Quiz.question(kind,
                             for: word,
                             album: album.isEmpty ? [word] : album,
                             catalog: WordCatalog.allWords,
                             using: &generator)
    }

    // MARK: - Fill the gap

    @Test func theBlankTakesTheWordOutButLeavesTheParticle() throws {
        let cup = word("컵")
        let question = try #require(make(.blank, for: cup))
        let masked = try #require(question.maskedSentence)

        #expect(masked == "____이 책상 위에 있어요.")
        #expect(!masked.contains("컵"))
        #expect(masked.contains("이 책상"), "the particle is the clue and stays behind")
    }

    /// A sentence that never says the word has no gap to leave, so the kind
    /// declines and the session falls back.
    @Test func aSentenceThatNeverSaysTheWordCannotBeBlanked() {
        let odd = word("컵", sentence: "책상 위에 있어요.")
        #expect(make(.blank, for: odd) == nil)
    }

    @Test func onlyTheFirstMentionIsRemoved() throws {
        let repeated = word("컵", sentence: "컵과 컵.")
        let masked = try #require(make(.blank, for: repeated)?.maskedSentence)
        #expect(masked == "____과 컵.")
    }

    @Test func aBlankStillOffersFourWordsWithTheAnswerAmongThem() throws {
        let cup = word("컵")
        let question = try #require(make(.blank, for: cup))
        #expect(question.options.count == Quiz.choiceCount)
        #expect(question.options.contains { $0.hangul == "컵" })
    }

    // MARK: - Syllable blocks

    @Test func aSyllableQuestionSpellsOneBlockFromItsJamo() throws {
        let question = try #require(make(.syllable, for: word("컵")))
        let block = try #require(question.block)

        #expect(block == "컵")
        #expect(question.tokens == ["ㅋ", "ㅓ", "ㅂ"])
        #expect(question.bank.count == question.tokens.count + Quiz.jamoDistractors)
        for letter in question.tokens {
            #expect(question.bank.contains(letter))
        }
    }

    @Test func aMultiSyllableWordIsSpelledOneBlockAtATime() throws {
        let question = try #require(make(.syllable, for: word("책상")))
        let block = try #require(question.block)

        #expect(["책", "상"].contains(block))
        #expect(question.tokens.count >= 2)
    }

    @Test func theRightOrderIsTheOnlyRightAnswer() throws {
        let question = try #require(make(.syllable, for: word("컵")))
        #expect(Quiz.isCorrect(["ㅋ", "ㅓ", "ㅂ"], for: question))
        #expect(Quiz.isCorrect(["ㅂ", "ㅓ", "ㅋ"], for: question) == false)
        #expect(Quiz.isCorrect([], for: question) == false)
    }

    // MARK: - Spelling (letter by letter, then the block)

    @Test func aSpellQuestionNamesOneBlockAndItsLetters() throws {
        let question = try #require(make(.spell, for: word("컵")))
        let block = try #require(question.block)

        #expect(block == "컵")
        #expect(question.letters == ["ㅋ", "ㅓ", "ㅂ"])
        // Nothing to tap — the letters are drawn, not assembled from a bank.
        #expect(question.tokens.isEmpty)
        #expect(question.bank.isEmpty)
    }

    // MARK: - Icon and listening

    @Test func anIconQuestionCarriesNoTilesAndFourChoices() throws {
        let question = try #require(make(.icon, for: word("컵")))
        #expect(question.quizKind == .icon)
        #expect(question.isAssembly == false)
        #expect(question.options.count == Quiz.choiceCount)
        #expect(question.tokens.isEmpty)
    }

    /// A listening question reads the word and then its sentence, so the ear
    /// gets it alone and in context; a sentence question reads the sentence;
    /// nothing else is read out.
    @Test func whatIsSpokenMatchesWhatIsAsked() throws {
        let cup = word("컵")
        #expect(try #require(make(.listen, for: cup)).spokenText == "컵. 컵이 책상 위에 있어요.")
        #expect(try #require(make(.icon, for: cup)).spokenText == "컵")
        #expect(try #require(make(.blank, for: cup)).spokenText == "컵이 책상 위에 있어요.")
        #expect(try #require(make(.build, for: cup)).spokenText == "컵이 책상 위에 있어요.")
    }

    /// When the sentence never says the word, the listening question falls back
    /// to reading the word on its own rather than an out-of-context sentence.
    @Test func aListeningQuestionReadsJustTheWordWhenTheSentenceLacksIt() throws {
        let cup = word("컵", sentence: "이것은 좋은 물건이에요.")
        #expect(try #require(make(.listen, for: cup)).spokenText == "컵")
    }

    // MARK: - Levels

    /// Most of the review, and much of the boss, put the word inside its
    /// sentence rather than on its own. That is the point of the drill mix, so
    /// it is worth a test rather than a comment.
    @Test func theDrillsLeanOnSentences() {
        let sentenceKinds: Set<QuizKind> = [.blank, .build]

        let review = PracticeDrill.review.kinds.filter(sentenceKinds.contains).count
        #expect(review * 2 >= PracticeDrill.review.kinds.count, "at least half of the review")

        let boss = PracticeDrill.boss.kinds.filter(sentenceKinds.contains).count
        #expect(boss >= 2, "the boss leans on sentence work")
    }

    @Test func everyDrillDealsSomething() {
        for drill in PracticeDrill.allCases {
            #expect(!drill.kinds.isEmpty, "\(drill.title) deals nothing")
        }
        // The two named drills ask exactly the one kind they advertise.
        #expect(PracticeDrill.listen.kinds == [.listen])
        #expect(PracticeDrill.syllable.kinds == [.syllable])
    }

    @Test func onlyReviewAndTraceAreOpenOnASingleWord() {
        let one = [Word(hangul: "컵", romanization: "keop", gloss: "Cup", room: .kitchen,
                        topikLevel: 1, sentence: .init(korean: "컵.", english: "Cup."))]
        #expect(PracticeDrill.review.isUnlocked(in: one))
        // Tracing asks for no recall and has no wrong answer, so it opens on
        // one word same as review — the drills below still need spread.
        #expect(PracticeDrill.trace.isUnlocked(in: one))
        #expect(!PracticeDrill.listen.isUnlocked(in: one))
        #expect(!PracticeDrill.syllable.isUnlocked(in: one))
        #expect(!PracticeDrill.spell.isUnlocked(in: one))
        #expect(!PracticeDrill.write.isUnlocked(in: one))
        #expect(!PracticeDrill.boss.isUnlocked(in: one))
    }
}

/// Reproducible randomness, so a generated question can be asserted on.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed &* 2_862_933_555_777_941_757 &+ 3_037_000_493 }

    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
}
