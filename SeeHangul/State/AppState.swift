//
//  AppState.swift
//  SeeHangul
//
//  The learner's album in memory, and the read model the screens bind to.
//  Durability is `LearnerStore`'s job: one SQLite database per learner, with
//  the counters this file used to store — XP, the streak, the accuracy ratio —
//  derived there from the rows that produced them.
//
//  The album always belongs to `scope`. Signing out empties it; a second
//  account on this device opens its own.
//

import Foundation
import Observation
import UIKit

@Observable
final class AppState {
    /// The learner's album. Drives quiz content, the album count and "Already saved".
    private(set) var savedWords: [Word] = []
    /// 0–`dailyGoal`: the daily goal ring and the streak's safety.
    private(set) var todayCount: Int = 0
    private(set) var xp: Int = 0
    /// Derived level: 100 XP per level, minimum level 1.
    var level: Int { max(1, xp / 100 + 1) }
    /// Both are measured from the days the learner actually scanned — see
    /// `Streak`. Zero until there is a day behind them.
    var streakDays: Int = 0
    var bestStreak: Int = 0
    /// Quiz questions answered, ever. The profile reports the ratio.
    private(set) var answered: Int = 0
    private(set) var correctAnswers: Int = 0
    /// Practice sessions finished in the last seven days — the practice page's
    /// activity strip.
    private(set) var sessionsThisWeek: Int = 0
    /// Practice lives derived from recent mistakes; they refill over time.
    private(set) var hearts: Int = Hearts.maxHearts
    private(set) var heartsRefillAt: Date?
    var canStartPractice: Bool { hearts > 0 }
    /// `Word.Room` raw values whose sticker has already been celebrated.
    private(set) var acknowledgedStickers: [String] = []
    /// The scan the learner is still deciding about. Held only so the detail
    /// screen can show their own photo of a word that is not in the album yet.
    private(set) var pendingScan: PendingScan?

    /// Whose album is loaded. `nil` before anyone signs in — the app shows the
    /// sign-in screen then, and nothing is read or written.
    private(set) var scope: UserScope?

    /// Whether this learner's database is open. False while unscoped.
    var isStoreOpen: Bool { store.isOpen }

    /// Global, toggled from the camera pill and from Profile. Hides every
    /// romanization line when off.
    var romanizationEnabled: Bool {
        didSet { write(romanizationEnabled, Key.romanization) }
    }

    /// Objects a day the streak is measured against. Chosen in onboarding 3,
    /// editable from Profile. Only the three designed values are offered.
    var dailyGoal: Int {
        didSet { write(dailyGoal, Key.dailyGoal) }
    }

    /// One local reminder at 20:00 when the goal is still short.
    var eveningNudgeEnabled: Bool {
        didSet { write(eveningNudgeEnabled, Key.eveningNudge) }
    }

    /// The values onboarding 3 offers.
    static let dailyGoalOptions = [3, 5, 8]
    static let defaultDailyGoal = 5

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

    /// XP awarded for saving a scanned word.
    static let saveReward = 5

    private let defaults: UserDefaults
    private var store: LearnerStore
    private let resetsOnAdopt: Bool

    init(defaults: UserDefaults = .standard,
         scope: UserScope? = nil,
         resettingStore: Bool = false) {
        self.defaults = defaults
        self.scope = scope
        self.store = LearnerStore(scope: scope)
        self.resetsOnAdopt = resettingStore
        self.romanizationEnabled = true
        self.dailyGoal = Self.defaultDailyGoal
        self.eveningNudgeEnabled = true
        loadCurrentScope()
    }

    /// Sign-in, sign-out, and one learner replacing another all land here.
    /// Opening the store is what creates the learner's database, so this is
    /// where a brand new account gets its file.
    func adopt(_ scope: UserScope?) {
        guard scope != self.scope else { return }
        self.scope = scope
        self.store = LearnerStore(scope: scope)
        pendingScan = nil
        loadCurrentScope()
    }

    private func loadCurrentScope() {
        ExemplarStore.adopt(scope)

        if resetsOnAdopt {
            store.reset()
            // The settings live in `defaults`, not in the store, so a reset
            // launch has to clear them too — otherwise a UI test that flips a
            // switch leaves it flipped for every run after it.
            Key.all.forEach { defaults.removeObject(forKey: scopedKey($0)) }
        }

        romanizationEnabled = read(Key.romanization) as? Bool ?? true
        dailyGoal = read(Key.dailyGoal) as? Int ?? Self.defaultDailyGoal
        eveningNudgeEnabled = read(Key.eveningNudge) as? Bool ?? true

        adopt(store.load())
    }

    /// Everything the store derived, into the properties the screens read. The
    /// goal ring is the only thing clamped: the store keeps the true count of a
    /// day, and the ring shows at most a full one.
    private func adopt(_ snapshot: LearnerSnapshot) {
        savedWords = snapshot.words
        xp = snapshot.xp
        todayCount = min(dailyGoal, snapshot.todayCount)
        streakDays = snapshot.streakDays
        bestStreak = snapshot.bestStreak
        answered = snapshot.answered
        correctAnswers = snapshot.correctAnswers
        sessionsThisWeek = snapshot.sessionsThisWeek
        acknowledgedStickers = snapshot.acknowledgedStickers
        hearts = snapshot.hearts
        heartsRefillAt = snapshot.heartsRefillAt
    }

    /// Settings are per learner too — one learner turning romanization off does
    /// not turn it off for the next one to sign in on this device.
    private func scopedKey(_ name: String) -> String {
        scope?.key(name) ?? name
    }

    private func read(_ name: String) -> Any? {
        defaults.object(forKey: scopedKey(name))
    }

    private func write(_ value: Any, _ name: String) {
        guard scope != nil else { return }
        defaults.set(value, forKey: scopedKey(name))
    }

    func isSaved(_ word: Word) -> Bool {
        savedWords.contains { $0.hangul == word.hangul }
    }

    /// Saving a scan: +5 XP, daily count +1, and the word joins the album.
    /// Re-scanning a word already in the album changes nothing.
    @discardableResult
    func save(_ word: Word, photo: UIImage?) -> Bool {
        guard !isSaved(word) else { return false }

        var stored = word
        stored.scannedAt = .now
        stored.photoRef = photo.flatMap { store.writePhoto($0) }

        guard store.save(stored, photoRef: stored.photoRef, goal: dailyGoal) else { return false }

        savedWords.insert(stored, at: 0)
        todayCount = min(dailyGoal, todayCount + 1)
        xp += Self.saveReward

        // The first scan of a day starts a streak, and the screens read it
        // straight away — it used to sit at whatever the last launch loaded.
        let measure = store.streak()
        streakDays = measure.current
        bestStreak = measure.best

        return true
    }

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
        if !answers.isEmpty { sessionsThisWeek += 1 }
        xp += session.xpEarned

        store.recordSession(levelKey: session.levelKey,
                            answers: answers.map(AnswerRecord.init))

        let heartMeasure = store.hearts()
        hearts = heartMeasure.current
        heartsRefillAt = heartMeasure.nextRefillAt

        if let sticker = session.sticker, !acknowledgedStickers.contains(sticker.room) {
            acknowledgedStickers.append(sticker.room)
            if let room = Word.Room(rawValue: sticker.room) {
                store.acknowledgeSticker(room: room, glyph: sticker.glyph)
            }
        }
    }

    func photo(for word: Word) -> UIImage? {
        word.photoRef.flatMap(store.readPhoto)
    }

    /// The learner's own photo of `word`: the saved one, or — for a word they
    /// have opened from the scan sheet but not saved — the capture behind it.
    func capture(of word: Word) -> UIImage? {
        if let photo = photo(for: word) { return photo }
        guard let pendingScan, pendingScan.word == word.id else { return nil }
        return pendingScan.capture
    }

    /// Hand the scan sheet's capture over so the detail screen can show it.
    /// A capture-less scan clears whatever was held.
    func rememberScan(of word: Word, capture: UIImage?) {
        pendingScan = capture.map { PendingScan(word: word.id, capture: $0) }
    }

    /// One capture, waiting on the learner's decision to save the word.
    struct PendingScan {
        var word: Word.ID
        var capture: UIImage
    }

    private enum Key {
        static var all: [String] { [romanization, dailyGoal, eveningNudge] }

        static let romanization = "romanizationEnabled"
        static let dailyGoal = "dailyGoal"
        static let eveningNudge = "eveningNudgeEnabled"
    }
}
