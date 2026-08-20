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

        var isToday: Bool {
            Calendar.current.isDateInToday(day)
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
