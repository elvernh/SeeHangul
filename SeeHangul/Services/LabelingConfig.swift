//
//  LabelingConfig.swift
//  SeeHangul
//
//  Vision names what it already knows, offline and free. When it cannot,
//  Gemini is asked instead — but only if a key is present, so an unconfigured
//  build behaves exactly like the offline-only app it was before.
//
//  Add `GeminiAPIKey` to `SeeHangul/Resources/AuthSecrets.plist` to switch the
//  fallback on. That file is gitignored.
//

import Foundation

enum LabelingConfig {
    /// `nil` until an `AuthSecrets.plist` with a Gemini key is in the bundle.
    static var geminiAPIKey: String? { Secrets.string("GeminiAPIKey") }

    /// Overridable so a build can pin a different model without a code change.
    static var geminiModel: String { Secrets.string("GeminiModel") ?? "gemini-2.5-flash" }

    static var isConfigured: Bool { geminiAPIKey != nil }

    /// A scan should never leave the learner waiting on a slow network. Past
    /// this the flow falls back to the miss state.
    static let timeout: TimeInterval = 8
}
