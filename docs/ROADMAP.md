# Roadmap

Thirteen screens are designed in `Design/handoff/SeeHangul.dc.html` (build from turn 4, turn 3 and turn 2 — `4a`, `3a`, `3b`, `2a`; turn 1 is a dead palette). Nine exist, plus the tab bar shell.

| # | Screen | Status | File |
| --- | --- | --- | --- |
| 0a | Sign in | done | `Screens/SignInView.swift` |
| 0b | Register | done | `Screens/RegisterView.swift` |
| 1 | Onboarding 1 — meet Ssiat | done | `Screens/OnboardingIntroView.swift` |
| 1b | Onboarding 2 — hold, don't tap | done | `Screens/OnboardingGestureView.swift` |
| 1c | Onboarding 3 — daily goal | done | `Screens/OnboardingGoalView.swift` |
| 2 | Home (daily streak) | done | `Screens/HomeView.swift` |
| 3 | Camera scanning | done | `Screens/CameraScanView.swift` |
| 4 | Scan result card | done | `Screens/ScanResultSheet.swift` |
| 5 | Album (object dictionary) | not started | — |
| 6 | Word detail | not started | — |
| 7 | Practice quiz | not started | — |
| 8 | Results / XP reward | done | `Screens/RewardView.swift` |
| 9 | Profile & stats | not started | — |

Screen 8 is built but not yet fed: it is raised from the home placeholder with `SessionResult.demo`. Practice (screen 7) is what should produce that value.

## Suggested order

1. **Home** — replaces the placeholder, and every other screen is reached from it. Streak and XP already live in `AppState`.
2. **Album** — the payoff for scanning. Reads `AppState.savedWords` and `photo(for:)`; nothing new needed underneath.
3. **Word detail** — pushed from Album. `Hangul` decomposition and `SpeechPlayer` already exist.
4. **Practice quiz** — the first screen needing new logic: question selection over saved words, photo-slot verification, mastery updates on `Word.masteryLevel`.
5. **Results / XP reward** — already built. Point it at the real `SessionResult` the quiz produces and drop `SessionResult.demo`.
6. **Profile & stats** — depends on totals the earlier screens produce.

## Outstanding beyond screens

- Real object photography for every placeholder block.
- Streak logic: `streakDays` and `bestStreak` are seeded at 12 / 19 and never advance. Needs real day-rollover handling in `ScanStore`.
- Vocabulary breadth — `WordCatalog` is hand-curated, so recognition is only as wide as its alias lists.
- App icon is still the default placeholder.
