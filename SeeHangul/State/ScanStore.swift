//
//  ScanStore.swift
//  SeeHangul
//
//  On-disk persistence behind AppState.
//

import Foundation
import UIKit

// MARK: - Persistence

/// A small JSON + JPEG store on disk. SwiftData is the eventual home; this keeps
/// the scan flow durable without a model container in the way.
struct ScanStore {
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

    private var directory: URL {
        let base = URL.applicationSupportDirectory.appending(path: "SeeHangul", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base
    }

    private var snapshotURL: URL { directory.appending(path: "album.json") }
    private var photosDirectory: URL {
        let url = directory.appending(path: "Scans", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    func load() -> Snapshot {
        guard let data = try? Data(contentsOf: snapshotURL),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            return Snapshot()
        }
        return snapshot
    }

    func save(_ snapshot: Snapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: snapshotURL, options: .atomic)
    }

    /// Writes the learner's own capture and returns the filename to reference it by.
    func writePhoto(_ image: UIImage, for hangul: String) -> String? {
        guard let data = image.jpegData(compressionQuality: 0.8) else { return nil }
        let name = "\(UUID().uuidString).jpg"
        do {
            try data.write(to: photosDirectory.appending(path: name), options: .atomic)
            return name
        } catch {
            return nil
        }
    }

    /// Wipes the album. Only the UI tests ask for this.
    func reset() {
        try? FileManager.default.removeItem(at: snapshotURL)
        try? FileManager.default.removeItem(at: photosDirectory)
    }

    func readPhoto(_ name: String) -> UIImage? {
        UIImage(contentsOfFile: photosDirectory.appending(path: name).path(percentEncoded: false))
    }
}
