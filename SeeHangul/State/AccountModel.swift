//
//  AccountModel.swift
//  SeeHangul
//
//  Who is signed in and how far through the first run they got. These two
//  flags decide the launch screen: returning users land on Learn.
//
//  Two kinds of thing live here, and they are stored differently. The session —
//  which account this device last used — is device-wide. Everything that is
//  *about* a learner — their name, their Ssiat, when they joined, whether they
//  have walked onboarding — hangs off `scope`, so a second account signing in
//  on the same phone gets their own.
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

    /// Which learner's things to read. `nil` before anyone has signed in —
    /// `AppState` shows an empty album then and writes nothing.
    private(set) var scope: UserScope?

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

    /// The address a forced start signs in as. UI tests need a scope like any
    /// other learner — without one there is no album to write into — and it has
    /// to be the same one every launch so a test can reset, scan, and relaunch.
    static let testAccountEmail = "mira@example.com"

    init(defaults: UserDefaults = .standard,
         start: Start = .stored,
         resettingAccount: Bool = false) {
        self.defaults = defaults

        if resettingAccount { Self.eraseStoredAccount(in: defaults) }

        switch start {
        case .stored:
            email = defaults.string(forKey: Key.email) ?? ""
            provider = defaults.string(forKey: Key.provider).flatMap(AuthProvider.init(rawValue:))
            providerUserID = defaults.string(forKey: Key.providerUserID) ?? ""
            isSignedIn = defaults.bool(forKey: Key.signedIn)
            scope = Self.scope(provider: provider, providerUserID: providerUserID, email: email)
            loadLearner()

        case .home:
            email = defaults.string(forKey: Key.email) ?? Self.testAccountEmail
            isSignedIn = true
            scope = Self.scope(provider: nil, providerUserID: "", email: email)
            loadLearner()
            if displayName.isEmpty { displayName = "Mira" }
            hasCompletedOnboarding = true

        case .onboarding:
            email = defaults.string(forKey: Key.email) ?? Self.testAccountEmail
            isSignedIn = true
            scope = Self.scope(provider: nil, providerUserID: "", email: email)
            loadLearner()
            if displayName.isEmpty { displayName = "Mira" }
            hasCompletedOnboarding = false
        }
    }

    /// A provider account is identified by the provider's own stable id; an
    /// email account has only the address. `nil` means nobody to read for.
    static func scope(provider: AuthProvider?,
                      providerUserID: String,
                      email: String) -> UserScope? {
        if let provider, !providerUserID.isEmpty {
            return .provider(provider, userID: providerUserID)
        }
        return .email(email)
    }

    /// Everything that belongs to whoever `scope` points at.
    private func loadLearner() {
        guard let scope else {
            displayName = ""
            hasCompletedOnboarding = false
            avatar = .default
            joinedAt = .now
            return
        }

        displayName = defaults.string(forKey: scope.key(Key.name)) ?? ""
        hasCompletedOnboarding = defaults.bool(forKey: scope.key(Key.onboarded))
        avatar = Avatar(
            face: defaults.string(forKey: scope.key(Key.avatarFace))
                .flatMap(Avatar.Face.init(rawValue:)) ?? Avatar.default.face,
            ground: defaults.string(forKey: scope.key(Key.avatarGround))
                .flatMap(Avatar.Ground.init(rawValue:)) ?? Avatar.default.ground,
            pinnedSticker: defaults.string(forKey: scope.key(Key.avatarSticker))
        )

        if let stored = defaults.object(forKey: scope.key(Key.joinedAt)) as? Date {
            joinedAt = stored
        } else {
            joinedAt = .now
            defaults.set(joinedAt, forKey: scope.key(Key.joinedAt))
        }
    }

    /// Points at a different learner and reads their things in. Called whenever
    /// the identity behind the session changes.
    private func adopt(_ newScope: UserScope?) {
        guard newScope != scope else { return }
        scope = newScope
        loadLearner()
    }

    /// There is no backend yet: signing in only records who is using the device.
    /// The screens validate before calling this.
    ///
    /// Signing in means a returning learner, so onboarding is skipped — they
    /// land on Learn, as the prototype does.
    func signIn(email: String) {
        let address = email.trimmingCharacters(in: .whitespaces)
        self.email = address
        provider = nil
        providerUserID = ""
        adopt(Self.scope(provider: nil, providerUserID: "", email: address))
        isSignedIn = true
        hasCompletedOnboarding = true
        persist()
    }

    func register(name: String, email: String) {
        let address = email.trimmingCharacters(in: .whitespaces)
        self.email = address
        provider = nil
        providerUserID = ""
        adopt(Self.scope(provider: nil, providerUserID: "", email: address))
        displayName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        isSignedIn = true
        // A fresh account always walks the three onboarding screens.
        hasCompletedOnboarding = false
        persist()
    }

    /// Apple and Google land here. The same provider account coming back keeps
    /// its onboarding; a new one walks the three screens like any new learner.
    func signIn(with credential: SocialCredential) {
        provider = credential.provider
        providerUserID = credential.userID
        // Apple hides the address behind a relay unless the learner shares it,
        // and returns it only on the first authorization either way.
        if let email = credential.email, !email.isEmpty { self.email = email }

        adopt(Self.scope(provider: credential.provider,
                         providerUserID: credential.userID,
                         email: self.email))

        // Whether this account has been here before is now a fact about the
        // learner's own record, not about whoever signed in last.
        if let name = credential.resolvedName, displayName.isEmpty || !hasCompletedOnboarding {
            displayName = name
        }
        isSignedIn = true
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
    /// coming back lands on Learn.
    ///
    /// The scope goes, though. An album on screen with nobody signed in is
    /// somebody's album shown to whoever picks the phone up next.
    func signOut() {
        isSignedIn = false
        defaults.set(false, forKey: Key.signedIn)
        adopt(nil)
    }

    private func persist() {
        defaults.set(email, forKey: Key.email)
        defaults.set(isSignedIn, forKey: Key.signedIn)
        defaults.set(provider?.rawValue, forKey: Key.provider)
        defaults.set(providerUserID, forKey: Key.providerUserID)

        guard let scope else { return }
        defaults.set(displayName, forKey: scope.key(Key.name))
        defaults.set(hasCompletedOnboarding, forKey: scope.key(Key.onboarded))
        defaults.set(joinedAt, forKey: scope.key(Key.joinedAt))
        defaults.set(avatar.face.rawValue, forKey: scope.key(Key.avatarFace))
        defaults.set(avatar.ground.rawValue, forKey: scope.key(Key.avatarGround))
        defaults.set(avatar.pinnedSticker, forKey: scope.key(Key.avatarSticker))
    }

    /// A reset launch has to clear both halves: the session, and the record of
    /// whichever learner that session pointed at.
    private static func eraseStoredAccount(in defaults: UserDefaults) {
        let stored = scope(provider: defaults.string(forKey: Key.provider).flatMap(AuthProvider.init(rawValue:)),
                           providerUserID: defaults.string(forKey: Key.providerUserID) ?? "",
                           email: defaults.string(forKey: Key.email) ?? "")
        if let stored {
            Key.perLearner.forEach { defaults.removeObject(forKey: stored.key($0)) }
        }
        // The forced-start account is reset too, so a UI test that never signs
        // in still starts clean.
        if let test = UserScope.email(testAccountEmail) {
            Key.perLearner.forEach { defaults.removeObject(forKey: test.key($0)) }
        }
        Key.session.forEach(defaults.removeObject(forKey:))
    }

    private enum Key {
        /// Device-wide: which account this phone last used.
        static var session: [String] { [email, signedIn, provider, providerUserID] }
        /// Per learner, written under `UserScope.key(_:)`.
        static var perLearner: [String] {
            [name, onboarded, joinedAt, avatarFace, avatarGround, avatarSticker]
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
