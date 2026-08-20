# Practice quiz, profile & stats, and real reward sessions — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build screen 7 (Practice quiz, including Duolingo-style sentence building), screen 9 (Profile & stats), and rewire screen 8 so it is fed by a real finished session instead of `SessionResult.demo`.

**Architecture:** Question generation is a pure function in `Model/Quiz.swift` over the learner's saved words, with the random number generator injected so tests are deterministic. `State/PracticeModel.swift` is an `@Observable` that owns one session's transient state (index, locked pick, placed tokens, running answers). `AppState` stays the only thing that persists: XP, mastery, quiz accuracy counters and acknowledged stickers all move in one `finish(_:answers:)` call.

**Tech Stack:** SwiftUI, `@Observable` (Observation), Swift Testing for unit tests, XCUITest for UI tests, JSON-on-disk persistence via `ScanStore`.

**Spec:** `docs/superpowers/specs/2026-08-20-practice-profile-rewards-design.md`

## Global Constraints

- Work on branch `feature/practice-and-profile`, cut from `feature/album-and-word-detail`. Create it before Task 1: `git checkout -b feature/practice-and-profile`.
- Deployment target is iOS 26.5. Build and test with `-destination 'platform=iOS Simulator,name=iPhone 17 Pro'`.
- **Never edit `SeeHangul.xcodeproj/project.pbxproj`.** `SeeHangul/`, `SeeHangulTests/` and `SeeHangulUITests/` are file-system-synchronized groups: putting a file in the right directory is all that is needed.
- File placement: full screens in `SeeHangul/Screens/`, reusable views in `SeeHangul/Components/`, pure logic and data types in `SeeHangul/Model/`, observable state in `SeeHangul/State/`, colour and font helpers in `SeeHangul/DesignSystem/Theme.swift`.
- Never hardcode `.system(...)` fonts in a view. Use `AppFont.display(_:)`, `AppFont.ui(_:_:)` and `AppFont.hangul(_:)`. Every Korean string uses `AppFont.hangul`.
- Colour tokens come from the asset catalog via `Color.bg`, `Color.ink`, `Color.brand`, `Color.sage`, `Color.sage300`, `Color.sage700`, `Color.sage800`, `Color.accent200`, `Color.accent700`, `Color.neutral100`, `Color.neutral300`, `Color.neutral400`. Colorset names carry no underscores.
- Commit format: `type: short imperative description`, lowercase type, imperative mood. Allowed types: `feat`, `fix`, `docs`, `refactor`, `test`, `style`, `chore`. Every commit ends with:
  ```
  Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01KsQ2n2RctEacZipfg9KhWG
  ```
- Test commands:
  ```sh
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test \
    -project SeeHangul.xcodeproj -scheme SeeHangul \
    -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
    -only-testing:SeeHangulTests/QuizTests
  ```
  **Read the `Test case '...' passed` lines, not the `** TEST SUCCEEDED **` summary.** A run can print success while never having run.
- Exact copy from the handoff, character for character:
  - Correct feedback title `맞아요!`, subtitle `+10 XP · you scanned this one yourself`
  - Wrong feedback subtitle `Back in tomorrow's review pile`
  - Wrong feedback title `아니에요 — ` followed by the answer (the dash is an em dash, U+2014)
  - Build prompt `Put the sentence together.`
  - Choice prompts `Which one did you scan?`, `Name this one.`, `From your <Room> set.`
  - Reward copy is already implemented in `RewardView` — do not touch it.

---

### Task 1: Persist quiz counters and acknowledged stickers

**Files:**
- Modify: `SeeHangul/State/ScanStore.swift` (the `Snapshot` struct)
- Modify: `SeeHangul/State/AppState.swift`
- Test: `SeeHangulTests/AppStateQuizTests.swift` (create)

**Interfaces:**
- Consumes: `AlbumSummary.wordsPerSticker` (existing, `= 5`), `SessionResult.Sticker` (existing).
- Produces: `ScanStore.Snapshot.answered: Int`, `.correctAnswers: Int`, `.acknowledgedStickers: [String]`; `AppState.answered`, `AppState.correctAnswers`, `AppState.acknowledgedStickers`, `AppState.quizAccuracy: Double?`, `AppState.pendingSticker: SessionResult.Sticker?`.

- [ ] **Step 1: Write the failing tests**

Create `SeeHangulTests/AppStateQuizTests.swift`:

```swift
//
//  AppStateQuizTests.swift
//  SeeHangulTests
//

import Foundation
import Testing
@testable import SeeHangul

@MainActor
struct AppStateQuizTests {

    /// Each test gets its own defaults suite and its own store directory, so
    /// nothing leaks between runs.
    private func makeState() -> AppState {
        let defaults = UserDefaults(suiteName: "AppStateQuizTests-\(UUID().uuidString)")!
        return AppState(defaults: defaults, store: ScanStore(), resettingStore: true)
    }

    private func word(_ hangul: String, room: Word.Room) -> Word {
        Word(hangul: hangul,
             romanization: "ro",
             gloss: "gloss",
             room: room,
             topikLevel: 1,
             sentence: .init(korean: "\(hangul)이 있어요.", english: "There is a thing."))
    }

    @Test func accuracyIsUnknownUntilSomethingIsAnswered() {
        #expect(makeState().quizAccuracy == nil)
    }

    @Test func aRoomShortOfFiveWordsOffersNoSticker() {
        let state = makeState()
        for index in 0..<4 {
            state.save(word("컵\(index)", room: .kitchen), photo: nil)
        }
        #expect(state.pendingSticker == nil)
    }

    @Test func aFullRoomOffersItsSticker() {
        let state = makeState()
        for index in 0..<5 {
            state.save(word("컵\(index)", room: .kitchen), photo: nil)
        }
        let sticker = state.pendingSticker
        #expect(sticker?.room == "Kitchen")
        #expect(sticker?.collected == 5)
        #expect(sticker?.total == 5)
        // The oldest saved word in the room carries the glyph.
        #expect(sticker?.glyph == "컵")
    }

    @Test func aSnapshotWrittenBeforeQuizTrackingStillLoads() throws {
        // The shape ScanStore wrote before this change: no quiz fields at all.
        let legacy = """
        {"words":[],"xp":40,"todayCount":2,"streakDays":12,"bestStreak":19,
         "day":"2001-01-01T00:00:00Z"}
        """
        let data = Data(legacy.utf8)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let snapshot = try decoder.decode(ScanStore.Snapshot.self, from: data)

        #expect(snapshot.xp == 40)
        #expect(snapshot.answered == 0)
        #expect(snapshot.correctAnswers == 0)
        #expect(snapshot.acknowledgedStickers.isEmpty)
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run:
```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test \
  -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:SeeHangulTests/AppStateQuizTests
```
Expected: compile failure — `value of type 'AppState' has no member 'quizAccuracy'`.

- [ ] **Step 3: Add the snapshot fields with tolerant decoding**

In `SeeHangul/State/ScanStore.swift`, replace the `Snapshot` struct with:

```swift
    struct Snapshot: Codable {
        var words: [Word] = []
        var xp: Int = 0
        var todayCount: Int = 0
        var streakDays: Int = 12
        var bestStreak: Int = 19
        var day: Date = .distantPast
        /// Quiz questions answered, ever — the profile's accuracy denominator.
        var answered: Int = 0
        var correctAnswers: Int = 0
        /// `Word.Room` raw values whose sticker the learner has already been shown.
        var acknowledgedStickers: [String] = []

        var isToday: Bool {
            Calendar.current.isDateInToday(day)
        }

        init(words: [Word] = [],
             xp: Int = 0,
             todayCount: Int = 0,
             streakDays: Int = 12,
             bestStreak: Int = 19,
             day: Date = .distantPast,
             answered: Int = 0,
             correctAnswers: Int = 0,
             acknowledgedStickers: [String] = []) {
            self.words = words
            self.xp = xp
            self.todayCount = todayCount
            self.streakDays = streakDays
            self.bestStreak = bestStreak
            self.day = day
            self.answered = answered
            self.correctAnswers = correctAnswers
            self.acknowledgedStickers = acknowledgedStickers
        }

        /// Hand-written so an `album.json` saved before quiz tracking existed
        /// still loads. Synthesised decoding would fail on the missing keys and
        /// empty the learner's album on upgrade.
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            words = try container.decodeIfPresent([Word].self, forKey: .words) ?? []
            xp = try container.decodeIfPresent(Int.self, forKey: .xp) ?? 0
            todayCount = try container.decodeIfPresent(Int.self, forKey: .todayCount) ?? 0
            streakDays = try container.decodeIfPresent(Int.self, forKey: .streakDays) ?? 12
            bestStreak = try container.decodeIfPresent(Int.self, forKey: .bestStreak) ?? 19
            day = try container.decodeIfPresent(Date.self, forKey: .day) ?? .distantPast
            answered = try container.decodeIfPresent(Int.self, forKey: .answered) ?? 0
            correctAnswers = try container.decodeIfPresent(Int.self, forKey: .correctAnswers) ?? 0
            acknowledgedStickers = try container.decodeIfPresent([String].self, forKey: .acknowledgedStickers) ?? []
        }
    }
```

The legacy fixture in the test encodes `day` as an ISO-8601 string, so the test decoder sets `.iso8601`. `ScanStore` itself uses a plain `JSONDecoder()`; leave that as it is — it reads what it wrote.

- [ ] **Step 4: Add the AppState members**

In `SeeHangul/State/AppState.swift`, add these stored properties next to `xp`:

```swift
    /// Quiz questions answered, ever. The profile reports the ratio.
    private(set) var answered: Int = 0
    private(set) var correctAnswers: Int = 0
    /// `Word.Room` raw values whose sticker has already been celebrated.
    private(set) var acknowledgedStickers: [String] = []
```

Read them in `init` beside the existing snapshot reads:

```swift
        self.answered = snapshot.answered
        self.correctAnswers = snapshot.correctAnswers
        self.acknowledgedStickers = snapshot.acknowledgedStickers
```

Write them in `persist()`:

```swift
    private func persist() {
        store.save(.init(words: savedWords,
                         xp: xp,
                         todayCount: todayCount,
                         streakDays: streakDays,
                         bestStreak: bestStreak,
                         day: Calendar.current.startOfDay(for: .now),
                         answered: answered,
                         correctAnswers: correctAnswers,
                         acknowledgedStickers: acknowledgedStickers))
    }
```

Add the two derived values below `level`:

```swift
    /// `nil` until the learner has answered something — the profile shows "—".
    var quizAccuracy: Double? {
        guard answered > 0 else { return nil }
        return Double(correctAnswers) / Double(answered)
    }

    /// The first room the learner has filled but never been congratulated for.
    /// A room fills at scan time; the reward screen is where it is handed over.
    var pendingSticker: SessionResult.Sticker? {
        for room in Word.Room.allCases {
            let words = savedWords.filter { $0.room == room }
            guard words.count >= AlbumSummary.wordsPerSticker,
                  !acknowledgedStickers.contains(room.rawValue) else { continue }
            // `savedWords` is newest first, so the oldest is last.
            let glyph = words.last.map { String($0.hangul.prefix(1)) } ?? "한"
            return SessionResult.Sticker(glyph: glyph,
                                         room: room.rawValue,
                                         collected: words.count,
                                         total: AlbumSummary.wordsPerSticker)
        }
        return nil
    }
```

- [ ] **Step 5: Run the tests to verify they pass**

Run the Step 2 command. Expected: 4 `Test case 'AppStateQuizTests/...' passed` lines.

- [ ] **Step 6: Commit**

```bash
git add SeeHangul/State/ScanStore.swift SeeHangul/State/AppState.swift SeeHangulTests/AppStateQuizTests.swift
git commit -m "$(cat <<'EOF'
feat: persist quiz counters and acknowledged stickers

Snapshot decoding is hand-written so an album.json written before quiz
tracking existed still loads instead of emptying the album.

Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01KsQ2n2RctEacZipfg9KhWG
EOF
)"
```

---

### Task 2: Quiz generation

**Files:**
- Create: `SeeHangul/Model/Quiz.swift`
- Test: `SeeHangulTests/QuizTests.swift` (create)

**Interfaces:**
- Consumes: `Word`, `Word.Room.label`, `WordCatalog.allWords` (existing).
- Produces:
  - `struct QuizAnswer: Equatable { var word: Word; var wasCorrect: Bool }`
  - `struct QuizQuestion: Identifiable` with `answer: Word`, `prompt: String`, `kind: QuizQuestion.Kind`, `id: String`, and helpers `options: [Word]`, `tokens: [String]`, `bank: [String]`, `isBuild: Bool`
  - `enum QuizQuestion.Kind { case choice(options: [Word]); case build(tokens: [String], bank: [String]) }`
  - `Quiz.questionsPerSession = 3`, `Quiz.choiceCount = 4`, `Quiz.bankDistractors = 2`
  - `Quiz.session(from:catalog:using:) -> [QuizQuestion]`
  - `Quiz.tokens(of:) -> [String]`
  - `Quiz.isCorrect(_:for:) -> Bool`

- [ ] **Step 1: Write the failing tests**

Create `SeeHangulTests/QuizTests.swift`:

```swift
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

    private func session(_ album: [Word], seed: UInt64 = 42) -> [QuizQuestion] {
        var generator = SeededGenerator(seed: seed)
        return Quiz.session(from: album, using: &generator)
    }

    // MARK: - Session shape

    @Test func anEmptyAlbumHasNoSession() {
        #expect(session([]).isEmpty)
    }

    @Test func aSingleWordMakesASingleChoiceQuestion() {
        let questions = session([word("컵")])
        #expect(questions.count == 1)
        #expect(questions[0].isBuild == false)
    }

    @Test func aTwoWordAlbumEndsOnTheBuildQuestion() {
        let questions = session([word("컵"), word("책")])
        #expect(questions.count == 2)
        #expect(questions[0].isBuild == false)
        #expect(questions[1].isBuild == true)
    }

    @Test func aFullSessionIsChoiceChoiceBuild() {
        let questions = session([word("컵"), word("책"), word("문"), word("창문")])
        #expect(questions.count == 3)
        #expect(questions.map(\.isBuild) == [false, false, true])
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
        #expect(session(album, seed: 7).map(\.id) == session(album, seed: 7).map(\.id))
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

    @Test func aScannedPhotoAsksWhichOneYouScanned() {
        let questions = session([word("컵", photoRef: "a.jpg")])
        #expect(questions[0].prompt == "Which one did you scan?")
    }

    // MARK: - Build questions

    @Test func tokensSplitOnWhitespaceAndKeepPunctuation() {
        #expect(Quiz.tokens(of: "의자에 앉으세요.") == ["의자에", "앉으세요."])
    }

    @Test func theBuildQuestionAsksForTheSentence() {
        let questions = session([word("컵"), word("책")])
        #expect(questions[1].prompt == "Put the sentence together.")
    }

    @Test func theBankHoldsEveryCorrectTokenPlusTwoExtras() {
        let questions = session([word("컵"), word("책")])
        let build = questions[1]
        for token in build.tokens {
            #expect(build.bank.contains(token))
        }
        #expect(build.bank.count == build.tokens.count + Quiz.bankDistractors)
    }

    @Test func theRightTokensInTheRightOrderAreCorrect() {
        let questions = session([word("컵"), word("책")])
        let build = questions[1]
        #expect(Quiz.isCorrect(build.tokens, for: build))
    }

    @Test func theRightTokensInTheWrongOrderAreWrong() {
        let questions = session([word("컵"), word("책")])
        let build = questions[1]
        #expect(Quiz.isCorrect(build.tokens.reversed(), for: build) == false)
    }

    @Test func aWordWithAOneTokenSentenceFallsBackToAChoice() {
        let album = [word("컵", sentence: "컵."), word("책", sentence: "책.")]
        #expect(session(album).allSatisfy { $0.isBuild == false })
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run:
```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test \
  -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:SeeHangulTests/QuizTests
```
Expected: compile failure — `cannot find 'Quiz' in scope`.

- [ ] **Step 3: Write the implementation**

Create `SeeHangul/Model/Quiz.swift`:

```swift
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
    static let questionsPerSession = 3
    static let choiceCount = 4
    static let bankDistractors = 2

    /// Three questions at most, one per word, least-known first. The last one
    /// asks the learner to build the sentence — unless the session is a single
    /// question, or no sentence can be split into more than one token.
    static func session(from album: [Word],
                        catalog: [Word] = WordCatalog.allWords,
                        using generator: inout some RandomNumberGenerator) -> [QuizQuestion] {
        guard !album.isEmpty else { return [] }

        let subjects = subjects(in: album, count: min(questionsPerSession, album.count), using: &generator)
        var questions: [QuizQuestion] = []

        for (index, word) in subjects.enumerated() {
            let isLast = index == subjects.count - 1 && subjects.count > 1
            if isLast,
               let build = buildQuestion(for: word, album: album, catalog: catalog, using: &generator) {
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
```

- [ ] **Step 4: Run the tests to verify they pass**

Run the Step 2 command. Expected: 18 `Test case 'QuizTests/...' passed` lines, no failures.

- [ ] **Step 5: Commit**

```bash
git add SeeHangul/Model/Quiz.swift SeeHangulTests/QuizTests.swift
git commit -m "$(cat <<'EOF'
feat: generate practice sessions from scanned words

Two choice questions and one sentence build, least-known words first,
distractors padded from the catalog when the album is thin. The random
source is injected so a session is reproducible in a test.

Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01KsQ2n2RctEacZipfg9KhWG
EOF
)"
```

---

### Task 3: Apply a finished session to AppState

**Files:**
- Modify: `SeeHangul/Model/Word.swift` (add `maxMastery`)
- Modify: `SeeHangul/Components/MasteryDots.swift` (use `Word.maxMastery`)
- Modify: `SeeHangul/State/AppState.swift` (`finish(_:)` → `finish(_:answers:)`)
- Test: `SeeHangulTests/AppStateQuizTests.swift` (extend)

**Interfaces:**
- Consumes: `QuizAnswer` (Task 2), `AppState.pendingSticker` (Task 1).
- Produces: `Word.maxMastery = 3`; `AppState.finish(_ session: SessionResult, answers: [QuizAnswer])`. The old single-argument `finish(_:)` is gone — its only caller is updated in Task 8.

- [ ] **Step 1: Write the failing tests**

Append these to the `AppStateQuizTests` struct in `SeeHangulTests/AppStateQuizTests.swift`:

```swift
    // MARK: - Finishing a session

    @Test func aCorrectAnswerRaisesMasteryAndAWrongOneLowersIt() {
        let state = makeState()
        state.save(word("컵", room: .kitchen), photo: nil)
        state.save(word("책", room: .desk), photo: nil)

        let saved = state.savedWords
        let cup = saved.first { $0.hangul == "컵" }!
        let book = saved.first { $0.hangul == "책" }!

        state.finish(SessionResult(correct: 1, total: 2, sticker: nil),
                     answers: [QuizAnswer(word: cup, wasCorrect: true),
                               QuizAnswer(word: book, wasCorrect: false)])

        #expect(state.savedWords.first { $0.hangul == "컵" }?.masteryLevel == 1)
        // Already at zero, so a miss cannot push it below.
        #expect(state.savedWords.first { $0.hangul == "책" }?.masteryLevel == 0)
    }

    @Test func masteryStopsAtThree() {
        let state = makeState()
        state.save(word("컵", room: .kitchen), photo: nil)
        let cup = state.savedWords[0]

        for _ in 0..<5 {
            state.finish(SessionResult(correct: 1, total: 1, sticker: nil),
                         answers: [QuizAnswer(word: cup, wasCorrect: true)])
        }
        #expect(state.savedWords[0].masteryLevel == Word.maxMastery)
    }

    @Test func answeringMovesTheAccuracyCounters() {
        let state = makeState()
        state.save(word("컵", room: .kitchen), photo: nil)
        let cup = state.savedWords[0]

        state.finish(SessionResult(correct: 1, total: 2, sticker: nil),
                     answers: [QuizAnswer(word: cup, wasCorrect: true),
                               QuizAnswer(word: cup, wasCorrect: false)])

        #expect(state.answered == 2)
        #expect(state.correctAnswers == 1)
        #expect(state.quizAccuracy == 0.5)
    }

    @Test func aSessionWithNothingRightStillCountsItsAnswers() {
        let state = makeState()
        state.save(word("컵", room: .kitchen), photo: nil)
        let cup = state.savedWords[0]
        let xpBefore = state.xp

        state.finish(SessionResult(correct: 0, total: 1, sticker: nil),
                     answers: [QuizAnswer(word: cup, wasCorrect: false)])

        #expect(state.answered == 1)
        #expect(state.xp == xpBefore)
    }

    @Test func aStickerIsSurfacedOnceAndNeverAgain() {
        let state = makeState()
        for index in 0..<5 {
            state.save(word("컵\(index)", room: .kitchen), photo: nil)
        }
        let sticker = state.pendingSticker
        #expect(sticker != nil)

        state.finish(SessionResult(correct: 1, total: 1, sticker: sticker), answers: [])

        #expect(state.pendingSticker == nil)
    }
```

- [ ] **Step 2: Run the tests to verify they fail**

Run:
```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test \
  -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:SeeHangulTests/AppStateQuizTests
```
Expected: compile failure — `incorrect argument label in call (have '_:answers:', expected '_:')`.

- [ ] **Step 3: Add the mastery ceiling**

In `SeeHangul/Model/Word.swift`, inside `struct Word`, above `var id`:

```swift
    /// The album row draws three dots, and the quiz cannot push past them.
    static let maxMastery = 3
```

In `SeeHangul/Components/MasteryDots.swift`, replace the `ForEach` line and the accessibility label so the constant is the only place the number lives:

```swift
            ForEach(1...Word.maxMastery, id: \.self) { step in
```
```swift
        .accessibilityLabel("Mastery \(min(level, Word.maxMastery)) of \(Word.maxMastery)")
```

- [ ] **Step 4: Replace `finish(_:)`**

In `SeeHangul/State/AppState.swift`, replace the whole `finish(_:)` method with:

```swift
    /// End of a practice session: XP lands in one go, per the prototype's
    /// scoring, and every answer moves the word it was about. A session with
    /// nothing right still counts its answers — accuracy is not optional.
    func finish(_ session: SessionResult, answers: [QuizAnswer]) {
        for answer in answers {
            guard let index = savedWords.firstIndex(where: { $0.hangul == answer.word.hangul }) else { continue }
            let moved = savedWords[index].masteryLevel + (answer.wasCorrect ? 1 : -1)
            savedWords[index].masteryLevel = min(Word.maxMastery, max(0, moved))
        }

        answered += answers.count
        correctAnswers += answers.filter(\.wasCorrect).count
        xp += session.xpEarned

        if let sticker = session.sticker, !acknowledgedStickers.contains(sticker.room) {
            acknowledgedStickers.append(sticker.room)
        }

        persist()
    }
```

`SessionResult.Sticker.room` holds the `Word.Room` raw value, which is also its label — `pendingSticker` builds it from `room.rawValue`, so the acknowledgement matches.

- [ ] **Step 5: Run the tests to verify they pass**

Run the Step 2 command. Expected: 9 `Test case 'AppStateQuizTests/...' passed` lines.

Note: the app target does not compile yet — `RootView` still calls `finish(_:)`. That is Task 8. If the executor wants a green build before then, apply Task 8 Step 3's `RootView` edit early; otherwise run only the unit test target as above.

- [ ] **Step 6: Commit**

```bash
git add SeeHangul/Model/Word.swift SeeHangul/Components/MasteryDots.swift SeeHangul/State/AppState.swift SeeHangulTests/AppStateQuizTests.swift
git commit -m "$(cat <<'EOF'
feat: apply a finished session to mastery, accuracy and stickers

finish(_:answers:) moves each answered word by one, clamped to 0-3,
counts every answer towards quiz accuracy, and marks a surfaced sticker
acknowledged so it is only ever celebrated once.

Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01KsQ2n2RctEacZipfg9KhWG
EOF
)"
```

---

### Task 4: The session state machine

**Files:**
- Create: `SeeHangul/State/PracticeModel.swift`
- Test: `SeeHangulTests/PracticeModelTests.swift` (create)

**Interfaces:**
- Consumes: `Quiz`, `QuizQuestion`, `QuizAnswer` (Task 2), `SessionResult` (existing).
- Produces: `PracticeModel` with `init(album:)`, `init(questions:)`, `current`, `isEmpty`, `isFinished`, `counterLabel`, `progress`, `bank`, `placed`, `canCheck`, `isAnswered`, `wasCorrect`, `picked`, `answers`, `correctCount`, `feedbackTitle`, `feedbackSubtitle`, `result`, `pick(_:)`, `place(at:)`, `removePlaced(at:)`, `check()`, `advance()`.

- [ ] **Step 1: Write the failing tests**

Create `SeeHangulTests/PracticeModelTests.swift`:

```swift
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
        #expect(model.feedbackSubtitle == "+10 XP · you scanned this one yourself")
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
```

- [ ] **Step 2: Run the tests to verify they fail**

Run:
```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test \
  -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:SeeHangulTests/PracticeModelTests
```
Expected: compile failure — `cannot find 'PracticeModel' in scope`.

- [ ] **Step 3: Write the implementation**

Create `SeeHangul/State/PracticeModel.swift`:

```swift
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

    init(album: [Word]) {
        var generator = SystemRandomNumberGenerator()
        questions = Quiz.session(from: album, using: &generator)
        bank = questions.first?.bank ?? []
    }

    /// Previews and tests hand the questions in directly.
    init(questions: [QuizQuestion]) {
        self.questions = questions
        bank = questions.first?.bank ?? []
    }

    // MARK: - Reading the session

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
        answers.append(QuizAnswer(word: current.answer, wasCorrect: word.hangul == current.answer.hangul))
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
        answers.append(QuizAnswer(word: current.answer, wasCorrect: Quiz.isCorrect(placed, for: current)))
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
```

- [ ] **Step 4: Run the tests to verify they pass**

Run the Step 2 command. Expected: 11 `Test case 'PracticeModelTests/...' passed` lines.

- [ ] **Step 5: Commit**

```bash
git add SeeHangul/State/PracticeModel.swift SeeHangulTests/PracticeModelTests.swift
git commit -m "$(cat <<'EOF'
feat: drive one practice session

The first tap locks a choice, Check locks a built sentence, and the
answers accumulate for AppState to apply when the session ends.

Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01KsQ2n2RctEacZipfg9KhWG
EOF
)"
```

---

### Task 5: Share the goal row and the designed switch

**Files:**
- Create: `SeeHangul/Components/GoalOptionRow.swift`
- Create: `SeeHangul/Components/DesignSwitch.swift`
- Modify: `SeeHangul/Screens/OnboardingGoalView.swift` (delete the two private types, use the shared ones)

**Interfaces:**
- Consumes: `AppState.dailyGoalOptions` (existing).
- Produces: `GoalOptionRow(goal:isSelected:select:)` and `DesignSwitch(isOn:label:)`. Profile (Task 9) uses both.

This is a straight move: `OnboardingGoalView` currently owns `GoalRow` and `NudgeSwitch` privately, and Profile needs the same two controls. A view used by more than one screen belongs in `Components/`.

- [ ] **Step 1: Create the shared goal row**

Create `SeeHangul/Components/GoalOptionRow.swift` with the body of the existing private `GoalRow`, renamed and made internal:

```swift
//
//  GoalOptionRow.swift
//  SeeHangul
//
//  One of the three daily-goal rows. Selection is the whole row, not just the
//  dot. Onboarding 3 and Profile both offer the same choice.
//

import SwiftUI

struct GoalOptionRow: View {
    let goal: Int
    let isSelected: Bool
    let select: () -> Void

    private var subtitle: String {
        switch goal {
        case 3: "A minute. Good for busy weeks."
        case 8: "Serious. Expect to hunt for them."
        default: "The default. About two minutes."
        }
    }

    private var tint: Color { isSelected ? .accent700 : .ink }

    var body: some View {
        Button(action: select) {
            HStack(spacing: 14) {
                Circle()
                    .strokeBorder(tint, lineWidth: 2.75)
                    .background(Circle().fill(isSelected ? tint : .clear))
                    .frame(width: 22, height: 22)

                VStack(alignment: .leading, spacing: 5) {
                    Text("\(goal) objects a day")
                        .font(AppFont.ui(15, .bold))
                    Text(subtitle)
                        .font(AppFont.ui(12.5))
                        .opacity(0.62)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundStyle(tint)
            .padding(.horizontal, 18)
            .padding(.vertical, 17)
            .background(isSelected ? Color.accent200 : Color.neutral100,
                        in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.brand, lineWidth: isSelected ? 2.75 : 0)
            }
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.15), value: isSelected)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

#Preview {
    VStack(spacing: 10) {
        GoalOptionRow(goal: 3, isSelected: false, select: {})
        GoalOptionRow(goal: 5, isSelected: true, select: {})
    }
    .padding()
    .background(Color.bg)
}
```

- [ ] **Step 2: Create the shared switch**

Create `SeeHangul/Components/DesignSwitch.swift` with the body of the existing private `NudgeSwitch`, plus a label so callers name it:

```swift
//
//  DesignSwitch.swift
//  SeeHangul
//
//  52×30 capsule track with a 24pt `bg` knob — the designed switch, since
//  `Toggle` cannot carry these two colours.
//

import SwiftUI

struct DesignSwitch: View {
    @Binding var isOn: Bool
    var label: String

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            Capsule()
                .fill(isOn ? Color.sage : Color.ink.opacity(0.14))
                .frame(width: 52, height: 30)
                .overlay(alignment: isOn ? .trailing : .leading) {
                    Circle()
                        .fill(Color.bg)
                        .frame(width: 24, height: 24)
                        .padding(3)
                }
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.2), value: isOn)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
    }
}

#Preview {
    @Previewable @State var on = true
    return DesignSwitch(isOn: $on, label: "Evening nudge")
        .padding()
        .background(Color.bg)
}
```

- [ ] **Step 3: Point onboarding at the shared views**

In `SeeHangul/Screens/OnboardingGoalView.swift`:

1. Replace `GoalRow(goal:` with `GoalOptionRow(goal:` in the `ForEach`.
2. Replace `NudgeSwitch(isOn: isOn)` with `DesignSwitch(isOn: isOn, label: "Evening nudge")`.
3. Delete the two private structs `GoalRow` and `NudgeSwitch` at the bottom of the file, keeping `#Preview`.

- [ ] **Step 4: Verify the existing onboarding tests still pass**

Run:
```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test \
  -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:SeeHangulUITests/OnboardingFlowUITests
```
Expected: `Test case 'OnboardingFlowUITests.testWalkingTheThreeScreensReachesHome()' passed`. This only compiles once Task 8's `RootView` change lands, so if the app target still references `finish(_:)`, do Task 8 Step 3 first or run this check at the end of Task 8.

- [ ] **Step 5: Commit**

```bash
git add SeeHangul/Components/GoalOptionRow.swift SeeHangul/Components/DesignSwitch.swift SeeHangul/Screens/OnboardingGoalView.swift
git commit -m "$(cat <<'EOF'
refactor: share the goal row and the designed switch

Profile offers the same daily goal and the same toggles as onboarding 3,
so both controls move to Components rather than being copied.

Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01KsQ2n2RctEacZipfg9KhWG
EOF
)"
```

---

### Task 6: Practice screen — choice questions, feedback, empty state

**Files:**
- Create: `SeeHangul/Screens/PracticeView.swift`
- Test: none of its own yet; Task 8 drives it end to end.

**Interfaces:**
- Consumes: `PracticeModel` (Task 4), `AppState` (environment), `StripePattern`, `Mascot`, `PrimaryCapsuleButtonStyle` (existing).
- Produces: `PracticeView(onClose:onFinish:onScan:)` where `onFinish: (SessionResult, [QuizAnswer]) -> Void`.

- [ ] **Step 1: Write the screen**

Create `SeeHangul/Screens/PracticeView.swift`:

```swift
//
//  PracticeView.swift
//  SeeHangul
//
//  Screen 7 — three questions drawn only from words the learner scanned. A
//  focused flow: no tab bar, one close control, and the session is discarded
//  if it is left early.
//

import SwiftUI

struct PracticeView: View {
    @Environment(AppState.self) private var album

    var onClose: () -> Void = {}
    var onFinish: (SessionResult, [QuizAnswer]) -> Void = { _, _ in }
    var onScan: () -> Void = {}

    @State private var model: PracticeModel?

    var body: some View {
        Group {
            if let model, !model.isEmpty {
                session(model)
            } else {
                emptyState
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.bg.ignoresSafeArea())
        .onAppear {
            if model == nil { model = PracticeModel(album: album.savedWords) }
        }
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 0) {
            HStack {
                closeButton
                Spacer()
            }
            .padding(.horizontal, 22)
            .safeAreaPadding(.top, 20)

            Spacer()

            Mascot(expression: .curious, loop: .breathe, size: 140)

            Text("Nothing to practise yet")
                .font(AppFont.display(26))
                .foregroundStyle(Color.ink)
                .padding(.top, 22)

            Text("Scan something first — the quiz only asks about words you found yourself.")
                .font(AppFont.ui(14))
                .lineSpacing(5)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.ink.opacity(0.55))
                .frame(maxWidth: 280)
                .padding(.top, 10)

            Button(action: onScan) {
                Text("Scan an object")
                    .font(AppFont.ui(15, .bold))
                    .foregroundStyle(Color.neutral100)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            }
            .buttonStyle(PrimaryCapsuleButtonStyle())
            .padding(.horizontal, 24)
            .padding(.top, 26)

            Spacer()
            Spacer()
        }
    }

    // MARK: - A running session

    private func session(_ model: PracticeModel) -> some View {
        VStack(spacing: 0) {
            header(model)

            if let question = model.current {
                Text(question.prompt)
                    .font(AppFont.display(26))
                    .lineSpacing(5)
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.top, 26)

                if question.isBuild {
                    BuildQuestionBody(model: model, question: question)
                } else {
                    choiceBody(model, question: question)
                }
            }
        }
        .overlay(alignment: .bottom) {
            if model.isAnswered {
                feedbackPanel(model)
                    .transition(.move(edge: .bottom))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.9), value: model.isAnswered)
    }

    private func header(_ model: PracticeModel) -> some View {
        HStack(spacing: 14) {
            closeButton

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.ink.opacity(0.1))
                    Capsule()
                        .fill(Color.sage)
                        .frame(width: proxy.size.width * model.progress)
                }
            }
            .frame(height: 12)
            .animation(.easeOut(duration: 0.3), value: model.progress)

            Text(model.counterLabel)
                .font(AppFont.ui(13, .bold))
                .foregroundStyle(Color.sage)
        }
        .padding(.horizontal, 22)
        .safeAreaPadding(.top, 20)
    }

    private var closeButton: some View {
        Button(action: onClose) {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.ink)
                .frame(width: 34, height: 34)
                .background(Color.ink.opacity(0.07), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Leave the quiz")
    }

    // MARK: - Choice question

    private func choiceBody(_ model: PracticeModel, question: QuizQuestion) -> some View {
        VStack(spacing: 0) {
            photo(for: question.answer)
                .frame(height: 184)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .padding(.horizontal, 24)
                .padding(.top, 18)

            Spacer(minLength: 12)

            VStack(spacing: 10) {
                ForEach(question.options) { option in
                    choiceRow(model, question: question, option: option)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 14)
        }
    }

    private func photo(for word: Word) -> some View {
        Group {
            if let capture = album.photo(for: word) {
                Image(uiImage: capture)
                    .resizable()
                    .scaledToFill()
            } else {
                StripePattern(colors: [.neutral300, .neutral400], stripeWidth: 9)
            }
        }
        .saturation(0.8)
    }

    private func choiceRow(_ model: PracticeModel, question: QuizQuestion, option: Word) -> some View {
        let isAnswer = option.hangul == question.answer.hangul
        let isPicked = model.picked?.hangul == option.hangul
        let answered = model.isAnswered

        let background: Color = {
            guard answered else { return .neutral100 }
            if isAnswer { return .sage }
            if isPicked { return .brand }
            return Color.neutral100.opacity(0.5)
        }()

        let foreground: Color = {
            guard answered else { return .ink }
            if isAnswer || isPicked { return .bg }
            return Color.ink.opacity(0.4)
        }()

        return Button {
            model.pick(option)
        } label: {
            HStack(spacing: 8) {
                Text(option.hangul)
                    .font(AppFont.hangul(22))
                if album.romanizationEnabled {
                    Text(option.romanization)
                        .font(AppFont.ui(12, .semibold))
                        .opacity(0.6)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(answered)
        .animation(.easeOut(duration: 0.2), value: answered)
        .accessibilityIdentifier("quiz.choice")
    }

    // MARK: - Feedback

    private func feedbackPanel(_ model: PracticeModel) -> some View {
        let correct = model.wasCorrect

        return VStack(alignment: .leading, spacing: 0) {
            Text(model.feedbackTitle)
                .font(AppFont.hangul(22))
                .foregroundStyle(correct ? Color.sage800 : Color.accent700)

            Text(model.feedbackSubtitle)
                .font(AppFont.ui(13))
                .foregroundStyle((correct ? Color.sage800 : Color.accent700).opacity(0.72))
                .padding(.top, 5)

            Button {
                advance(model)
            } label: {
                Text("Continue")
                    .font(AppFont.ui(14, .bold))
                    .foregroundStyle(Color.bg)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.plain)
            .background(Color.ink, in: Capsule())
            .padding(.top, 14)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30, style: .continuous)
                .fill(correct ? Color.sage300 : Color.accent200)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func advance(_ model: PracticeModel) {
        model.advance()
        if model.isFinished {
            onFinish(model.result, model.answers)
        }
    }
}

#Preview("Empty") {
    PracticeView()
        .environment(AppState())
}
```

`BuildQuestionBody` does not exist yet — Task 7 adds it. Until then this file does not compile; that is expected, and Task 7 is the next commit.

- [ ] **Step 2: Commit alongside Task 7**

Do not commit yet. The screen is only whole once the build question exists. Move straight to Task 7 and commit both together.

---

### Task 7: Practice screen — the sentence builder

**Files:**
- Create: `SeeHangul/Components/BuildQuestionBody.swift`
- Test: none of its own; Task 8 drives it.

**Interfaces:**
- Consumes: `PracticeModel` (Task 4), `QuizQuestion` (Task 2).
- Produces: `BuildQuestionBody(model:question:)`, used by `PracticeView`.

- [ ] **Step 1: Write the sentence builder**

Create `SeeHangul/Components/BuildQuestionBody.swift`:

```swift
//
//  BuildQuestionBody.swift
//  SeeHangul
//
//  The sentence-building question: tap tiles out of the bank into the answer
//  line, in order. The tile treatment is the handoff's `2c` alternative —
//  filled slots on `neutral-100` with an `accent` border, empty ones dashed.
//

import SwiftUI

struct BuildQuestionBody: View {
    let model: PracticeModel
    let question: QuizQuestion

    private var emptySlots: Int { max(0, question.tokens.count - model.placed.count) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(question.answer.sentence.english)
                .font(AppFont.ui(14))
                .lineSpacing(5)
                .foregroundStyle(Color.ink.opacity(0.55))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 10)

            answerLine
                .padding(.top, 22)

            Spacer(minLength: 16)

            bankRow

            checkButton
                .padding(.top, 16)
                .padding(.bottom, 14)
        }
        .padding(.horizontal, 24)
    }

    // MARK: - The answer line

    private var answerLine: some View {
        FlowRow(spacing: 10) {
            ForEach(Array(model.placed.enumerated()), id: \.offset) { index, token in
                Button {
                    model.removePlaced(at: index)
                } label: {
                    tile(token)
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Color.brand, lineWidth: 2.75)
                        }
                }
                .buttonStyle(.plain)
                .disabled(model.isAnswered)
                .accessibilityLabel("\(token), placed")
            }

            ForEach(0..<emptySlots, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.ink.opacity(0.22),
                                  style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                    .frame(width: 74, height: 46)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - The bank

    private var bankRow: some View {
        FlowRow(spacing: 10) {
            ForEach(Array(model.bank.enumerated()), id: \.offset) { index, token in
                Button {
                    model.place(at: index)
                } label: {
                    tile(token)
                }
                .buttonStyle(.plain)
                .disabled(model.isAnswered)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func tile(_ token: String) -> some View {
        Text(token)
            .font(AppFont.hangul(19))
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Check

    private var checkButton: some View {
        Button {
            model.check()
        } label: {
            Text("Check")
                .font(AppFont.ui(15, .bold))
                .foregroundStyle(Color.neutral100)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
        }
        .buttonStyle(PrimaryCapsuleButtonStyle())
        .disabled(!model.canCheck)
        .opacity(model.canCheck ? 1 : 0.45)
    }
}

/// Wraps its children onto as many lines as they need. `Layout` rather than a
/// `LazyVGrid`, because tiles are as wide as their word.
struct FlowRow: Layout {
    var spacing: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let rows = layout(subviews: subviews, width: width)
        let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: width == .infinity ? rows.map(\.width).max() ?? 0 : width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in layout(subviews: subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func layout(subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = []
        var row = Row()

        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let projected = row.width == 0 ? size.width : row.width + spacing + size.width

            if projected > width, !row.indices.isEmpty {
                rows.append(row)
                row = Row()
                row.indices = [index]
                row.width = size.width
                row.height = size.height
            } else {
                row.indices.append(index)
                row.width = projected
                row.height = max(row.height, size.height)
            }
        }
        if !row.indices.isEmpty { rows.append(row) }
        return rows
    }
}

#Preview {
    let question = QuizQuestion(
        answer: WordCatalog.demoWords[0],
        prompt: "Put the sentence together.",
        kind: .build(tokens: ["의자에", "앉으세요."], bank: ["앉으세요.", "의자에", "빵을"]))

    return BuildQuestionBody(model: PracticeModel(questions: [question]), question: question)
        .background(Color.bg)
}
```

- [ ] **Step 2: Build the app to verify both screens compile**

Run:
```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild build \
  -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' 2>&1 | grep -E "error:|BUILD"
```
Expected: `** BUILD SUCCEEDED **`, unless `RootView` still calls the old `finish(_:)` — in which case apply Task 8 Step 3 first.

- [ ] **Step 3: Commit both screens**

```bash
git add SeeHangul/Screens/PracticeView.swift SeeHangul/Components/BuildQuestionBody.swift
git commit -m "$(cat <<'EOF'
feat: build the practice quiz screen

Choice questions lock on the first tap and colour the rows the way the
handoff does; the sentence question hands the learner a word bank and a
Check that only unlocks once every slot is full.

Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01KsQ2n2RctEacZipfg9KhWG
EOF
)"
```

---

### Task 8: Feed the reward screen a real session

**Files:**
- Modify: `SeeHangul/Screens/MainTabView.swift`
- Modify: `SeeHangul/RootView.swift`
- Modify: `SeeHangul/Model/SessionResult.swift` (delete `demo`)
- Modify: `SeeHangul/Screens/ComingSoonView.swift` (drop the unused action, or leave it — see Step 4)
- Modify: `SeeHangulUITests/RewardFlowUITests.swift`
- Test: `SeeHangulUITests/PracticeFlowUITests.swift` (create)

**Interfaces:**
- Consumes: `PracticeView` (Tasks 6–7), `PracticeModel.result`, `AppState.finish(_:answers:)`, `AppState.pendingSticker`.
- Produces: `MainTabView` owning the reward presentation; `RootView` no longer holds reward state.

- [ ] **Step 1: Write the failing UI tests**

Create `SeeHangulUITests/PracticeFlowUITests.swift`:

```swift
//
//  PracticeFlowUITests.swift
//  SeeHangulUITests
//
//  Screen 7 into screen 8 — a session drawn from a scanned word, answered to
//  the end, handing the reward screen a real result.
//

import XCTest

final class PracticeFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAnEmptyAlbumHasNothingToPractise() throws {
        let app = launch()
        app.buttons["Practice"].tap()

        XCTAssertTrue(app.staticTexts["Nothing to practise yet"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Scan an object"].exists)
    }

    func testAnsweringASessionReachesTheReward() throws {
        let app = launch()
        scanOneObject(in: app)

        app.buttons["Practice"].tap()

        // One saved word means one choice question, and 의자 is the answer.
        let answer = app.buttons.containing(NSPredicate(format: "label CONTAINS '의자'")).firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: 8), "The quiz should offer the scanned word")
        answer.tap()

        XCTAssertTrue(app.staticTexts["맞아요!"].waitForExistence(timeout: 4))
        app.buttons["Continue"].tap()

        XCTAssertTrue(app.staticTexts["잘했어요!"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["Clean sweep"].exists)

        app.buttons["See your album"].tap()
        XCTAssertTrue(app.staticTexts["Your album"].waitForExistence(timeout: 6),
                      "The reward should hand the learner to the album")
    }

    func testAWrongAnswerShowsTheMissPanel() throws {
        let app = launch()
        scanOneObject(in: app)

        app.buttons["Practice"].tap()

        // Choice rows carry the identifier; any row that is not the scanned
        // word is a miss. The distractors come from the catalog, so which one
        // it is cannot be predicted — only that it is not 의자.
        let rows = app.buttons.matching(identifier: "quiz.choice")
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 8))

        var wrong: XCUIElement?
        for index in 0..<rows.count where wrong == nil {
            let row = rows.element(boundBy: index)
            if !row.label.contains("의자") { wrong = row }
        }
        XCTAssertNotNil(wrong, "A four-row question always has a wrong answer")
        wrong?.tap()

        XCTAssertTrue(app.staticTexts["Back in tomorrow's review pile"].waitForExistence(timeout: 4))
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum"]
        app.launch()
        return app
    }

    /// Puts one word in the album the only way the app allows: a completed hold.
    private func scanOneObject(in app: XCUIApplication) {
        app.buttons["Scan"].tap()

        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }

        let shutter = app.otherElements["Shutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 15))
        shutter.press(forDuration: 1.2)

        let save = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save to album'")).firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 8))
        save.tap()

        app.buttons["Back"].tap()
        XCTAssertTrue(app.buttons["Practice"].waitForExistence(timeout: 8))
    }
}
```

- [ ] **Step 2: Run them to verify they fail**

Run:
```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test \
  -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:SeeHangulUITests/PracticeFlowUITests
```
Expected: failure — the Practice tab still shows "Quizzes built only from words you scanned yourself. Not built yet."

- [ ] **Step 3: Move the reward presentation into MainTabView**

Replace `SeeHangul/Screens/MainTabView.swift` with:

```swift
//
//  MainTabView.swift
//  SeeHangul
//
//  The signed-in shell: one screen at a time under the tab bar. Scan is not a
//  tab — it raises the camera over whatever is showing.
//

import SwiftUI

struct MainTabView: View {
    @Environment(AppState.self) private var album

    var onOpenCamera: () -> Void = {}

    @State private var selection: AppTab = .home
    /// The album's push stack lives here so the tab bar can step aside for the
    /// word-detail screen, which the handoff lists as a bar-free flow.
    @State private var albumPath: [Word] = []
    @State private var reward: RewardSession?

    /// Practice and Word detail are focused flows: they carry their own exit.
    private var showsTabBar: Bool { albumPath.isEmpty && selection != .practice }

    var body: some View {
        Group {
            switch selection {
            case .home:
                HomeView()
            case .album:
                AlbumView(path: $albumPath, onPractice: openPractice)
            case .practice:
                PracticeView(onClose: { selection = .home },
                             onFinish: finish,
                             onScan: onOpenCamera)
                .id(reward == nil)
            case .me:
                ProfileView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.bg.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if showsTabBar {
                TabBar(selection: $selection, onScan: onOpenCamera)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: showsTabBar)
        .fullScreenCover(item: $reward) { session in
            RewardView(result: session.result,
                       onSeeAlbum: {
                           reward = nil
                           selection = .album
                       },
                       onScanAgain: {
                           reward = nil
                           selection = .home
                           onOpenCamera()
                       })
            .onAppear { album.finish(session.result, answers: session.answers) }
        }
    }

    /// "Practice this word" leaves the detail screen behind and lands on the
    /// Practice tab — one door per action, per the turn-4 navigation pass.
    private func openPractice() {
        albumPath.removeAll()
        selection = .practice
    }

    /// The session is over: attach whatever sticker the learner has earned but
    /// not yet been shown, and raise the reward.
    private func finish(_ result: SessionResult, answers: [QuizAnswer]) {
        var earned = result
        earned.sticker = album.pendingSticker
        reward = RewardSession(result: earned, answers: answers)
    }

    /// One finished session, waiting to be celebrated.
    private struct RewardSession: Identifiable {
        let id = UUID()
        var result: SessionResult
        var answers: [QuizAnswer]
    }
}

#Preview {
    MainTabView()
        .environment(AppState())
        .environment(AccountModel())
}
```

`.id(reward == nil)` forces a fresh `PracticeView` — and so a fresh session — after a reward is dismissed, rather than leaving the finished one on screen.

- [ ] **Step 4: Strip the demo path out of RootView**

In `SeeHangul/RootView.swift`:

1. Delete `@State private var reward: SessionResult?`.
2. Change the `MainTabView` call to `MainTabView(onOpenCamera: { isScanning = true })`.
3. Delete the whole `.fullScreenCover(item: $reward) { ... }` block.

In `SeeHangul/Model/SessionResult.swift`, delete `static let demo` and its doc comment.

`ComingSoonView` is now used by nothing. Delete `SeeHangul/Screens/ComingSoonView.swift` — the Me tab gets its real screen in Task 9, and until then `MainTabView` references `ProfileView`, so do Task 9 before running the full suite. If you need a green build between the two tasks, temporarily point `case .me` at `HomeView()` and restore it in Task 9.

- [ ] **Step 5: Rewrite the reward UI test**

Replace the two test bodies in `SeeHangulUITests/RewardFlowUITests.swift` — they currently tap "Finish a practice session", which no longer exists — with a real run through the quiz:

```swift
    func testFinishingASessionShowsTheReward() throws {
        let app = launch()
        scanOneObject(in: app)
        answerTheSession(in: app)

        XCTAssertTrue(app.staticTexts["잘했어요!"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["Clean sweep"].exists)

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "reward-clean-sweep"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testSeeYourAlbumDismissesTheReward() throws {
        let app = launch()
        scanOneObject(in: app)
        answerTheSession(in: app)

        XCTAssertTrue(app.buttons["See your album"].waitForExistence(timeout: 6))
        app.buttons["See your album"].tap()

        XCTAssertTrue(app.staticTexts["Your album"].waitForExistence(timeout: 6))
    }

    /// Scans 의자, then answers the single question it produces.
    private func answerTheSession(in app: XCUIApplication) {
        app.buttons["Practice"].tap()

        let answer = app.buttons.containing(NSPredicate(format: "label CONTAINS '의자'")).firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: 8))
        answer.tap()
        app.buttons["Continue"].tap()
    }
```

Copy the `scanOneObject(in:)` helper from `PracticeFlowUITests` into this file as well — the two suites run independently and a shared helper file is not worth a new target member.

- [ ] **Step 6: Run both UI suites to verify they pass**

Run:
```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test \
  -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:SeeHangulUITests/PracticeFlowUITests \
  -only-testing:SeeHangulUITests/RewardFlowUITests
```
Expected: 5 `Test case ... passed` lines. This requires Task 9's `ProfileView` to exist; if it does not yet, use the temporary `case .me: HomeView()` from Step 4.

- [ ] **Step 7: Commit**

```bash
git add SeeHangul/Screens/MainTabView.swift SeeHangul/RootView.swift SeeHangul/Model/SessionResult.swift SeeHangulUITests/PracticeFlowUITests.swift SeeHangulUITests/RewardFlowUITests.swift
git rm SeeHangul/Screens/ComingSoonView.swift
git commit -m "$(cat <<'EOF'
feat: feed the reward screen a real practice session

The tab shell owns the reward now, so "See your album" can land on the
Album tab. SessionResult.demo and the placeholder that raised it are
gone.

Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01KsQ2n2RctEacZipfg9KhWG
EOF
)"
```

---

### Task 9: Profile & stats

**Files:**
- Modify: `SeeHangul/State/AccountModel.swift` (add `joinedAt`)
- Create: `SeeHangul/Screens/ProfileView.swift`
- Test: `SeeHangulTests/AccountModelTests.swift` (extend), `SeeHangulUITests/ProfileUITests.swift` (create)

**Interfaces:**
- Consumes: `AppState` (streak, savedWords, xp, level, quizAccuracy, dailyGoal, romanizationEnabled, eveningNudgeEnabled), `AlbumSummary.rooms(in:)`, `AlbumSummary.wordsPerSticker`, `GoalOptionRow`, `DesignSwitch` (Task 5), `FlowRow` (Task 7, declared in `Components/BuildQuestionBody.swift`), `AccountModel.signOut()` (existing).
- Produces: `AccountModel.joinedAt: Date`; `ProfileView()`.

- [ ] **Step 1: Write the failing test for the join date**

Append to `SeeHangulTests/AccountModelTests.swift`, inside the existing struct:

```swift
    @Test func registeringStampsTheJoinDate() {
        let defaults = UserDefaults(suiteName: "AccountModelTests-\(UUID().uuidString)")!
        let account = AccountModel(defaults: defaults)

        account.register(name: "Mira", email: "mira@example.com")

        #expect(Calendar.current.isDateInToday(account.joinedAt))
    }

    @Test func anAccountThatPredatesTheJoinDateGetsOneAnyway() {
        let defaults = UserDefaults(suiteName: "AccountModelTests-\(UUID().uuidString)")!
        // An install from before joinedAt existed: signed in, nothing stamped.
        defaults.set(true, forKey: "account.isSignedIn")

        let account = AccountModel(defaults: defaults)

        #expect(account.joinedAt <= Date.now)
    }
```

If the file does not already `import Foundation`, add it.

- [ ] **Step 2: Run to verify it fails**

Run:
```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test \
  -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:SeeHangulTests/AccountModelTests
```
Expected: compile failure — `value of type 'AccountModel' has no member 'joinedAt'`.

- [ ] **Step 3: Add the join date**

In `SeeHangul/State/AccountModel.swift`:

Add the property beside `providerUserID`:

```swift
    /// When this device first met the learner. Profile reads it as "learning
    /// since June"; an install that predates it is stamped on first launch.
    private(set) var joinedAt: Date = .now
```

In the `private enum Key` at the bottom of the file, add the constant and list it
in `all` so `resettingAccount` clears it too:

```swift
    private enum Key {
        static var all: [String] { [name, email, signedIn, onboarded, provider, providerUserID, joinedAt] }

        static let name = "account.displayName"
        static let email = "account.email"
        static let signedIn = "account.isSignedIn"
        static let onboarded = "account.hasCompletedOnboarding"
        static let provider = "account.provider"
        static let providerUserID = "account.providerUserID"
        static let joinedAt = "account.joinedAt"
    }
```

At the end of `init`, after the other reads:

```swift
        if let stored = defaults.object(forKey: Key.joinedAt) as? Date {
            joinedAt = stored
        } else {
            joinedAt = .now
            defaults.set(joinedAt, forKey: Key.joinedAt)
        }
```

Do the same stamp inside `register(name:email:)` and `signIn(email:)` is unnecessary — `init` already guarantees a value. Leave both methods alone.

- [ ] **Step 4: Run to verify it passes**

Run the Step 2 command. Expected: every `AccountModelTests` case passes, including the two new ones.

- [ ] **Step 5: Write the profile screen**

Create `SeeHangul/Screens/ProfileView.swift`:

```swift
//
//  ProfileView.swift
//  SeeHangul
//
//  Screen 9 — what the learner has built up, and the three settings that
//  follow them around the app.
//

import SwiftUI

struct ProfileView: View {
    @Environment(AppState.self) private var album
    @Environment(AccountModel.self) private var account

    var body: some View {
        @Bindable var album = album

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header

                statGrid
                    .padding(.top, 22)

                section("Stickers") { stickerRow }

                section("Settings") { settings($album) }

                Spacer().frame(height: 30)
            }
            .padding(.horizontal, 24)
        }
        .scrollIndicators(.hidden)
        .safeAreaPadding(.top, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.bg.ignoresSafeArea())
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 16) {
            StripePattern(colors: [.neutral300, .neutral400], stripeWidth: 8)
                .frame(width: 76, height: 76)
                .clipShape(Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 6) {
                Text(account.displayName.isEmpty ? "Learner" : account.displayName)
                    .font(AppFont.display(26))
                    .foregroundStyle(Color.ink)

                Text("Level \(album.level) · learning since \(joinedMonth)")
                    .font(AppFont.ui(13, .medium))
                    .foregroundStyle(Color.ink.opacity(0.52))
            }
        }
    }

    private var joinedMonth: String {
        account.joinedAt.formatted(.dateTime.month(.wide))
    }

    // MARK: - Stats

    private var statGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                  spacing: 12) {
            statCard(value: "\(album.streakDays)",
                     label: "day streak · best \(album.bestStreak)",
                     background: .neutral100,
                     valueColor: .ink,
                     labelColor: Color.ink.opacity(0.5))

            statCard(value: "\(album.savedWords.count)",
                     label: "objects named",
                     background: .neutral100,
                     valueColor: .ink,
                     labelColor: Color.ink.opacity(0.5))

            statCard(value: "\(album.xp)",
                     label: "XP · \(xpToNextLevel) to level \(album.level + 1)",
                     background: .sage,
                     valueColor: .bg,
                     labelColor: Color.bg.opacity(0.78))

            statCard(value: accuracyLabel,
                     label: "quiz accuracy",
                     background: .neutral100,
                     valueColor: .ink,
                     labelColor: Color.ink.opacity(0.5))
        }
    }

    private var xpToNextLevel: Int { album.level * 100 - album.xp }

    private var accuracyLabel: String {
        guard let accuracy = album.quizAccuracy else { return "—" }
        return "\(Int((accuracy * 100).rounded()))%"
    }

    private func statCard(value: String,
                          label: String,
                          background: Color,
                          valueColor: Color,
                          labelColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(value)
                .font(AppFont.display(30))
                .foregroundStyle(valueColor)
            Text(label)
                .font(AppFont.ui(11, .semibold))
                .lineSpacing(3)
                .foregroundStyle(labelColor)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(background, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: - Stickers

    /// One circle per room the learner has filled, then a dashed slot counting
    /// the rooms still open.
    private var stickerRow: some View {
        let earned = AlbumSummary.rooms(in: album.savedWords).filter { room in
            album.savedWords.filter { $0.room == room }.count >= AlbumSummary.wordsPerSticker
        }
        let grounds: [Color] = [.brand, .sage, .ink, .accent200]
        let remaining = Word.Room.allCases.count - earned.count

        return FlowRow(spacing: 10) {
            ForEach(Array(earned.enumerated()), id: \.offset) { index, room in
                let ground = grounds[index % grounds.count]
                Text(glyph(for: room))
                    .font(AppFont.hangul(26))
                    .foregroundStyle(ground == .accent200 ? Color.accent700 : Color.neutral100)
                    .frame(width: 62, height: 62)
                    .background(ground, in: Circle())
                    .accessibilityLabel("\(room.label) sticker")
            }

            if remaining > 0 {
                Text("\(remaining) left")
                    .font(AppFont.ui(11, .semibold))
                    .foregroundStyle(Color.ink.opacity(0.35))
                    .frame(width: 62, height: 62)
                    .background {
                        Circle().strokeBorder(Color.ink.opacity(0.2),
                                              style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                    }
            }
        }
    }

    private func glyph(for room: Word.Room) -> String {
        let words = album.savedWords.filter { $0.room == room }
        return words.last.map { String($0.hangul.prefix(1)) } ?? "한"
    }

    // MARK: - Settings

    private func settings(_ album: Bindable<AppState>) -> some View {
        VStack(spacing: 10) {
            settingRow(title: "Show romanization",
                       subtitle: "Turn it off once Hangul feels comfortable") {
                DesignSwitch(isOn: album.romanizationEnabled, label: "Show romanization")
            }

            settingRow(title: "Evening nudge",
                       subtitle: "One reminder at 8pm if you haven’t scanned") {
                DesignSwitch(isOn: album.eveningNudgeEnabled, label: "Evening nudge")
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Daily goal")
                    .font(AppFont.ui(14, .bold))
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(AppState.dailyGoalOptions, id: \.self) { goal in
                    GoalOptionRow(goal: goal,
                                  isSelected: album.wrappedValue.dailyGoal == goal,
                                  select: { album.wrappedValue.dailyGoal = goal })
                }
            }

            Button {
                account.signOut()
            } label: {
                Text("Sign out")
                    .font(AppFont.ui(14, .bold))
                    .foregroundStyle(Color.accent700)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private func settingRow<Control: View>(title: String,
                                           subtitle: String,
                                           @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(AppFont.ui(14, .bold))
                    .foregroundStyle(Color.ink)
                Text(subtitle)
                    .font(AppFont.ui(12))
                    .lineSpacing(3)
                    .foregroundStyle(Color.ink.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            control()
        }
        .padding(18)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    // MARK: - Sections

    private func section<Content: View>(_ title: String,
                                        @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(AppFont.display(20))
                .foregroundStyle(Color.ink)

            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 26)
    }
}

#Preview {
    ProfileView()
        .environment(AppState())
        .environment(AccountModel(start: .home))
}
```

If `case .me` was temporarily pointed at `HomeView()` in Task 8, restore it to `ProfileView()` now.

- [ ] **Step 6: Write the profile UI test**

Create `SeeHangulUITests/ProfileUITests.swift`:

```swift
//
//  ProfileUITests.swift
//  SeeHangulUITests
//
//  Screen 9 — the profile reads the album's real numbers, and its romanization
//  switch is the same setting the camera pill writes.
//

import XCTest

final class ProfileUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAFreshProfileReportsAnEmptyAlbum() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum"]
        app.launch()

        app.buttons["Me"].tap()

        XCTAssertTrue(app.staticTexts["objects named"].waitForExistence(timeout: 8)
                      || app.descendants(matching: .any)
                          .matching(NSPredicate(format: "label CONTAINS 'objects named'"))
                          .firstMatch.exists,
                      "The stat grid should be on screen")
        XCTAssertTrue(app.descendants(matching: .any)
                        .matching(NSPredicate(format: "label CONTAINS 'quiz accuracy'"))
                        .firstMatch.exists)

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "profile"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testTurningRomanizationOffHidesItInTheAlbum() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum"]
        app.launch()

        // One word in the album to read the setting against.
        app.buttons["Scan"].tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        if springboard.buttons["Allow"].waitForExistence(timeout: 3) {
            springboard.buttons["Allow"].tap()
        }
        let shutter = app.otherElements["Shutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 15))
        shutter.press(forDuration: 1.2)
        let save = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save to album'")).firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 8))
        save.tap()
        app.buttons["Back"].tap()

        app.buttons["Album"].tap()
        XCTAssertTrue(app.staticTexts["ui-ja"].waitForExistence(timeout: 8),
                      "Romanization starts on")

        app.buttons["Me"].tap()
        app.switches["Show romanization"].tap()

        app.buttons["Album"].tap()
        XCTAssertFalse(app.staticTexts["ui-ja"].exists,
                       "Turning the setting off should hide the romanization line")
    }
}
```

- [ ] **Step 7: Run the profile tests**

Run:
```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test \
  -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:SeeHangulUITests/ProfileUITests \
  -only-testing:SeeHangulTests/AccountModelTests
```
Expected: both UI cases and every `AccountModelTests` case pass. If `app.switches["Show romanization"]` is not found, the `DesignSwitch` accessibility traits are missing — check `.accessibilityAddTraits(.isToggle)` is on the button.

- [ ] **Step 8: Commit**

```bash
git add SeeHangul/State/AccountModel.swift SeeHangul/Screens/ProfileView.swift SeeHangulTests/AccountModelTests.swift SeeHangulUITests/ProfileUITests.swift
git commit -m "$(cat <<'EOF'
feat: build the profile and stats screen

Real streak, album, XP and quiz-accuracy numbers, a sticker row built
from filled rooms, and the settings that were previously unreachable:
romanization, daily goal, evening nudge and sign out.

Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01KsQ2n2RctEacZipfg9KhWG
EOF
)"
```

---

### Task 10: Full suite and documentation

**Files:**
- Modify: `docs/ROADMAP.md`
- Modify: `docs/ARCHITECTURE.md`
- Modify: `docs/TESTING.md`

- [ ] **Step 1: Run the whole suite**

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test \
  -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' 2>&1 \
  | grep -E "Test case|error:|TEST (SUCCEEDED|FAILED)"
```
Expected: every case line reads `passed`, and there are far more than the 64 the docs currently claim. Count them:
```sh
RB=$(ls -td ~/Library/Developer/Xcode/DerivedData/SeeHangul-*/Logs/Test/*.xcresult | head -1)
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun xcresulttool get test-results summary --path "$RB" \
  | python3 -c "import json,sys; d=json.load(sys.stdin); print(d['totalTestCount'], d['passedTests'], d['failedTests'])"
```
Use the real number in Step 2. Do not guess it.

- [ ] **Step 2: Update the roadmap**

In `docs/ROADMAP.md`:

1. Change the intro sentence to read `All thirteen exist, plus the tab bar shell.`
2. Set the three rows:
   - `| 7 | Practice quiz | done | `Screens/PracticeView.swift` |`
   - `| 8 | Results / XP reward | done | `Screens/RewardView.swift` |`
   - `| 9 | Profile & stats | done | `Screens/ProfileView.swift` |`
3. Delete the paragraph beginning `Screen 8 is built but not yet fed:` — it is no longer true.
4. Replace the whole `## Suggested order` section with:

```markdown
## What is left

Every designed screen is built. What remains is depth, not surface:

1. **Spaced repetition.** Mastery moves, but nothing schedules a word for a
   given day. "Back in tomorrow's review pile" is still only copy.
2. **Streak rollover.** `streakDays` and `bestStreak` are seeded at 12 / 19 and
   never advance. `ScanStore` needs real day handling.
3. **Vocabulary breadth.** `WordCatalog` is hand-curated, so recognition is only
   as wide as its alias lists.
4. **Real object photography** for every striped placeholder.
```

5. In `## Outstanding beyond screens`, delete the `Mastery dots ... nothing writes yet` bullet — the quiz writes it now — and leave the rest.

- [ ] **Step 3: Update the architecture doc**

In `docs/ARCHITECTURE.md`:

1. Replace the paragraph starting `Until Practice (screen 7) exists,` with:

```markdown
A finished session is owned by `MainTabView`: `PracticeView` hands it a
`SessionResult` and the session's `[QuizAnswer]`, the shell attaches
`AppState.pendingSticker`, raises `RewardView`, and calls
`AppState.finish(_:answers:)` on appear. Leaving a session early discards it —
no XP, no mastery writes.
```

2. Add after the `AlbumSummary` paragraph:

```markdown
**`Quiz`** (`Model/`) builds a session from the learner's saved words: two choice
questions and one sentence build, least-known words first, distractors padded
from `WordCatalog` when the album is thin. The random source is injected, so a
session is reproducible in a test. `State/PracticeModel.swift` owns one session's
transient state — the locked pick, the tokens on the answer line, the answers so
far — and nothing else in the app knows a quiz is running.
```

3. Update the `SessionResult` paragraph: replace the last sentence with `AppState.finish(_:answers:)` applies the XP in one go at the end of the session, moves each answered word's mastery by one, and counts every answer towards the profile's accuracy.`

- [ ] **Step 4: Update the testing doc**

In `docs/TESTING.md`, add these rows to the table:

```markdown
| `SeeHangulTests` | `QuizTests.swift` | session shape, answer selection, catalog padding, tokenization, word bank, grading |
| `SeeHangulTests` | `PracticeModelTests.swift` | first tap locks, Check gating, feedback copy, session result |
| `SeeHangulTests` | `AppStateQuizTests.swift` | mastery clamping, accuracy counters, sticker acknowledgement, legacy snapshot decoding |
| `SeeHangulUITests` | `PracticeFlowUITests.swift` | empty-album state, a session answered to the reward, the miss panel |
| `SeeHangulUITests` | `ProfileUITests.swift` | the stat grid reads real numbers, romanization toggle reaches the album |
```

Update the sentence `a full run currently prints 64 of them.` with the count from Step 1.

- [ ] **Step 5: Commit**

```bash
git add docs/ROADMAP.md docs/ARCHITECTURE.md docs/TESTING.md
git commit -m "$(cat <<'EOF'
docs: record the practice quiz, profile and real reward sessions

All thirteen designed screens now exist; what is left is depth —
spaced repetition, streak rollover, vocabulary breadth, photography.

Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01KsQ2n2RctEacZipfg9KhWG
EOF
)"
```
