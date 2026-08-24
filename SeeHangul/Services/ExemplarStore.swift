//
//  ExemplarStore.swift
//  SeeHangul
//

import Foundation

final class ExemplarStore: @unchecked Sendable {
    static let maxExemplarsPerWord = 5
    static let maxTotalExemplars = 250

    static let shared = ExemplarStore(
        directory: URL.applicationSupportDirectory
            .appending(path: "SeeHangul", directoryHint: .isDirectory)
    )

    private let lock = NSLock()
    private let fileURL: URL
    private var storedExemplars: [LearnedExemplar]

    init(directory: URL) {
        try? FileManager.default.createDirectory(at: directory,
                                                 withIntermediateDirectories: true)
        fileURL = directory.appending(path: "exemplars.json")
        storedExemplars = Self.load(from: fileURL)
    }

    var exemplars: [LearnedExemplar] {
        lock.lock()
        defer { lock.unlock() }
        return storedExemplars
    }

    func remember(_ vector: [Float], as word: Word) {
        guard let vector = Self.normalized(vector) else { return }

        let exemplar = LearnedExemplar(hangul: word.hangul,
                                       vector: vector,
                                       createdAt: Date())
        lock.lock()
        storedExemplars.append(exemplar)
        storedExemplars = Self.capped(storedExemplars)
        saveLocked()
        lock.unlock()
    }

    func forget(_ hangul: String) {
        lock.lock()
        storedExemplars.removeAll { $0.hangul == hangul }
        saveLocked()
        lock.unlock()
    }

    func removeAll() {
        lock.lock()
        storedExemplars.removeAll()
        saveLocked()
        lock.unlock()
    }

    private func saveLocked() {
        guard let data = try? JSONEncoder().encode(storedExemplars) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private static func load(from url: URL) -> [LearnedExemplar] {
        guard let data = try? Data(contentsOf: url),
              let exemplars = try? JSONDecoder().decode([LearnedExemplar].self,
                                                        from: data) else {
            return []
        }

        return capped(exemplars.compactMap { exemplar in
            guard let vector = normalized(exemplar.vector) else { return nil }
            return LearnedExemplar(hangul: exemplar.hangul,
                                   vector: vector,
                                   createdAt: exemplar.createdAt)
        })
    }

    private static func capped(_ exemplars: [LearnedExemplar]) -> [LearnedExemplar] {
        var capped = exemplars

        for hangul in Set(capped.map(\.hangul)) {
            while capped.filter({ $0.hangul == hangul }).count > maxExemplarsPerWord {
                guard let index = oldestIndex(in: capped,
                                              matching: { $0.hangul == hangul }) else {
                    break
                }
                capped.remove(at: index)
            }
        }

        while capped.count > maxTotalExemplars {
            guard let index = oldestIndex(in: capped, matching: { _ in true }) else {
                break
            }
            capped.remove(at: index)
        }
        return capped
    }

    private static func oldestIndex(in exemplars: [LearnedExemplar],
                                    matching predicate: (LearnedExemplar) -> Bool) -> Int? {
        exemplars.indices.filter { predicate(exemplars[$0]) }.min { lhs, rhs in
            if exemplars[lhs].createdAt == exemplars[rhs].createdAt {
                return lhs < rhs
            }
            return exemplars[lhs].createdAt < exemplars[rhs].createdAt
        }
    }

    private static func normalized(_ values: [Float]) -> [Float]? {
        let length = sqrtf(values.reduce(Float.zero) { $0 + ($1 * $1) })
        guard length.isFinite, length > 0 else { return nil }
        let normalized = values.map { $0 / length }
        guard normalized.allSatisfy(\.isFinite) else { return nil }
        return normalized
    }
}
