//
//  UserScope.swift
//  SeeHangul
//
//  Which learner a store or a defaults key belongs to. Everything the app
//  keeps — the album, the photos, the settings, the avatar — hangs off one of
//  these, so two accounts on the same device never read each other's work.
//

import CryptoKit
import Foundation

struct UserScope: Equatable, Hashable {
    /// Stable across sign-ins and safe in a path or a defaults key. It is a
    /// digest rather than the address itself: the same learner comes back to
    /// the same folder without their email being written into a file path.
    let id: String

    /// Apple's user identifier and Google's `sub` are already stable per
    /// account, and they are namespaced so the two providers cannot collide.
    static func provider(_ provider: AuthProvider, userID: String) -> UserScope? {
        let trimmed = userID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return UserScope(id: digest("\(provider.rawValue):\(trimmed)"))
    }

    /// An email account has no backend behind it, so the address is the only
    /// identity there is. Case and surrounding space are not part of it.
    static func email(_ email: String) -> UserScope? {
        let normalized = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return nil }
        return UserScope(id: digest("email:\(normalized)"))
    }

    /// A defaults key inside this scope. The unscoped name is never reused, so
    /// one learner's setting cannot be read as another's.
    func key(_ name: String) -> String { "user.\(id).\(name)" }

    private static func digest(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8))
            .prefix(16)
            .map { String(format: "%02x", $0) }
            .joined()
    }
}
