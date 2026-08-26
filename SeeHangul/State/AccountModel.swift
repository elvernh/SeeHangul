//
//  AccountModel.swift
//  SeeHangul
//
//  Who is signed in and how far through the first run they got. These two
//  flags decide the launch screen: returning users land on Home.
//

import Foundation
import Observation

@Observable
final class AccountModel {
    /// The name the register screen asks for. Ssiat greets the learner with it.
    private(set) var displayName: String = ""
    private(set) var email: String = ""
    private(set) var isSignedIn: Bool = false
    private(set) var hasCompletedOnboarding: Bool = false
    /// `nil` for an email account; set once Apple or Google has vouched.
    private(set) var provider: AuthProvider?
    /// Apple's user identifier or Google's `sub`, kept so a later sign-in with
    /// the same provider account is recognised as a returning learner.
    private(set) var providerUserID: String = ""

    /// Ssiat as the learner dressed it: expression, ground colour and the one
    /// sticker they chose to wear. Edited from Profile, drawn wherever the
    /// learner is represented.
    private(set) var avatar: Avatar = .default

    /// When this device first met the learner. Profile reads it as "learning
    /// since June"; an install that predates it is stamped on first launch.
    private(set) var joinedAt: Date = .now

    private let defaults: UserDefaults

    /// Where a UI test wants the run to start. Nothing is written back, so a
    /// forced start never leaks into the next launch.
    enum Start {
        case stored, home, onboarding
    }

    init(defaults: UserDefaults = .standard,
         start: Start = .stored,
         resettingAccount: Bool = false) {
        self.defaults = defaults

        if resettingAccount {
            for key in Key.all { defaults.removeObject(forKey: key) }
        }

        // The avatar belongs to the device, not to a session, so every start
        // — including the two the UI tests force — reads it back.
        avatar = Avatar(
            face: defaults.string(forKey: Key.avatarFace)
                .flatMap(Avatar.Face.init(rawValue:)) ?? Avatar.default.face,
            ground: defaults.string(forKey: Key.avatarGround)
                .flatMap(Avatar.Ground.init(rawValue:)) ?? Avatar.default.ground,
            pinnedSticker: defaults.string(forKey: Key.avatarSticker)
        )

        switch start {
        case .stored:
            break
        case .home:
            displayName = defaults.string(forKey: Key.name) ?? "Mira"
            isSignedIn = true
            hasCompletedOnboarding = true
            return
        case .onboarding:
            displayName = defaults.string(forKey: Key.name) ?? "Mira"
            isSignedIn = true
            hasCompletedOnboarding = false
            return
        }

        displayName = defaults.string(forKey: Key.name) ?? ""
        email = defaults.string(forKey: Key.email) ?? ""
        isSignedIn = defaults.bool(forKey: Key.signedIn)
        hasCompletedOnboarding = defaults.bool(forKey: Key.onboarded)
        provider = defaults.string(forKey: Key.provider).flatMap(AuthProvider.init(rawValue:))
        providerUserID = defaults.string(forKey: Key.providerUserID) ?? ""

        if let stored = defaults.object(forKey: Key.joinedAt) as? Date {
            joinedAt = stored
        } else {
            joinedAt = .now
            defaults.set(joinedAt, forKey: Key.joinedAt)
        }
    }

    /// There is no backend yet: signing in only records who is using the device.
    /// The screens validate before calling this.
    ///
    /// Signing in means a returning learner, so onboarding is skipped — they
    /// land on Home, as the prototype does.
    func signIn(email: String) {
        self.email = email.trimmingCharacters(in: .whitespaces)
        isSignedIn = true
        hasCompletedOnboarding = true
        persist()
    }

    func register(name: String, email: String) {
        displayName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.email = email.trimmingCharacters(in: .whitespaces)
        isSignedIn = true
        // A fresh account always walks the three onboarding screens.
        hasCompletedOnboarding = false
        persist()
    }

    /// Apple and Google land here. The same provider account coming back keeps
    /// its onboarding; a new one walks the three screens like any new learner.
    func signIn(with credential: SocialCredential) {
        let isReturning = providerUserID == credential.userID && hasCompletedOnboarding

        provider = credential.provider
        providerUserID = credential.userID
        if let name = credential.resolvedName { displayName = name }
        // Apple hides the address behind a relay unless the learner shares it,
        // and returns it only on the first authorization either way.
        if let email = credential.email, !email.isEmpty { self.email = email }

        isSignedIn = true
        hasCompletedOnboarding = isReturning
        persist()
    }

    /// A learner can revoke the app in Settings › Apple Account. When they have,
    /// the stored session is stale and the run belongs back on Sign in.
    func verifyProviderCredential() async {
        guard isSignedIn, provider == .apple, !providerUserID.isEmpty else { return }
        if await AppleAuthService.isStillAuthorized(userID: providerUserID) { return }
        signOut()
    }

    /// Profile's editor writes both halves at once. An empty name is a slip of
    /// the thumb, not a request to become nameless, so it keeps the old one.
    func updateProfile(name: String, avatar: Avatar) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { displayName = trimmed }
        self.avatar = avatar
        persist()
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
        persist()
    }

    /// Signing out ends the session, not the device's memory of who was here:
    /// the provider identity and the onboarding flag stay, so the same account
    /// coming back lands on Home.
    func signOut() {
        isSignedIn = false
        persist()
    }

    private func persist() {
        defaults.set(displayName, forKey: Key.name)
        defaults.set(email, forKey: Key.email)
        defaults.set(isSignedIn, forKey: Key.signedIn)
        defaults.set(hasCompletedOnboarding, forKey: Key.onboarded)
        defaults.set(provider?.rawValue, forKey: Key.provider)
        defaults.set(providerUserID, forKey: Key.providerUserID)
        defaults.set(avatar.face.rawValue, forKey: Key.avatarFace)
        defaults.set(avatar.ground.rawValue, forKey: Key.avatarGround)
        defaults.set(avatar.pinnedSticker, forKey: Key.avatarSticker)
    }

    private enum Key {
        static var all: [String] {
            [name, email, signedIn, onboarded, provider, providerUserID, joinedAt,
             avatarFace, avatarGround, avatarSticker]
        }

        static let name = "account.displayName"
        static let email = "account.email"
        static let signedIn = "account.isSignedIn"
        static let onboarded = "account.hasCompletedOnboarding"
        static let provider = "account.provider"
        static let providerUserID = "account.providerUserID"
        static let joinedAt = "account.joinedAt"
        static let avatarFace = "account.avatar.face"
        static let avatarGround = "account.avatar.ground"
        static let avatarSticker = "account.avatar.sticker"
    }
}
