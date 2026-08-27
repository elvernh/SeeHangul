//
//  SocialCredential.swift
//  SeeHangul
//
//  What Apple or Google hands back once the learner has approved the sign-in.
//  Neither provider is asked for anything beyond a stable id, a name and an
//  email — the album lives on the device.
//

import Foundation

enum AuthProvider: String, Codable, Sendable {
    case apple
    case google

    var label: String {
        switch self {
        case .apple: "Apple"
        case .google: "Google"
        }
    }
}

struct SocialCredential: Equatable, Sendable {
    let provider: AuthProvider
    /// Stable across sign-ins: Apple's user identifier, Google's `sub`.
    let userID: String
    let displayName: String?
    let email: String?

    /// Apple only returns the name on the very first authorization, so a later
    /// sign-in falls back to whatever is already stored.
    var resolvedName: String? {
        guard let displayName else { return nil }
        let trimmed = displayName.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// Anything that can go wrong on the way to a `SocialCredential`, phrased for
/// the alert the sign-in screen shows.
enum AuthError: LocalizedError, Equatable {
    case cancelled
    case notConfigured(AuthProvider)
    case missingCapability
    case provider(String)

    var errorDescription: String? {
        switch self {
        case .cancelled:
            nil
        case .notConfigured(let provider):
            "\(provider.label) sign-in is not configured in this build yet."
        case .missingCapability:
            """
            Sign in with Apple is unavailable in this build. Check that the \
            capability is on the SeeHangul target, and that this device is \
            signed into an Apple Account.
            """
        case .provider(let message):
            message
        }
    }
}
