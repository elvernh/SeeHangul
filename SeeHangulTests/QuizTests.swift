//
//  QuizTests.swift
//  SeeHangulTests
//

import Testing
@testable import SeeHangul

struct QuizTests {

    /// A tiny deterministic generator, so a session is reproducible. Any
    /// linear congruential sequence does — the numbers only have to be stable.
    struct SeededGenerator: RandomNumberGenerator {
        var state: UInt64

        init(seed: UInt64 = 42) { state = seed &* 6_364_136_223_846_793_005 &+ 1 }

        mutating func next() -> UInt64 {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return state
        }
    }

    private func word(_ hangul: String,
                      room: Word.Room = .kitchen,
                      mastery: Int = 0,
                      sentence: String = "이것은 좋은 물건이에요.",
                      photoRef: String? = nil) -> Word {
        Word(hangul: hangul,
             romanization: "ro",
             gloss: "gloss of \(hangul)",
             room: room,
             topikLevel: 1,
             sentence: .init(korean: sentence, english: "This is a good thing."),
             masteryLevel: mastery,
             photoRef: photoRef)
    }

    private func session(_ album: [Word], level: PracticeLevel = .easy, seed: UInt64 = 42) -> [QuizQuestion] {
        var generator = SeededGenerator(seed: seed)
        return Quiz.session(from: album, level: level, using: &generator)
    }

    /// Everything a seeded run should reproduce: the questions in order, and
    /// inside each one the prompt, the answer, and the options, tokens and bank
    /// in the order the learner would see them.
    private func signature(of questions: [QuizQuestion]) -> String {
        questions.map { question in
            [question.answer.hangul,
             question.prompt,
             question.options.map(\.hangul).joined(separator: ","),
             question.tokens.joined(separator: ","),
             question.bank.joined(separator: ",")].joined(separator: "|")
        }.joined(separator: "\n")
    }

    // MARK: - Session shape

    @Test func anEmptyAlbumHasNoSessionAtAnyLevel() {
        for level in PracticeLevel.allCases {
            #expect(session([], level: level).isEmpty)
        }
    }

    @Test func aSingleWordMakesASingleChoiceQuestion() {
        let questions = session([word("컵")])
        #expect(questions.count == 1)
        #expect(questions[0].isBuild == false)
    }

    @Test func aTwoWordAlbumYieldsOnlyChoiceQuestionsOnEasy() {
        let questions = session([word("컵"), word("책")])
        #expect(questions.count == 2)
        #expect(questions.allSatisfy { $0.isBuild == false })
    }

    @Test func aFullSessionOnEasyYieldsThreeChoiceQuestions() {
        let questions = session([word("컵"), word("책"), word("문"), word("창문")])
        #expect(questions.count == 3)
        #expect(questions.allSatisfy { $0.isBuild == false })
    }

    @Test func hardYieldsBuildQuestionsForMultiTokenSentences() {
        let questions = session([word("컵"), word("책")], level: .hard)
        // Hard asks up to 5 questions, our album is 2 words, so min(5, 2) = 2.
        #expect(questions.count == 2)
        #expect(questions.allSatisfy { $0.isBuild == true })
    }

    @Test func questionCountFollowsTheLevelAndClampsToSmallAlbum() {
        let album = [word("컵"), word("책"), word("문"), word("창문"), word("가방"), word("의자")]
        #expect(session(album, level: .easy).count == 3)
        #expect(session(album, level: .medium).count == 5)
        #expect(session([word("컵"), word("책")], level: .medium).count == 2)
    }

    @Test func everyAnswerIsAWordTheLearnerSaved() {
        let album = [word("컵"), word("책"), word("문")]
        let saved = Set(album.map(\.hangul))
        #expect(session(album).allSatisfy { saved.contains($0.answer.hangul) })
    }

    @Test func noWordIsAskedTwiceInOneSession() {
        let album = [word("컵"), word("책"), word("문")]
        let asked = session(album).map(\.answer.hangul)
        #expect(Set(asked).count == asked.count)
    }

    @Test func theLeastKnownWordsComeFirst() {
        let album = [word("컵", mastery: 3), word("책", mastery: 0), word("문", mastery: 1)]
        let asked = session(album).map(\.answer.hangul)
        #expect(asked.first == "책")
    }

    @Test func aFixedSeedReproducesTheSameSession() {
        let album = [word("컵"), word("책"), word("문"), word("창문")]
        #expect(signature(of: session(album, seed: 7)) == signature(of: session(album, seed: 7)))
    }

    @Test func aDifferentSeedShapesADifferentSession() {
        let album = [word("컵"), word("책"), word("문"), word("창문")]
        #expect(signature(of: session(album, seed: 7)) != signature(of: session(album, seed: 8)))
    }

    // MARK: - Choice questions

    @Test func aChoiceQuestionOffersFourDistinctWords() {
        let questions = session([word("컵")])
        let options = questions[0].options
        #expect(options.count == Quiz.choiceCount)
        #expect(Set(options.map(\.hangul)).count == Quiz.choiceCount)
    }

    @Test func theAnswerIsAmongTheChoices() {
        let questions = session([word("컵")])
        #expect(questions[0].options.contains { $0.hangul == questions[0].answer.hangul })
    }

    @Test func aThinAlbumPadsItsChoicesFromTheCatalog() {
        let questions = session([word("컵")])
        // Only one saved word, so three of the four came from the catalog.
        #expect(questions[0].options.count == 4)
    }

    @Test func anAlbumOfOneRoomNamesThatRoomInThePrompt() {
        let album = [word("컵", room: .cafe), word("책", room: .cafe),
                     word("문", room: .cafe), word("창문", room: .cafe)]
        let questions = session(album)
        #expect(questions[0].options.allSatisfy { $0.room == .cafe })
        #expect(questions[0].prompt == "From your Café set.")
    }

    @Test func aMixedRoomChoiceFallsBackToNameThisOne() {
        let album = [word("컵", room: .cafe), word("책", room: .desk),
                     word("문", room: .street), word("창문", room: .bathroom)]
        let questions = session(album)
        #expect(questions[0].options.contains { $0.room != questions[0].answer.room })
        #expect(questions[0].prompt == "Name this one.")
    }

    @Test func aScannedPhotoAsksWhichOneYouScanned() {
        let questions = session([word("컵", photoRef: "a.jpg")])
        #expect(questions[0].prompt == "Which one did you scan?")
    }

    // MARK: - Build questions

    @Test func tokensSplitOnWhitespaceAndKeepPunctuation() {
        #expect(Quiz.tokens(of: "의자에 앉으세요.") == ["의자에", "앉으세요."])
    }

    @Test func theBuildQuestionAsksForTheSentence() {
        let questions = session([word("컵"), word("책")], level: .hard)
        #expect(questions[1].prompt == "Put the sentence together.")
    }

    @Test func theBankHoldsEveryCorrectTokenPlusTwoExtras() {
        let questions = session([word("컵"), word("책")], level: .hard)
        let build = questions[1]
        for token in build.tokens {
            #expect(build.bank.contains(token))
        }
        #expect(build.bank.count == build.tokens.count + Quiz.bankDistractors)
    }

    @Test func theRightTokensInTheRightOrderAreCorrect() {
        let questions = session([word("컵"), word("책")], level: .hard)
        let build = questions[1]
        #expect(Quiz.isCorrect(build.tokens, for: build))
    }

    @Test func theRightTokensInTheWrongOrderAreWrong() {
        let questions = session([word("컵"), word("책")], level: .hard)
        let build = questions[1]
        #expect(Quiz.isCorrect(build.tokens.reversed(), for: build) == false)
    }

    @Test func aWordWithAOneTokenSentenceFallsBackToAChoice() {
        let album = [word("컵", sentence: "컵."), word("책", sentence: "책.")]
        #expect(session(album, level: .hard).allSatisfy { $0.isBuild == false })
    }
}
