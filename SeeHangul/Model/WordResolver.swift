//
//  WordResolver.swift
//  SeeHangul
//
//  The join. An album entry keeps only what belongs to the learner; the
//  vocabulary comes back from the catalog, or from the words the labeler found
//  for this learner alone. Everything downstream — the album screen, the quiz,
//  the sticker case — still sees a plain `Word`, which is why none of it had to
//  change.
//
//  Pure: it takes vocabulary, not a database, so a test can build one from two
//  literals.
//

import Foundation

struct WordResolver {
    /// Vocabulary the catalog does not carry, by hangul.
    private let discovered: [String: Word]

    init(discovered: [Word] = []) {
        self.discovered = Dictionary(discovered.map { ($0.hangul, $0) },
                                     uniquingKeysWith: { first, _ in first })
    }

    /// The catalog first, then this learner's own finds. A word that later
    /// enters the catalog is served from there without the stored row moving.
    func vocabulary(for key: String) -> Word? {
        WordCatalog.word(forHangul: key) ?? discovered[key]
    }

    /// The learner's word: catalog or discovered vocabulary, wearing the
    /// mastery, photo and date the entry recorded.
    ///
    /// `nil` when neither source knows the key — a discovered word whose row
    /// went missing. The album skips it rather than inventing one.
    func word(forKey key: String,
              masteryLevel: Int,
              photoRef: String?,
              scannedAt: Date?) -> Word? {
        guard var word = vocabulary(for: key) else { return nil }
        word.masteryLevel = masteryLevel
        word.photoRef = photoRef
        word.scannedAt = scannedAt
        return word
    }

    /// Whether a word needs a `DiscoveredWord` row of its own before it can be
    /// saved. Catalog words never do.
    static func source(of word: Word) -> WordSource {
        WordCatalog.word(forHangul: word.hangul) == nil ? .discovered : .catalog
    }
}
