//
//  Credentials.swift
//  SeeHangul
//
//  Validation for the sign in and register forms. The handoff does not
//  visualise these states, so the rules live here and the screens read them.
//

import Foundation

/// Pure input checks for the auth screens.
enum Credentials {
    /// The minimum the register screen accepts, per the field placeholder.
    static let minimumPasswordLength = 8

    /// Deliberately loose: one `@`, a dot in the domain, no whitespace.
    /// Anything stricter rejects addresses that are valid in practice.
    static func isValidEmail(_ email: String) -> Bool {
        let trimmed = email.trimmingCharacters(in: .whitespaces)
        guard !trimmed.contains(where: \.isWhitespace) else { return false }
        let parts = trimmed.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty else { return false }
        let domain = parts[1]
        guard let dot = domain.lastIndex(of: "."), dot != domain.startIndex else { return false }
        return domain.index(after: dot) < domain.endIndex
    }

    static func isValidName(_ name: String) -> Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

/// Drives the three-segment meter under the register password field.
enum PasswordStrength {
    case none, weak, ok, good

    init(_ password: String) {
        guard !password.isEmpty else {
            self = .none
            return
        }
        guard password.count >= Credentials.minimumPasswordLength else {
            self = .weak
            return
        }
        self = (password.count >= 12 || Self.classes(in: password) >= 2) ? .good : .ok
    }

    /// The password is long enough to submit. `weak` is the only failing state
    /// the button reacts to; `ok` already clears the eight-character rule.
    var isAcceptable: Bool {
        self == .ok || self == .good
    }

    /// Filled segments out of three.
    var filledSegments: Int {
        switch self {
        case .none: 0
        case .weak: 1
        case .ok: 2
        case .good: 3
        }
    }

    var label: String {
        switch self {
        case .none: ""
        case .weak: "Too short"
        case .ok: "OK"
        case .good: "Good"
        }
    }

    /// Letters, digits and everything else count once each.
    private static func classes(in password: String) -> Int {
        var seen = Set<Int>()
        for character in password {
            if character.isLetter { seen.insert(0) }
            else if character.isNumber { seen.insert(1) }
            else { seen.insert(2) }
        }
        return seen.count
    }
}
