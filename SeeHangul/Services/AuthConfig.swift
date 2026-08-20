//
//  AuthConfig.swift
//  SeeHangul
//
//  Provider credentials. The Google client id is not a secret in the strict
//  sense — it ships inside every iOS app that uses it — but it is per-project
//  configuration, so it stays out of the repository.
//
//  Drop an `AuthSecrets.plist` into `SeeHangul/Resources/` with a
//  `GoogleClientID` string to switch Google sign-in on. It is gitignored.
//

import Foundation

enum AuthConfig {
    /// `nil` until an `AuthSecrets.plist` with a client id is in the bundle.
    static var googleClientID: String? {
        guard let value = secrets["GoogleClientID"] as? String else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    static var isGoogleConfigured: Bool { googleClientID != nil }

    private static let secrets: [String: Any] = {
        guard let url = Bundle.main.url(forResource: "AuthSecrets", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil)
        else { return [:] }
        return plist as? [String: Any] ?? [:]
    }()
}
