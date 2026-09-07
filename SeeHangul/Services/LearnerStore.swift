//
//  LearnerStore.swift
//  SeeHangul
//
//  One SQLite database per learner, under their own folder. There is no user
//  column on any table: two learners cannot read each other's work because
//  they are not in the same file, so no query can forget to filter.
//
//  An unscoped store — nobody signed in — reads as empty and writes nothing.
//  The sign-in screen is the only thing on screen then, and a scan that
//  somehow happens must not land in the last learner's album.
//
//  Not thread-safe, and not meant to be: one instance belongs to one
//  `AppState`, which lives with the views.
//

import Foundation
import SwiftData
import UIKit

final class LearnerStore {
    let scope: UserScope?

    /// Every table in a learner's database. Adding one here is the only place
    /// a new entity has to be registered.
    static let schema = Schema([
        AlbumEntry.self,
        DiscoveredWord.self,
        PracticeSession.self,
        Answer.self,
        DailyRecord.self,
        StickerAward.self,
    ])

    /// `nil` when nobody is signed in, or when the database could not be
    /// opened. Both read empty and write nothing rather than trap — a learner
    /// losing a session beats a learner losing the app.
    private let context: ModelContext?

    /// Whether this learner's database is open. False for an unscoped store,
    /// and false if SwiftData refused the file.
    var isOpen: Bool { context != nil }

    /// Where the database sits, for diagnostics.
    var storeURL: URL? {
        LearnerDirectory.directory(for: scope)?.appending(path: "store.sqlite")
    }

    // MARK: - Opening

    init(scope: UserScope?) {
        self.scope = scope
        self.context = Self.openContext(for: scope)
        migrateLegacyAlbumIfNeeded()
    }

    /// Tests build one of these: same schema, nothing on disk.
    init(inMemory: Bool) {
        self.scope = nil
        guard inMemory, let context = Self.openInMemoryContext() else {
            self.context = nil
            return
        }
        self.context = context
    }

    /// Creating the container is what creates the file. SwiftData makes the
    /// directory's `store.sqlite` on first open and applies the schema to it,
    /// so there is no separate "initialise" step to forget.
    private static func openContext(for scope: UserScope?) -> ModelContext? {
        guard let directory = LearnerDirectory.directory(for: scope) else { return nil }
        let configuration = ModelConfiguration(
            schema: schema,
            url: directory.appending(path: "store.sqlite")
        )
        do {
            return ModelContext(try ModelContainer(for: schema, configurations: configuration))
        } catch {
            // A learner with an unreadable database still gets a working app,
            // just an empty one, and the next launch tries again.
            assertionFailure("Could not open the learner's store: \(error)")
            return nil
        }
    }

    private static func openInMemoryContext() -> ModelContext? {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        guard let container = try? ModelContainer(for: schema, configurations: configuration) else {
            return nil
        }
        return ModelContext(container)
    }

    // MARK: - Reading

    /// Everything the album screen and the profile need, in one pass. The
    /// counters that used to be stored — XP, the streak, the accuracy ratio —
    /// are computed here from the rows that produced them, so they cannot drift.
    func load() -> LearnerSnapshot {
        guard let context else { return LearnerSnapshot() }

        let entries = (try? context.fetch(
            FetchDescriptor<AlbumEntry>(sortBy: [SortDescriptor(\.scannedAt, order: .reverse)])
        )) ?? []
        let discovered = (try? context.fetch(FetchDescriptor<DiscoveredWord>())) ?? []
        let sessions = (try? context.fetch(FetchDescriptor<PracticeSession>())) ?? []
        let days = (try? context.fetch(
            FetchDescriptor<DailyRecord>(sortBy: [SortDescriptor(\.day, order: .reverse)])
        )) ?? []
        let awards = (try? context.fetch(FetchDescriptor<StickerAward>())) ?? []

        let resolver = WordResolver(discovered: discovered.map(\.vocabulary))
        let words = entries.compactMap { entry in
            resolver.word(forKey: entry.wordKey,
                          masteryLevel: entry.masteryLevel,
                          photoRef: entry.photoRef,
                          scannedAt: entry.scannedAt)
        }

        let answers = sessions.flatMap(\.answers)
        let streak = Streak.measure(days.map(\.day))
        let hearts = Hearts.measure(mistakeTimestamps: mistakeTimestamps(in: sessions))
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: .now) ?? .distantPast

        return LearnerSnapshot(
            words: words,
            xp: entries.count * AppState.saveReward + sessions.reduce(0) { $0 + $1.xpEarned },
            todayCount: days.first(where: { Calendar.current.isDateInToday($0.day) })?.scanCount ?? 0,
            streakDays: streak.current,
            bestStreak: streak.best,
            answered: answers.count,
            correctAnswers: answers.filter(\.wasCorrect).count,
            sessionsThisWeek: sessions.filter { $0.startedAt >= weekAgo }.count,
            acknowledgedStickers: awards.filter(\.isAcknowledged).map(\.roomKey),
            hearts: hearts.current,
            heartsRefillAt: hearts.nextRefillAt
        )
    }

    /// Just the streak, for after a scan. Reloading the whole album to move one
    /// number would throw away the in-memory list the screens are bound to.
    func streak() -> Streak.Measure {
        guard let context else { return Streak.Measure(current: 0, best: 0) }
        let days = (try? context.fetch(FetchDescriptor<DailyRecord>())) ?? []
        return Streak.measure(days.map(\.day))
    }

    /// Just the hearts, for after a practice session. Same reasoning as
    /// `streak()` — a full reload would throw away the in-memory album.
    func hearts() -> Hearts.Measure {
        guard let context else { return Hearts.Measure(current: Hearts.maxHearts, nextRefillAt: nil) }
        let sessions = (try? context.fetch(FetchDescriptor<PracticeSession>())) ?? []
        return Hearts.measure(mistakeTimestamps: mistakeTimestamps(in: sessions))
    }

    /// A session's finish time stands in for every wrong answer inside it —
    /// see `Hearts`.
    private func mistakeTimestamps(in sessions: [PracticeSession]) -> [Date] {
        sessions.flatMap { session in
            Array(repeating: session.finishedAt, count: session.answers.filter { !$0.wasCorrect }.count)
        }
    }

    // MARK: - Writing

    /// A scan the learner kept. Returns false when the word is already in the
    /// album, which is what "Already saved" reads.
    @discardableResult
    func save(_ word: Word, photoRef: String?, goal: Int) -> Bool {
        guard let context else { return false }
        guard entry(forKey: word.hangul) == nil else { return false }

        let source = WordResolver.source(of: word)
        if source == .discovered, discoveredWord(forKey: word.hangul) == nil {
            context.insert(DiscoveredWord(word))
        }
        context.insert(AlbumEntry(wordKey: word.hangul,
                                  source: source,
                                  masteryLevel: word.masteryLevel,
                                  photoRef: photoRef,
                                  scannedAt: word.scannedAt ?? .now))
        countScanToday(goal: goal)
        commit()
        return true
    }

    /// A finished round. `levelKey` and each answer's `kindKey` are strings by
    /// design — see `PracticeSession`. Mastery moves one step per answer.
    func recordSession(levelKey: String, answers: [AnswerRecord], startedAt: Date = .now) {
        guard let context, !answers.isEmpty else { return }

        let session = PracticeSession(levelKey: levelKey, startedAt: startedAt)
        context.insert(session)
        for record in answers {
            let answer = Answer(wordKey: record.wordKey,
                                kindKey: record.kindKey,
                                wasCorrect: record.wasCorrect,
                                detail: record.detail)
            answer.session = session
            context.insert(answer)
            moveMastery(forKey: record.wordKey, correct: record.wasCorrect)
        }
        commit()
    }

    /// The reward screen handing a sticker over. Earning is derived from the
    /// album; this records only that the learner has been shown it.
    func acknowledgeSticker(room: Word.Room, glyph: String) {
        guard let context else { return }
        if let existing = award(forRoom: room.rawValue) {
            guard existing.acknowledgedAt == nil else { return }
            existing.acknowledgedAt = .now
        } else {
            context.insert(StickerAward(room: room, glyph: glyph, acknowledgedAt: .now))
        }
        commit()
    }

    // MARK: - Photos

    func writePhoto(_ image: UIImage) -> String? {
        LearnerDirectory.writePhoto(image, scope: scope)
    }

    func readPhoto(_ name: String) -> UIImage? {
        LearnerDirectory.readPhoto(name, scope: scope)
    }

    /// Wipes this learner's database and captures, and nobody else's.
    func reset() {
        guard let context else { return }
        for entry in (try? context.fetch(FetchDescriptor<AlbumEntry>())) ?? [] { context.delete(entry) }
        for word in (try? context.fetch(FetchDescriptor<DiscoveredWord>())) ?? [] { context.delete(word) }
        for session in (try? context.fetch(FetchDescriptor<PracticeSession>())) ?? [] { context.delete(session) }
        for day in (try? context.fetch(FetchDescriptor<DailyRecord>())) ?? [] { context.delete(day) }
        for award in (try? context.fetch(FetchDescriptor<StickerAward>())) ?? [] { context.delete(award) }
        commit()
        LearnerDirectory.removePhotos(scope: scope)
    }

    // MARK: - Row lookups

    private func entry(forKey key: String) -> AlbumEntry? {
        var descriptor = FetchDescriptor<AlbumEntry>(predicate: #Predicate { $0.wordKey == key })
        descriptor.fetchLimit = 1
        return try? context?.fetch(descriptor).first
    }

    private func discoveredWord(forKey key: String) -> DiscoveredWord? {
        var descriptor = FetchDescriptor<DiscoveredWord>(predicate: #Predicate { $0.wordKey == key })
        descriptor.fetchLimit = 1
        return try? context?.fetch(descriptor).first
    }

    private func award(forRoom room: String) -> StickerAward? {
        var descriptor = FetchDescriptor<StickerAward>(predicate: #Predicate { $0.roomKey == room })
        descriptor.fetchLimit = 1
        return try? context?.fetch(descriptor).first
    }

    private func moveMastery(forKey key: String, correct: Bool) {
        guard let entry = entry(forKey: key) else { return }
        let moved = entry.masteryLevel + (correct ? 1 : -1)
        entry.masteryLevel = min(Word.maxMastery, max(0, moved))
    }

    private func countScanToday(goal: Int) {
        guard let context else { return }
        let today = Calendar.current.startOfDay(for: .now)
        var descriptor = FetchDescriptor<DailyRecord>(predicate: #Predicate { $0.day == today })
        descriptor.fetchLimit = 1
        if let record = try? context.fetch(descriptor).first {
            record.scanCount += 1
            record.goalAtTheTime = goal
        } else {
            context.insert(DailyRecord(day: today, scanCount: 1, goalAtTheTime: goal))
        }
    }

    private func commit() {
        try? context?.save()
    }

    // MARK: - Migration

    private func migrateLegacyAlbumIfNeeded() {
        guard let context, let scope,
              let snapshot = LegacyAlbum.pendingSnapshot(for: scope) else { return }

        // An empty database is the only safe place to land an import.
        var probe = FetchDescriptor<AlbumEntry>()
        probe.fetchLimit = 1
        guard ((try? context.fetch(probe))?.isEmpty ?? false) else { return }

        LegacyAlbum.importInto(context, snapshot: snapshot)
        commit()
        LegacyAlbum.markImported(for: scope)
    }
}

// MARK: - What the store hands back

/// The read model `AppState` loads into memory. Every field here is derived
/// from rows; none of it is stored twice.
struct LearnerSnapshot {
    var words: [Word] = []
    var xp: Int = 0
    var todayCount: Int = 0
    var streakDays: Int = 0
    var bestStreak: Int = 0
    var answered: Int = 0
    var correctAnswers: Int = 0
    var sessionsThisWeek: Int = 0
    var acknowledgedStickers: [String] = []
    var hearts: Int = Hearts.maxHearts
    /// `nil` at a full count.
    var heartsRefillAt: Date? = nil
}

/// One answer on its way into the store. Deliberately not `QuizAnswer`: the
/// quiz is being revised, and the store must not depend on its types.
struct AnswerRecord: Equatable {
    var wordKey: String
    var kindKey: String
    var wasCorrect: Bool
    /// Opaque to the store — whatever the question type wants to keep.
    var detail: Data?

    init(wordKey: String, kindKey: String, wasCorrect: Bool, detail: Data? = nil) {
        self.wordKey = wordKey
        self.kindKey = kindKey
        self.wasCorrect = wasCorrect
        self.detail = detail
    }
}
