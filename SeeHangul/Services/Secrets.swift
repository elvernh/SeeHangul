//
//  Secrets.swift
//  SeeHangul
//
//  One reader for `AuthSecrets.plist`, shared by every service that needs a
//  key. The file is gitignored; without it each caller falls back to a
//  configured-off state rather than crashing.
//

import Foundation

enum Secrets {
    /// A trimmed, non-empty string for `key`, or nil when it is absent.
    static func string(_ key: String) -> String? {
        guard let value = values[key] as? String else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static let values: [String: Any] = {
        guard let url = Bundle.main.url(forResource: "AuthSecrets", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil)
        else { return [:] }
        return plist as? [String: Any] ?? [:]
    }()
}
