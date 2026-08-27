//
//  LegacyAlbumTests.swift
//  SeeHangulTests
//
//  Moving a learner off the JSON album and into their database.
//
//  The source album lives in a temporary directory rather than the one the app
//  really writes to: there is one album.json per device, and a test that
//  reaches for it races every other test that opens a store.
//

import Foundation
import SwiftData
import Testing
@testable import SeeHangul

@Suite struct LegacyAlbumTests {

    private func scope() throws -> UserScope {
        try #require(UserScope.email("\(UUID().uuidString)@example.com"))
    }

    private func word(_ hangul: String, room: Word.Room = .kitchen) -> Word {
        Word(hangul: hangul,
             romanization: "ro",
             gloss: "gloss",
             room: room,
             topikLevel: 1,
             sentence: .init(korean: "\(hangul)이 있어요.", english: "There is a thing."))
    }

    /// A base directory of this test's own, cleaned up with it.
    private func temporaryBase() throws -> URL {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func writeAlbum(_ words: [Word], xp: Int = 45, in base: URL) throws {
        let payload: [String: Any] = [
            "words": try words.map { word -> [String: Any] in
                let data = try JSONEncoder().encode(word)
                return try JSONSerialization.jsonObject(with: data) as! [String: Any]
            },
            "xp": xp,
        ]
        try JSONSerialization.data(withJSONObject: payload)
            .write(to: base.appending(path: "album.json"), options: .atomic)
    }

    private func emptyStore() -> ModelContext {
        let container = try! ModelContainer(
            for: LearnerStore.schema,
            configurations: ModelConfiguration(schema: LearnerStore.schema, isStoredInMemoryOnly: true)
        )
        return ModelContext(container)
    }

    // MARK: - Finding the album

    @Test func theFirstLearnerAdoptsAnAlbumSavedBeforeScoping() throws {
        let base = try temporaryBase()
        let mira = try scope()
        try writeAlbum([word("컵"), word("책", room: .desk)], in: base)

        let snapshot = try #require(LegacyAlbum.pendingSnapshot(for: mira, base: base))

        #expect(snapshot.words.map(\.hangul) == ["컵", "책"])
        #expect(!FileManager.default.fileExists(atPath: base.appending(path: "album.json").path(percentEncoded: false)),
                "The legacy album moves rather than being copied")
        LegacyAlbum.markImported(for: mira)
    }

    /// Only the first one. A second account is a different learner, not the
    /// same person coming back.
    @Test func aSecondLearnerDoesNotInheritIt() throws {
        let base = try temporaryBase()
        try writeAlbum([word("컵")], in: base)

        let mira = try scope()
        _ = LegacyAlbum.pendingSnapshot(for: mira, base: base)
        LegacyAlbum.markImported(for: mira)

        let jun = try scope()
        #expect(LegacyAlbum.pendingSnapshot(for: jun, base: base) == nil)
    }

    /// Importing twice would double the album. The JSON is renamed once read,
    /// so the second look finds nothing to do.
    @Test func theAlbumIsOfferedOnlyOnce() throws {
        let base = try temporaryBase()
        let mira = try scope()
        try writeAlbum([word("컵")], in: base)

        #expect(LegacyAlbum.pendingSnapshot(for: mira, base: base) != nil)
        LegacyAlbum.markImported(for: mira)
        #expect(LegacyAlbum.pendingSnapshot(for: mira, base: base) == nil)
    }

    // MARK: - Turning it into rows

    @Test func aCuratedWordImportsWithoutCopyingTheCatalog() throws {
        let context = emptyStore()
        let cup = try #require(WordCatalog.word(forHangul: "컵"))
        var stored = cup
        stored.masteryLevel = 2

        LegacyAlbum.importInto(context, snapshot: try snapshot(words: [stored]))

        let entries = try context.fetch(FetchDescriptor<AlbumEntry>())
        #expect(entries.map(\.wordKey) == ["컵"])
        #expect(entries.first?.source == .catalog)
        #expect(entries.first?.masteryLevel == 2)
        #expect(try context.fetch(FetchDescriptor<DiscoveredWord>()).isEmpty,
                "the catalog already carries it")
    }

    /// A word the labeler invented has nowhere else to live, so the import has
    /// to bring its vocabulary across too.
    @Test func aWordTheCatalogNeverHadBringsItsVocabulary() throws {
        let context = emptyStore()
        let found = word("깍두기")
        #expect(WordCatalog.word(forHangul: found.hangul) == nil, "the fixture must not be curated")

        LegacyAlbum.importInto(context, snapshot: try snapshot(words: [found]))

        let discovered = try context.fetch(FetchDescriptor<DiscoveredWord>())
        #expect(discovered.map(\.wordKey) == ["깍두기"])
        #expect(discovered.first?.vocabulary.sentence.korean == "깍두기이 있어요.")
        #expect(try context.fetch(FetchDescriptor<AlbumEntry>()).first?.source == .discovered)
    }

    @Test func anAcknowledgedStickerComesAcrossAsAnAward() throws {
        let context = emptyStore()
        let kitchen = ["컵", "그릇", "접시", "숟가락", "포크"].map { word($0) }

        LegacyAlbum.importInto(context, snapshot: try snapshot(words: kitchen,
                                                              acknowledged: [Word.Room.kitchen.rawValue]))

        let awards = try context.fetch(FetchDescriptor<StickerAward>())
        #expect(awards.map(\.roomKey) == [Word.Room.kitchen.rawValue])
        #expect(awards.first?.isAcknowledged == true)
        #expect(awards.first?.glyph == "포", "the room's oldest word is last in the album")
    }

    /// The old file kept running totals with no sessions behind them. There is
    /// no honest way to invent the rounds that produced them, and the store
    /// derives all three from rows, so they are left behind.
    @Test func theRunningCountersAreNotCarriedOver() throws {
        let context = emptyStore()

        LegacyAlbum.importInto(context, snapshot: try snapshot(words: [word("컵")]))

        #expect(try context.fetch(FetchDescriptor<PracticeSession>()).isEmpty)
        #expect(try context.fetch(FetchDescriptor<Answer>()).isEmpty)
    }

    // MARK: -

    /// Snapshots only decode, so a fixture is built by writing JSON and reading
    /// it back the way a real migration would.
    private func snapshot(words: [Word],
                          acknowledged: [String] = []) throws -> LegacyAlbum.Snapshot {
        let payload: [String: Any] = [
            "words": try words.map { word -> [String: Any] in
                let data = try JSONEncoder().encode(word)
                return try JSONSerialization.jsonObject(with: data) as! [String: Any]
            },
            "acknowledgedStickers": acknowledged,
        ]
        let data = try JSONSerialization.data(withJSONObject: payload)
        return try JSONDecoder().decode(LegacyAlbum.Snapshot.self, from: data)
    }
}
