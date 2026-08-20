# Practice quiz, profile & stats, and real reward sessions

Date: 2026-08-20
Screens: 7 (Practice quiz), 9 (Profile & stats), 8 (Results / XP reward — rewiring only)

## Goal

Close the loop the app has been missing. Scanning already fills the album; nothing
yet reads from it. This adds the quiz that tests scanned words, the profile that
reports what the learner has built up, and replaces `SessionResult.demo` with a
result a real session produced.

## Decisions taken

| Question | Decision |
| --- | --- |
| Thin album | Answers always come from the album; distractors pad from `WordCatalog`. Session length is `min(3, savedWords.count)`. An empty album shows a "scan first" state instead of a quiz. |
| Mastery | +1 on a correct answer, −1 on a wrong one, clamped to 0–3. |
| Stickers | A room earns one at 5 saved words (scan time). The next finished session surfaces the first unacknowledged one and marks it acknowledged. |
| Session shape | Three questions: choice, choice, build. A shorter session (a one- or two-word album) drops questions from the front, so a two-question session is choice + build and a one-question session is a single choice. |
| Word bank | The sentence's tokens plus exactly 2 distractor tokens from another saved word's sentence. |
| Grading a build | Exact token order. |
| Profile settings | Romanization, daily goal, evening nudge, sign out. |

## Architecture

Pure generation in `Model/`, transient session state in `State/`, persistence on
`AppState` — the split the repo already uses for `GoogleOAuth`/`SignInModel` and
`Hangul`/`ScanFlowModel`.

```
WordCatalog ─┐
             ├─► Quiz.session(from:) ─► [QuizQuestion] ─► PracticeModel ─► SessionResult
AppState.savedWords ─┘                                          │                │
                                                                ▼                ▼
                                                        PracticeView      AppState.finish(_:)
                                                                            │
                                                          ┌─────────────────┼──────────────────┐
                                                          ▼                 ▼                  ▼
                                                    XP + accuracy    mastery writes     sticker ack
```

### `Model/Quiz.swift`

```swift
struct QuizQuestion: Identifiable {
    var answer: Word
    var prompt: String
    var kind: Kind

    var id: String { answer.hangul + prompt }

    enum Kind {
        /// Four words, shuffled, the answer among them.
        case choice(options: [Word])
        /// `tokens` is the correct order; `bank` is what the learner taps from.
        case build(tokens: [String], bank: [String])
    }
}

enum Quiz {
    static let questionsPerSession = 3
    static let choiceCount = 4
    static let bankDistractors = 2

    static func session(from album: [Word],
                        catalog: [Word] = WordCatalog.allWords,
                        using generator: inout some RandomNumberGenerator) -> [QuizQuestion]

    static func tokens(of sentence: String) -> [String]
    static func isCorrect(_ placed: [String], for question: QuizQuestion) -> Bool
}
```

Rules:

- Answers are sampled from `album`, preferring low `masteryLevel`; ties broken by
  the injected generator. No word is asked twice in one session.
- Choice distractors come from the album first, then from `catalog`, skipping any
  word with the answer's `hangul`. Fewer than 4 available words in total is
  impossible — the catalog is large enough — but the generator emits whatever it
  can fill rather than crashing.
- The build question is last, and only appears in a session of two or more questions. Its tokens are `answer.sentence.korean` split on
  whitespace. Bank distractors are tokens from a different saved word's sentence,
  deduped against the correct tokens; if fewer than 2 are available, the catalog
  supplies them. When no sentence is usable, the third question falls back to a
  choice question.
- Prompts: a build question reads "Put the sentence together."; a choice question
  reads "Which one did you scan?" when the answer has a `photoRef`, "From your
  \(room.label) set." when all four options share a room, otherwise "Name this one."
- The generator is injected so tests are deterministic. Production passes
  `SystemRandomNumberGenerator`.

### `State/PracticeModel.swift`

`@Observable`, `@MainActor`. Owns one session:

- `questions: [QuizQuestion]`, `index: Int`, `correctCount: Int`
- `picked: Word?` — the locked choice; the first tap wins and later taps are ignored
- `placed: [String]` — tokens on the answer line for a build question
- `isChecked: Bool` — a build question's answer is locked by "Check"
- `answers: [QuizAnswer]` — `struct QuizAnswer { var word: Word; var wasCorrect: Bool }`, what `AppState` writes mastery from
- derived: `progress`, `counterLabel` ("2/3"), `canCheck` (`placed.count == tokens.count`),
  `isAnswered`, `wasCorrect`, `feedbackTitle`, `feedbackSubtitle`
- `advance()` moves to the next question or marks the session finished
- `result: SessionResult` — `correct` and `total`, with `sticker: nil`. The sticker is not the session's to know: `RootView` reads `AppState.pendingSticker` when it presents the reward and attaches it there.

Feedback copy is the handoff's: correct → "맞아요!" / "+10 XP · you scanned this one
yourself"; wrong choice → "아니에요 — \(answer.hangul)" / "Back in tomorrow's review
pile"; wrong build → "아니에요 — \(answer.sentence.korean)" / same subtitle.

### Persistence

`ScanStore.Snapshot` gains three fields:

```swift
var answered: Int = 0
var correctAnswers: Int = 0
var acknowledgedStickers: [String] = []   // Word.Room raw values
```

A hand-written `init(from:)` decodes every field with `decodeIfPresent`, so an
`album.json` written before this change still loads. This is the one piece of the
work that can break existing installs if it is skipped.

`AppState` gains:

- `func finish(_ session: SessionResult, answers: [QuizAnswer])` — replaces the
  current `finish(_:)`. Applies XP, writes mastery (+1/−1 clamped 0–3) into
  `savedWords`, increments `answered`/`correctAnswers`, marks any surfaced sticker
  acknowledged, and persists once.
- `var pendingSticker: SessionResult.Sticker?` — the first room with at least
  `AlbumSummary.wordsPerSticker` saved words whose raw value is not in
  `acknowledgedStickers`. Glyph is the first character of that room's oldest saved
  word; `collected`/`total` are the room's count and `wordsPerSticker`.
- `var quizAccuracy: Double?` — `nil` until a question has been answered.

`SessionResult.demo` is deleted along with its only caller.

### Screens

**`Screens/PracticeView.swift` (7)** — a column on `bg`, no tab bar.
Header: 34pt circular close, 12pt progress capsule (`text` 10% track, `accent-2`
fill, 0.3s width animation), counter in Figtree 700 13 `accent-2`. Prompt Caprasimo
26/1.2. Choice questions show the 184pt washed image (the learner's capture or the
stripe placeholder) and four capsule rows: `neutral-100`, Jua 22 + romanization
Figtree 600 12 at 60%; after the lock, the correct row turns `accent-2` with `bg`
text, a wrong pick turns `accent`, untouched rows drop to 40%. Build questions show
the English sentence, the answer line (filled slots `neutral-100` with a 2.75pt
`accent` border, empty slots dashed `text` 22%), the bank below, and a "Check"
button disabled until the slots are full. Tapping a placed tile returns it to the
bank. The feedback panel rises from the bottom, radius 30 top corners: correct →
`accent-2-300` ground with `accent-2-800` text, wrong → `accent-200` with
`accent-700`; "Continue" is a `text` capsule with a `bg` label.

With an empty album the tab shows Ssiat `curious` and "Scan something first — the
quiz only asks about words you found yourself," with no session to start.

**`Screens/ProfileView.swift` (9)** — 76pt striped avatar, name in Caprasimo 26,
"Level \(level) · learning since \(month)". 2×2 grid, radius 24, gap 12, numbers
Caprasimo 30: streak (`neutral-100`, "day streak · best \(best)"), objects named
(`neutral-100`), XP (`accent-2` ground, `bg` text, "XP · \(remaining) to level
\(level + 1)"), quiz accuracy (`neutral-100`, "—" until a question is answered).
Stickers: 62pt circles for earned rooms cycling `accent` / `accent-2` / `text` /
`accent-200` grounds with the room's glyph, then a dashed "\(n) left" slot.
Settings: romanization switch (52×30 track, `accent-2` on, `text` 14% off, 24pt
`bg` knob, 0.2s), daily goal as the three onboarding-3 rows, evening nudge switch,
and a sign-out row.

`AccountModel` gains `joinedAt: Date`, stamped on register and on first sign-in and
backfilled to `.now` for an install that predates it, persisted in `UserDefaults`
beside the other keys.

**Screen 8** keeps its layout. `MainTabView` hands the finished `SessionResult` and
its `[QuizAnswer]` up to `RootView`. `RootView` attaches `AppState.pendingSticker`
to the result, presents `RewardView`, and calls `AppState.finish(_:answers:)` on
appear — the same place `finish(_:)` is called today. "See your album" selects the
Album tab instead of only dismissing.

## Navigation

Practice and Results stay bar-free focused flows, as the handoff requires. Practice
is reached from the tab bar and from "Practice this word" on word detail; neither
adds a second door. Closing the quiz mid-session discards it — no XP, no mastery
writes.

## Testing

`SeeHangulTests`:

- `QuizTests` — session length against album sizes 0/1/3/9; the answer is always a
  saved word; four distinct choices; catalog padding when the album is thin; no
  word repeats inside a session; low-mastery words come first; the third question
  is a build when a sentence exists and a choice when none does; tokenization with
  trailing punctuation; the bank holds every correct token plus exactly two extras;
  exact order grades correct; right tokens in the wrong order grade wrong; a fixed
  seed reproduces a session.
- `PracticeModelTests` — the first tap locks a choice; later taps are ignored;
  `canCheck` only with full slots; feedback copy for both wrong cases; the result's
  `correct`/`total`.
- `AppStateQuizTests` — mastery clamps at 0 and 3; accuracy counters; a sticker is
  surfaced once and never again; an old snapshot decodes with the new fields at
  their defaults.

`SeeHangulUITests`:

- `PracticeFlowUITests` — an empty album shows the "scan something first" state; a
  session with one saved word runs to the reward screen with real XP; a wrong
  answer shows the miss panel; the build question accepts tiles and enables Check.
- `ProfileUITests` — the stat grid reads the album's real counts; toggling
  romanization hides the album row's romanization line.

Run the full suite with `xcodebuild test`, reading the case lines rather than the
summary, per `docs/TESTING.md`.

## Out of scope

- Spaced repetition. Mastery moves, but nothing schedules a word for a particular
  day; "tomorrow's review pile" stays copy.
- The `2c` syllable-tile alternative for the whole quiz. Its tile treatment is
  reused for the sentence line, but jamo-level assembly is not built.
- Real object photography, streak rollover, and the profile avatar as a real image
  — all already listed as outstanding in `docs/ROADMAP.md`.
