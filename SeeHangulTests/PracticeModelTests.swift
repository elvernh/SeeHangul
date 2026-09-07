//
//  PracticeModelTests.swift
//  SeeHangulTests
//

import Testing
@testable import SeeHangul

@MainActor
struct PracticeModelTests {

    private func word(_ hangul: String) -> Word {
        Word(hangul: hangul,
             romanization: "ro",
             gloss: "gloss",
             room: .kitchen,
             topikLevel: 1,
             sentence: .init(korean: "\(hangul)이 있어요.", english: "There is one."))
    }

    private var choiceQuestion: QuizQuestion {
        QuizQuestion(answer: word("컵"),
                     prompt: "Name this one.",
                     kind: .choice(options: [word("컵"), word("책"), word("문"), word("창문")]))
    }

    private var buildQuestion: QuizQuestion {
        QuizQuestion(answer: word("컵"),
                     prompt: "Put the sentence together.",
                     kind: .build(tokens: ["컵이", "있어요."], bank: ["있어요.", "컵이", "빵을"]))
    }

    @Test func anEmptyAlbumProducesAnEmptySession() {
        #expect(PracticeModel(album: []).isEmpty)
    }

    @Test func theFirstTapLocksTheAnswer() {
        let model = PracticeModel(questions: [choiceQuestion])
        model.pick(word("책"))
        model.pick(word("컵"))

        #expect(model.picked?.hangul == "책")
        #expect(model.wasCorrect == false)
        #expect(model.isAnswered)
    }

    @Test func pickingTheAnswerIsCorrect() {
        let model = PracticeModel(questions: [choiceQuestion])
        model.pick(word("컵"))

        #expect(model.wasCorrect)
        #expect(model.correctCount == 1)
        #expect(model.answers == [QuizAnswer(word: word("컵"), wasCorrect: true)])
    }

    @Test func aWrongChoiceNamesTheAnswerInTheFeedback() {
        let model = PracticeModel(questions: [choiceQuestion])
        model.pick(word("책"))

        #expect(model.feedbackTitle == "아니에요 — 컵")
        #expect(model.feedbackSubtitle == "Back in tomorrow's review pile")
    }

    @Test func aCorrectAnswerCelebratesInKorean() {
        let model = PracticeModel(questions: [choiceQuestion])
        model.pick(word("컵"))

        #expect(model.feedbackTitle == "맞아요!")
        #expect(model.feedbackSubtitle == "+10 XP")
    }

    @Test func aWrittenWordIsScoredByHandwritingMatch() {
        let write = QuizQuestion(answer: word("컵"), prompt: "Write it in Hangul.", kind: .write)
        let model = PracticeModel(questions: [write])

        model.submitWriting(reading: "컵 ")
        #expect(model.isAnswered)
        #expect(model.wasCorrect)
        #expect(model.answers == [QuizAnswer(word: word("컵"), wasCorrect: true, kindKey: "write")])
    }

    @Test func aMisreadWrittenWordIsWrongAndNamesTheAnswer() {
        let write = QuizQuestion(answer: word("컵"), prompt: "Write it in Hangul.", kind: .write)
        let model = PracticeModel(questions: [write])

        model.submitWriting(reading: "밥")
        #expect(model.isAnswered)
        #expect(model.wasCorrect == false)
        #expect(model.feedbackTitle == "아니에요 — 컵")
    }

    @Test func aMatchedWritingGuideOverridesAnOCRMiss() {
        let write = QuizQuestion(answer: word("컵"), prompt: "Write it in Hangul.", kind: .write)
        let model = PracticeModel(questions: [write])

        model.submitWriting(reading: "", matchedGuide: true)
        #expect(model.isAnswered)
        #expect(model.wasCorrect)
        #expect(model.hearts == PracticeModel.maxHearts)
    }

    @Test func aTracedWordIsScoredByHandwritingMatch() {
        let trace = QuizQuestion(answer: word("컵"), prompt: "Trace it in Hangul.", kind: .trace)
        let model = PracticeModel(questions: [trace])

        model.submitTrace(reading: "컵 ")
        #expect(model.isAnswered)
        #expect(model.wasCorrect)
        #expect(model.answers == [QuizAnswer(word: word("컵"), wasCorrect: true, kindKey: "trace")])
    }

    @Test func aMistracedWordIsWrongAndCostsAHeart() {
        let trace = QuizQuestion(answer: word("컵"), prompt: "Trace it in Hangul.", kind: .trace)
        let model = PracticeModel(questions: [trace])

        model.submitTrace(reading: "밥")
        #expect(model.isAnswered)
        #expect(model.wasCorrect == false)
        #expect(model.feedbackTitle == "아니에요 — 컵")
        #expect(model.hearts == PracticeModel.maxHearts - 1)
    }

    @Test func aSpelledBlockIsScoredByHandwritingMatch() {
        let spell = QuizQuestion(answer: word("컵"),
                                 prompt: "Spell it, letter by letter.",
                                 kind: .spell(block: "컵", letters: ["ㅋ", "ㅓ", "ㅂ"]))
        let model = PracticeModel(questions: [spell])

        model.submitSpell(reading: "컵 ")
        #expect(model.isAnswered)
        #expect(model.wasCorrect)
        #expect(model.answers == [QuizAnswer(word: word("컵"), wasCorrect: true, kindKey: "spell")])
    }

    @Test func aMisspelledBlockIsWrongAndNamesTheBlock() {
        let spell = QuizQuestion(answer: word("컵"),
                                 prompt: "Spell it, letter by letter.",
                                 kind: .spell(block: "컵", letters: ["ㅋ", "ㅓ", "ㅂ"]))
        let model = PracticeModel(questions: [spell])

        model.submitSpell(reading: "밥")
        #expect(model.isAnswered)
        #expect(model.wasCorrect == false)
        #expect(model.feedbackTitle == "아니에요 — 컵")
    }

    @Test func checkOnlyUnlocksWhenEverySlotIsFull() {
        let model = PracticeModel(questions: [buildQuestion])
        #expect(model.canCheck == false)

        model.place(at: 0)
        #expect(model.canCheck == false)

        model.place(at: 0)
        #expect(model.canCheck)
    }

    @Test func aPlacedTileGoesBackToTheBank() {
        let model = PracticeModel(questions: [buildQuestion])
        model.place(at: 1)          // "컵이"
        #expect(model.placed == ["컵이"])
        #expect(model.bank.count == 2)

        model.removePlaced(at: 0)
        #expect(model.placed.isEmpty)
        #expect(model.bank.count == 3)
    }

    @Test func theRightOrderPassesTheCheck() {
        let model = PracticeModel(questions: [buildQuestion])
        model.place(at: 1)          // "컵이"
        model.place(at: 0)          // "있어요."
        model.check()

        #expect(model.wasCorrect)
        #expect(model.isAnswered)
    }

    @Test func theWrongOrderShowsTheWholeSentence() {
        let model = PracticeModel(questions: [buildQuestion])
        model.place(at: 0)          // "있어요."
        model.place(at: 0)          // "컵이"
        model.check()

        #expect(model.wasCorrect == false)
        #expect(model.feedbackTitle == "아니에요 — 컵이 있어요.")
    }

    @Test func advancingRunsOutOfQuestionsAndFinishes() {
        let model = PracticeModel(questions: [choiceQuestion, buildQuestion])
        #expect(model.counterLabel == "1/2")

        model.pick(word("컵"))
        model.advance()
        #expect(model.counterLabel == "2/2")
        #expect(model.isFinished == false)

        model.place(at: 1)
        model.place(at: 0)
        model.check()
        model.advance()

        #expect(model.isFinished)
        #expect(model.result.correct == 2)
        #expect(model.result.total == 2)
        #expect(model.result.sticker == nil)
    }
}
