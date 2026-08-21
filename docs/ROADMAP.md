# Roadmap

Thirteen screens are designed in `Design/handoff/SeeHangul.dc.html` (build from turn 4, turn 3 and turn 2 — `4a`, `3a`, `3b`, `2a`; turn 1 is a dead palette). All thirteen exist, plus the tab bar shell.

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
| 5 | Album (object dictionary) | done | `Screens/AlbumView.swift` |
| 6 | Word detail | done | `Screens/WordDetailView.swift` |
| 7 | Practice quiz | done | `Screens/PracticeView.swift` |
| 8 | Results / XP reward | done | `Screens/RewardView.swift` |
| 9 | Profile & stats | done | `Screens/ProfileView.swift` |

## What is left

Every designed screen is built. What remains is depth, not surface:

1. **Spaced repetition.** Mastery moves, but nothing schedules a word for a
   given day. "Back in tomorrow's review pile" is still only copy.
2. **Streak rollover.** `streakDays` and `bestStreak` are seeded at 12 / 19 and
   never advance. `ScanStore` needs real day handling.
3. **Vocabulary breadth.** `WordCatalog` is hand-curated, so recognition is only
   as wide as its alias lists.
4. **Real object photography** for every striped placeholder.

## Outstanding beyond screens

- Stickers are derived (`AlbumSummary.wordsPerSticker`), not persisted: a room stops being "earned" if its words ever leave the album. Acknowledgement *is* persisted, so a sticker is only ever celebrated once.
