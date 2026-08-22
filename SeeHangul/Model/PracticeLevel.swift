//
//  PracticeLevel.swift
//  SeeHangul
//

import Foundation

enum PracticeLevel: String, CaseIterable, Identifiable, Codable {
    case easy, medium, hard

    var id: String { rawValue }

    /// "Easy" / "Medium" / "Hard"
    var title: String {
        switch self {
        case .easy: return "Easy"
        case .medium: return "Medium"
        case .hard: return "Hard"
        }
    }

    /// One short line under the title on the picker card.
    var subtitle: String {
        switch self {
        case .easy: return "Your photo and four choices."
        case .medium: return "No photo — name it from memory."
        case .hard: return "Put the whole sentence together."
        }
    }

    /// Questions asked when the album is big enough.
    var questionCount: Int {
        switch self {
        case .easy: return 3
        case .medium: return 5
        case .hard: return 5
        }
    }

    /// The choice question shows the learner's own capture.
    var showsPhoto: Bool {
        switch self {
        case .easy: return true
        case .medium: return false
        case .hard: return false
        }
    }

    /// The level asks the learner to build sentences where the word allows it.
    var prefersBuild: Bool {
        switch self {
        case .easy: return false
        case .medium: return false
        case .hard: return true
        }
    }

    /// Album words needed before the level opens.
    var minimumWords: Int {
        switch self {
        case .easy: return 1
        case .medium: return 3
        case .hard: return 4
        }
    }

    /// Clamped to what the album can actually fill.
    func questionCount(forAlbumOf wordCount: Int) -> Int {
        min(questionCount, wordCount)
    }

    func isUnlocked(forAlbumOf wordCount: Int) -> Bool {
        wordCount >= minimumWords
    }

    /// 0 when already unlocked.
    func wordsNeeded(forAlbumOf wordCount: Int) -> Int {
        max(0, minimumWords - wordCount)
    }
}
