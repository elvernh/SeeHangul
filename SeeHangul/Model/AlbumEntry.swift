//
//  AlbumEntry.swift
//  SeeHangul
//
//  One word in one learner's album. Holds only what is theirs — how well they
//  know it, the photo they took, when they found it. The vocabulary itself is
//  resolved through `WordResolver`, so a catalog fix reaches every album.
//

import Foundation
import SwiftData

@Model
final class AlbumEntry {
    /// The hangul. Joins to `WordCatalog` or to `DiscoveredWord`.
    @Attribute(.unique) var wordKey: String = ""
    /// `WordSource.rawValue`. Stored as a string so a new source never needs a
    /// migration.
    var sourceKey: String = WordSource.catalog.rawValue
    /// 0–`Word.maxMastery`, moved by practice.
    var masteryLevel: Int = 0
    /// Filename inside the learner's `Scans` directory.
    var photoRef: String?
    var scannedAt: Date = Date.distantPast

    init(wordKey: String,
         source: WordSource,
         masteryLevel: Int = 0,
         photoRef: String? = nil,
         scannedAt: Date = .now) {
        self.wordKey = wordKey
        self.sourceKey = source.rawValue
        self.masteryLevel = masteryLevel
        self.photoRef = photoRef
        self.scannedAt = scannedAt
    }

    var source: WordSource {
        get { WordSource(rawValue: sourceKey) ?? .catalog }
        set { sourceKey = newValue.rawValue }
    }
}
