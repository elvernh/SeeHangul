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

    /// The default fixture's sentence deliberately does not contain its own
    /// word, so the sentence kinds decline and fall back. This one says it.
    private func speaking(_ hangul: String, room: Word.Room = .kitchen) -> Word {
        word(hangul, room: room, sentence: "\(hangul)이 책상 위에 있어요.")
    }

    /// A full room makes it easy to verify that the boss deals every kind.
    private func fullKitchen() -> [Word] {
        ["컵", "그릇", "접시", "숟가락", "포크"].map { speaking($0) }
    }

    private func session(_ album: [Word], drill: PracticeDrill = .review, seed: UInt64 = 42) -> [QuizQuestion] {
        var generator = SeededGenerator(seed: seed)
        return Quiz.session(from: album, drill: drill, using: &generator)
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

    @Test func anEmptyAlbumHasNoSessionForAnyDrill() {
        for drill in PracticeDrill.allCases {
            #expect(session([], drill: drill).isEmpty)
        }
    }

    @Test func aThinAlbumIsWidenedWithCatalogWordsForVariety() {
        let questions = session([word("컵")])   // one scanned word
        #expect(questions.count > 1, "one word is still more than one question")
        // The round teaches a spread, not 컵 over and over…
        #expect(Set(questions.map(\.answer.hangul)).count > 1)
        // …and the learner's own word still leads it.
        #expect(questions.first?.answer.hangul == "컵")
        #expect(questions.filter(\.isAssembly).isEmpty)
    }

    @Test func aPhotoReviewCanLimitAnswersToItsOwnCaptures() {
        let scanned = [word("컵", photoRef: "cup.jpg"), word("책", photoRef: "book.jpg")]
        var generator = SeededGenerator(seed: 42)
        let questions = Quiz.session(from: scanned,
                                     includesCatalogAnswerPadding: false,
                                     using: &generator)

        #expect(!questions.isEmpty)
        #expect(questions.allSatisfy { scanned.contains($0.answer) })
    }

    /// One scanned kitchen word still makes a full-length round, and every
    /// question is about a kitchen word — the section the word belongs to.
    @Test func oneWordFillsTheRoundFromItsOwnRoom() throws {
        let cup = try #require(WordCatalog.word(forHangul: "컵"))   // a kitchen word
        let questions = session([cup])

        #expect(questions.count == PracticeDrill.review.questionCount, "a full eight questions")
        #expect(questions.contains { $0.answer.hangul == "컵" }, "still revolves around the scanned word")
        #expect(questions.allSatisfy { $0.answer.room == cup.room }, "and stays in the kitchen section")
    }

    @Test func theReviewOnlyEverAsksTheLearnerToPick() {
        let questions = session([word("컵"), word("책")])
        #expect(questions.count == PracticeDrill.review.questionCount)
        #expect(questions.filter(\.isAssembly).isEmpty)
    }

    @Test func aReviewFillsItsQuestionCountFromASmallAlbum() {
        let questions = session([word("컵"), word("책"), word("문"), word("창문")])
        #expect(questions.count == PracticeDrill.review.questionCount,
                "a few words carry a full review — catalog words fill the rest, each question distinct")
        #expect(questions.filter(\.isAssembly).isEmpty, "the review never asks for tiles")
        #expect(Set(questions.map(\.id)).count == questions.count, "no question repeats")
    }

    /// The review opens on a sentence gap — putting the word back inside its
    /// sentence is the point of the drill.
    @Test func theReviewLeadsWithASentenceGap() {
        let questions = session([speaking("컵"), speaking("책"), speaking("문")])
        #expect(questions.first?.quizKind == .blank)
    }

    /// Second in the review's deal is the icon, which every word can answer.
    @Test func theReviewAsksForTheIconSecond() {
        let questions = session([speaking("컵"), speaking("책"), speaking("문")])
        #expect(questions.count >= 2)
        #expect(questions[1].quizKind == .icon)
    }

    /// The boss opens on the whole sentence — the hardest thing it asks.
    @Test func theBossLeadsWithTheSentence() {
        let questions = session(fullKitchen(), drill: .boss)
        #expect(questions.count == PracticeDrill.boss.questionCount)
        #expect(questions.first?.quizKind == .choice)
        #expect(questions.contains { $0.isAssembly })
    }

    @Test func theBossDealsEveryQuestionKind() {
        let questions = session(fullKitchen(), drill: .boss)

        #expect(questions.count == QuizKind.allCases.count)
        #expect(Set(questions.map(\.quizKind)) == Set(QuizKind.allCases))
    }

    @Test func theSessionAlwaysFillsToTheDrillsLength() {
        let album = [word("컵"), word("책"), word("문"), word("창문"), word("가방"), word("의자")]
        #expect(session(album, drill: .review).count == PracticeDrill.review.questionCount)
        #expect(session(album, drill: .listen).count == PracticeDrill.listen.questionCount)
        // Two words is enough: catalog words fill the rest of the round.
        #expect(session([word("컵"), word("책")], drill: .listen).count == PracticeDrill.listen.questionCount)
    }

    @Test func theLearnersOwnWordsAreAskedBeforeAnyCatalogPadding() {
        let album = [word("컵"), word("책"), word("문")]
        let saved = Set(album.map(\.hangul))
        let asked = session(album).map(\.answer.hangul)
        // The three saved words lead; catalog padding only fills what's left.
        #expect(Set(asked.prefix(saved.count)) == saved)
        #expect(asked.count == PracticeDrill.review.questionCount)
    }

    @Test func aFullAlbumNeedsNoCatalogPadding() {
        let album = ["컵", "책", "문", "창문", "가방", "의자", "펜", "연필"].map { word($0) }
        let saved = Set(album.map(\.hangul))
        #expect(album.count >= PracticeDrill.review.questionCount)
        #expect(session(album).allSatisfy { saved.contains($0.answer.hangul) })
    }

    /// No question is ever repeated within one session.
    @Test func noQuestionRepeatsInOneSession() {
        for drill in PracticeDrill.allCases {
            let questions = session(fullKitchen(), drill: drill)
            #expect(Set(questions.map(\.id)).count == questions.count, "\(drill.title)")
        }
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

    @Test func anAlbumOfOneRoomNamesThatRoomInThePrompt() throws {
        let album = [word("컵", room: .cafe), word("책", room: .cafe),
                     word("문", room: .cafe), word("창문", room: .cafe)]
        // Only the plain choice names the room; the kinds with something to
        // look at let the picture do the asking.
        let choice = try #require(session(album).first { $0.quizKind == .choice })
        #expect(choice.options.allSatisfy { $0.room == .cafe })
        #expect(choice.prompt == "From your Café set.")
    }

    @Test func aMixedRoomChoiceFallsBackToNameThisOne() throws {
        let album = [word("컵", room: .cafe), word("책", room: .desk),
                     word("문", room: .street), word("창문", room: .bathroom)]
        let choice = try #require(session(album).first { $0.quizKind == .choice })
        #expect(choice.options.contains { $0.room != choice.answer.room })
        #expect(choice.prompt == "Name this one.")
    }

    /// Practice no longer shows the learner's own capture — a scan is often a
    /// dim crop that teaches the photo rather than the word, so the object is
    /// drawn as an icon instead. A word saved without a capture asks exactly
    /// the same question as one saved with it.
    @Test func aQuestionDoesNotDependOnHavingAPhoto() {
        let withPhoto = session([word("컵", photoRef: "a.jpg")])
        let without = session([word("컵")])

        #expect(withPhoto[0].quizKind == without[0].quizKind)
        #expect(withPhoto[0].prompt == without[0].prompt)
        // Whatever it asks, it is never a question about a picture the learner
        // may not have.
        #expect(withPhoto[0].quizKind != .listen || without[0].quizKind != .listen)
    }

    // MARK: - Build questions

    @Test func tokensSplitOnWhitespaceAndKeepPunctuation() {
        #expect(Quiz.tokens(of: "의자에 앉으세요.") == ["의자에", "앉으세요."])
    }

    @Test func theBuildQuestionAsksForTheSentence() throws {
        let questions = session(fullKitchen(), drill: .boss)
        let build = try #require(questions.first { $0.quizKind == .build })
        #expect(build.prompt == "Put the sentence together.")
    }

    @Test func theBankHoldsEveryCorrectTokenPlusTwoExtras() throws {
        let questions = session(fullKitchen(), drill: .boss)
        let build = try #require(questions.first { $0.quizKind == .build })
        for token in build.tokens {
            #expect(build.bank.contains(token))
        }
        #expect(build.bank.count == build.tokens.count + Quiz.bankDistractors)
    }

    @Test func theRightTokensInTheRightOrderAreCorrect() throws {
        let questions = session(fullKitchen(), drill: .boss)
        let build = try #require(questions.first { $0.quizKind == .build })
        #expect(Quiz.isCorrect(build.tokens, for: build))
    }

    @Test func theRightTokensInTheWrongOrderAreWrong() throws {
        let questions = session(fullKitchen(), drill: .boss)
        let build = try #require(questions.first { $0.quizKind == .build })
        #expect(Quiz.isCorrect(build.tokens.reversed(), for: build) == false)
    }

    /// A sentence of one word has nothing to arrange, so the sentence question
    /// cannot be built for it. The session stays full by falling back rather
    /// than coming up short.
    @Test func aWordWithAOneTokenSentenceFallsBackRatherThanVanishing() {
        // A full album, so nothing is padded in from the catalog — every
        // subject here has a one-token sentence and cannot support a build.
        let album = ["컵", "그릇", "접시", "숟가락", "포크", "칼", "냄비", "병"]
            .map { word($0, sentence: "\($0).") }
        let questions = session(album, drill: .boss)

        #expect(questions.count == PracticeDrill.boss.questionCount)
        #expect(questions.filter { $0.quizKind == .build }.isEmpty,
                "a one-word sentence has nothing to arrange")
    }
}
