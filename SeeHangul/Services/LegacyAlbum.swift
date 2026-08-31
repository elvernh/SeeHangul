//
//  LegacyAlbum.swift
//  SeeHangul
//
//  Reading the album.json this store replaces. That file predates learners
//  entirely: it sat in the base directory and belonged to whoever was holding
//  the phone. The first learner to sign in adopts it into their own folder —
//  on a device with one account, which is every device that ran those builds,
//  that is the same person coming back to their own words.
//
//  The file is renamed rather than deleted once imported. If anything about the
//  import turns out wrong, the learner's words are still on disk to look at.
//

import Foundation
import SwiftData

enum LegacyAlbum {
    private static let fileName = "album.json"
    private static let importedName = "album.imported.json"

    /// The old on-disk shape. Decoding is forgiving in the same way the store's
    /// was: a field a build did not write yet must not empty an album.
    struct Snapshot: Decodable {
        var words: [Word] = []
        var xp: Int = 0
        var todayCount: Int = 0
        var streakDays: Int = 12
        var bestStreak: Int = 19
        var day: Date = .distantPast
        var answered: Int = 0
        var correctAnswers: Int = 0
        var acknowledgedStickers: [String] = []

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

        private enum CodingKeys: String, CodingKey {
            case words, xp, todayCount, streakDays, bestStreak, day, answered, correctAnswers, acknowledgedStickers
        }
    }

    /// The album waiting to be imported for this learner, if there is one.
    ///
    /// `base` is injectable so a test can migrate inside a temporary directory
    /// rather than racing every other test over the one real album.json.
    static func pendingSnapshot(for scope: UserScope,
                                base: URL = LearnerDirectory.base) -> Snapshot? {
        adoptUnscopedAlbumIfNeeded(for: scope, base: base)
        guard let url = snapshotURL(for: scope),
              let data = try? Data(contentsOf: url),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else { return nil }
        return snapshot
    }

    /// Turns one JSON album into rows. Words the catalog does not carry bring a
    /// `DiscoveredWord` of their own, which is how a labeler's find survives the
    /// move.
    static func importInto(_ context: ModelContext, snapshot: Snapshot) {
        for word in snapshot.words {
            let source = WordResolver.source(of: word)
            if source == .discovered {
                context.insert(DiscoveredWord(word))
            }
            context.insert(AlbumEntry(wordKey: word.hangul,
                                      source: source,
                                      masteryLevel: word.masteryLevel,
                                      photoRef: word.photoRef,
                                      scannedAt: word.scannedAt ?? .distantPast))
        }

        // The old file counted today's scans and nothing else. That one day is
        // all the history there is to carry, so it is the only day written.
        if snapshot.todayCount > 0, Calendar.current.isDateInToday(snapshot.day) {
            context.insert(DailyRecord(day: snapshot.day, scanCount: snapshot.todayCount))
        }

        // Acknowledged stickers were room names beside the album. The glyph is
        // recovered the same way the album screen draws it: the first letter of
        // the room's oldest word.
        for roomKey in snapshot.acknowledgedStickers {
            guard let room = Word.Room(rawValue: roomKey) else { continue }
            let inRoom = snapshot.words.filter { $0.room == room }
            let glyph = inRoom.last.map { String($0.hangul.prefix(1)) } ?? "한"
            context.insert(StickerAward(room: room, glyph: glyph, acknowledgedAt: .now))
        }

        // `answered`, `correctAnswers` and the XP total were running counters
        // with no sessions behind them. There is no honest way to invent the
        // rounds that produced them, and the store derives all three from rows,
        // so they are left behind rather than faked.
    }

    static func markImported(for scope: UserScope) {
        guard let url = snapshotURL(for: scope),
              let directory = LearnerDirectory.directory(for: scope) else { return }
        try? FileManager.default.removeItem(at: directory.appending(path: importedName))
        try? FileManager.default.moveItem(at: url, to: directory.appending(path: importedName))
    }

    private static func snapshotURL(for scope: UserScope) -> URL? {
        guard let url = LearnerDirectory.directory(for: scope)?.appending(path: fileName),
              FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else { return nil }
        return url
    }

    /// Moves the pre-learner album, and the photos beside it, into this
    /// learner's folder. Only ever fires once: after the move there is nothing
    /// loose in the base directory for a second account to find.
    private static func adoptUnscopedAlbumIfNeeded(for scope: UserScope, base: URL) {
        let manager = FileManager.default
        let legacy = base.appending(path: fileName)
        guard let directory = LearnerDirectory.directory(for: scope) else { return }
        let destination = directory.appending(path: fileName)

        guard manager.fileExists(atPath: legacy.path(percentEncoded: false)),
              !manager.fileExists(atPath: destination.path(percentEncoded: false))
        else { return }

        try? manager.moveItem(at: legacy, to: destination)

        let legacyPhotos = base.appending(path: "Scans", directoryHint: .isDirectory)
        guard manager.fileExists(atPath: legacyPhotos.path(percentEncoded: false)) else { return }
        let photos = directory.appending(path: "Scans", directoryHint: .isDirectory)
        try? manager.removeItem(at: photos)
        try? manager.moveItem(at: legacyPhotos, to: photos)
    }
}
