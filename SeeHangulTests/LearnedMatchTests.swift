//
//  LearnedMatchTests.swift
//  SeeHangulTests
//

import Foundation
import Testing
@testable import SeeHangul

struct LearnedMatchTests {

    private var cup: Word { WordCatalog.word(forHangul: "컵")! }
    private var book: Word { WordCatalog.word(forHangul: "책")! }

    private func makeStore() throws -> (ExemplarStore, URL) {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "SeeHangul-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory,
                                                 withIntermediateDirectories: true)
        return (ExemplarStore(directory: directory), directory)
    }

    @Test func aLearnedExemplarOverridesTheTextVocabulary() throws {
        let (store, directory) = try makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        let vocabulary = VisualVocabulary(entries: [
            .init(word: book, prompt: "a book", vector: [1, 0]),
            .init(word: cup, prompt: "a cup", vector: [0, 1]),
        ], exemplarStore: store)
        store.remember([1, 0], as: cup)

        let match = vocabulary.match([1, 0])

        #expect(match?.word == cup)
        #expect((match?.score ?? 0) > 0.99)
    }

    @Test func aWeakLearnedMatchFallsThroughToTheTextVocabulary() throws {
        let (store, directory) = try makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        let vocabulary = VisualVocabulary(entries: [
            .init(word: book, prompt: "a book", vector: [0, 1]),
            .init(word: cup, prompt: "a cup", vector: [1, 0]),
        ], exemplarStore: store)
        store.remember([1, 0], as: cup)

        let match = vocabulary.match([0.7, 0.71414286])

        #expect(match?.word == book)
    }

    @Test func noExemplarsKeepTheExistingTextMatch() throws {
        let (store, directory) = try makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        let vocabulary = VisualVocabulary(entries: [
            .init(word: cup, prompt: "a cup", vector: [1, 0]),
            .init(word: book, prompt: "a book", vector: [0, 1]),
        ], exemplarStore: store)

        let match = vocabulary.match([0.9, 0.1])

        #expect(match?.word == cup)
        #expect((match?.score ?? 0) > 0.9)
    }
}
