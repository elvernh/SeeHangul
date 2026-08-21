//
//  Word.swift
//  SeeHangul
//
//  A word the learner scanned. Album membership drives quiz content, the album
//  count, and the sheet's "Already saved" state.
//

import Foundation

struct Word: Identifiable, Hashable, Codable {
    var hangul: String
    var romanization: String
    var gloss: String
    var room: Room
    var topikLevel: Int
    var sentence: Sentence
    /// 0–3, shown as the mastery dots on the album row.
    var masteryLevel: Int = 0
    /// Filename of the learner's own capture inside the scans directory.
    var photoRef: String?
    var scannedAt: Date?

    /// The album row draws three dots, and the quiz cannot push past them.
    static let maxMastery = 3

    var id: String { hangul }

    /// Derived, never authored — see `Hangul`.
    var jamo: [Jamo] { Hangul.leadingJamo(of: hangul) }

    struct Sentence: Hashable, Codable {
        var korean: String
        var english: String
    }

    enum Room: String, Codable, CaseIterable {
        case kitchen = "Kitchen"
        case desk = "Desk"
        case home = "Home"
        case cafe = "Café"
        case street = "Street"
        case bathroom = "Bathroom"
        case outdoors = "Outdoors"

        var label: String { rawValue }
    }
}
