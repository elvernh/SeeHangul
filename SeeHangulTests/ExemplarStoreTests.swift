//
//  ExemplarStoreTests.swift
//  SeeHangulTests
//

import Foundation
import Testing
@testable import SeeHangul

struct ExemplarStoreTests {

    private var cup: Word { WordCatalog.word(forHangul: "컵")! }
    private var book: Word { WordCatalog.word(forHangul: "책")! }

    private func makeStore() throws -> (ExemplarStore, URL) {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "SeeHangul-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory,
                                                 withIntermediateDirectories: true)
        return (ExemplarStore(directory: directory), directory)
    }

    @Test func exemplarsRoundTripThroughJSON() throws {
        let (store, directory) = try makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        store.remember([3, 4], as: cup)
        let saved = store.exemplars
        let reloaded = ExemplarStore(directory: directory)

        #expect(reloaded.exemplars == saved)
        #expect(abs((saved[0].vector[0]) - 0.6) < 0.0001)
        #expect(abs((saved[0].vector[1]) - 0.8) < 0.0001)
    }

    @Test func perWordCapDropsTheOldestExemplar() throws {
        let (store, directory) = try makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        for value in 1...(ExemplarStore.maxExemplarsPerWord + 1) {
            store.remember([Float(value), 1], as: cup)
        }

        #expect(store.exemplars.count == ExemplarStore.maxExemplarsPerWord)
        #expect(store.exemplars.first!.vector[0] > 0.8)
        #expect(store.exemplars.last!.vector[0] > store.exemplars.first!.vector[0])
    }

    @Test func totalCapDropsTheOldestExemplarAcrossWords() throws {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "SeeHangul-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory,
                                                 withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let words = Array(WordCatalog.allWords.prefix(ExemplarStore.maxTotalExemplars + 1))
        let saved = words.enumerated().map { index, word in
            LearnedExemplar(hangul: word.hangul,
                            vector: [1, 0],
                            createdAt: Date(timeIntervalSince1970: TimeInterval(index)))
        }
        let data = try JSONEncoder().encode(saved)
        try data.write(to: directory.appending(path: "exemplars.json"))

        let store = ExemplarStore(directory: directory)

        #expect(store.exemplars.count == ExemplarStore.maxTotalExemplars)
        #expect(store.exemplars.first?.hangul == words[1].hangul)
        #expect(store.exemplars.last?.hangul == words.last?.hangul)
    }

    @Test func forgetRemovesEveryExemplarForAWord() throws {
        let (store, directory) = try makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        store.remember([1, 0], as: cup)
        store.remember([0, 1], as: cup)
        store.remember([1, 1], as: book)

        store.forget(cup.hangul)

        #expect(store.exemplars.count == 1)
        #expect(store.exemplars[0].hangul == book.hangul)
    }

    @Test func aCorruptFileLoadsAsAnEmptyStore() throws {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "SeeHangul-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory,
                                                 withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        try Data("not-json".utf8).write(to: directory.appending(path: "exemplars.json"))

        #expect(ExemplarStore(directory: directory).exemplars.isEmpty)
    }

    @Test func removeAllPersistsAnEmptyStore() throws {
        let (store, directory) = try makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        store.remember([1, 0], as: cup)
        store.removeAll()

        #expect(store.exemplars.isEmpty)
        #expect(ExemplarStore(directory: directory).exemplars.isEmpty)
    }
}
