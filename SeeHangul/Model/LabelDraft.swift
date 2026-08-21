//
//  LabelDraft.swift
//  SeeHangul
//
//  What a language model answered with, before we decide whether the learner
//  gets to see it. A model can hallucinate, answer in the wrong script, or name
//  something we have no business teaching — so nothing here becomes a `Word`
//  until it survives `word`.
//

import Foundation

struct LabelDraft: Codable, Equatable {
    /// False when the model could not name a single teachable object.
    var recognised: Bool
    var hangul: String
    var romanization: String
    var gloss: String
    var room: String
    var topikLevel: Int
    var sentenceKorean: String
    var sentenceEnglish: String

    /// The vetted word, or nil when the answer is unusable. A miss is always
    /// better than teaching something wrong.
    var word: Word? {
        guard recognised else { return nil }

        let hangul = hangul.trimmed
        let gloss = gloss.trimmed
        let romanization = romanization.trimmed
        let korean = sentenceKorean.trimmed
        let english = sentenceEnglish.trimmed

        guard Hangul.isHangul(hangul),
              hangul.count <= Self.hangulLengthLimit,
              !gloss.isEmpty,
              !romanization.isEmpty,
              Hangul.isHangul(korean),
              !english.isEmpty
        else { return nil }

        // A word we already curate keeps its curated room, level and sentence —
        // the handwritten entry is better than anything generated on the fly.
        if let curated = WordCatalog.word(forHangul: hangul) { return curated }

        return Word(hangul: hangul,
                    romanization: romanization,
                    gloss: gloss.capitalizedFirst,
                    room: Word.Room(label: room) ?? .home,
                    topikLevel: min(max(topikLevel, 1), 6),
                    sentence: .init(korean: korean, english: english))
    }

    /// Objects are nouns, not paragraphs. Anything longer is the model rambling.
    private static let hangulLengthLimit = 12
}

extension Word.Room {
    /// Matches the model's answer to a room, ignoring case and stray spacing.
    /// The accent in "Café" is routinely dropped, so it is matched on letters.
    init?(label: String) {
        let needle = label.folded
        guard let match = Self.allCases.first(where: { $0.rawValue.folded == needle }) else {
            return nil
        }
        self = match
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }

    var folded: String {
        folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).trimmed
    }

    var capitalizedFirst: String {
        guard let first else { return self }
        return first.uppercased() + dropFirst()
    }
}
