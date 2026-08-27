//
//  AppState.swift
//  SeeHangul
//
//  The persisted state the prototype describes. Album membership, the daily
//  count and XP all move together when a word is saved.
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
    var streakDays: Int = 12
    var bestStreak: Int = 19
    /// Quiz questions answered, ever. The profile reports the ratio.
    private(set) var answered: Int = 0
    private(set) var correctAnswers: Int = 0
    /// `Word.Room` raw values whose sticker has already been celebrated.
    private(set) var acknowledgedStickers: [String] = []
    /// The scan the learner is still deciding about. Held only so the detail
    /// screen can show their own photo of a word that is not in the album yet.
    private(set) var pendingScan: PendingScan?

    /// Global, toggled from the camera pill and from Profile. Hides every
    /// romanization line when off.
    var romanizationEnabled: Bool {
        didSet { defaults.set(romanizationEnabled, forKey: Key.romanization) }
    }

    /// Objects a day the streak is measured against. Chosen in onboarding 3,
    /// editable from Profile. Only the three designed values are offered.
    var dailyGoal: Int {
        didSet { defaults.set(dailyGoal, forKey: Key.dailyGoal) }
    }

    /// One local reminder at 20:00 when the goal is still short.
    var eveningNudgeEnabled: Bool {
        didSet { defaults.set(eveningNudgeEnabled, forKey: Key.eveningNudge) }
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
    private let store: ScanStore

    init(defaults: UserDefaults = .standard,
         store: ScanStore = ScanStore(),
         resettingStore: Bool = false) {
        self.defaults = defaults
        self.store = store
        if resettingStore {
            store.reset()
            // The settings live in `defaults`, not in the store, so a reset
            // launch has to clear them too — otherwise a UI test that flips a
            // switch leaves it flipped for every run after it.
            Key.all.forEach(defaults.removeObject(forKey:))
        }
        self.romanizationEnabled = defaults.object(forKey: Key.romanization) as? Bool ?? true
        self.dailyGoal = defaults.object(forKey: Key.dailyGoal) as? Int ?? Self.defaultDailyGoal
        self.eveningNudgeEnabled = defaults.object(forKey: Key.eveningNudge) as? Bool ?? true

        let snapshot = store.load()
        self.savedWords = snapshot.words
        self.xp = snapshot.xp
        self.todayCount = snapshot.isToday ? snapshot.todayCount : 0
        self.streakDays = max(1, snapshot.streakDays)
        self.bestStreak = max(snapshot.bestStreak, streakDays)
        self.answered = snapshot.answered
        self.correctAnswers = snapshot.correctAnswers
        self.acknowledgedStickers = snapshot.acknowledgedStickers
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
        stored.photoRef = photo.flatMap { store.writePhoto($0, for: word.hangul) }

        savedWords.insert(stored, at: 0)
        todayCount = min(dailyGoal, todayCount + 1)
        xp += Self.saveReward
        persist()
        return true
    }

    /// End of a practice session: XP lands in one go, per the prototype's scoring.
    /// A session the learner got something right keeps the streak alive.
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

    private enum Key {
        static var all: [String] { [romanization, dailyGoal, eveningNudge] }

        static let romanization = "romanizationEnabled"
        static let dailyGoal = "dailyGoal"
        static let eveningNudge = "eveningNudgeEnabled"
    }
}
