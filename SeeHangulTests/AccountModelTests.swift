//
//  AccountModelTests.swift
//  SeeHangulTests
//

import Foundation
import Testing
@testable import SeeHangul

struct AccountModelTests {

    private func emptyDefaults(_ name: String = UUID().uuidString) -> UserDefaults {
        UserDefaults(suiteName: name)!
    }

    @Test func aFreshInstallStartsAtSignIn() {
        let account = AccountModel(defaults: emptyDefaults())
        #expect(!account.isSignedIn)
        #expect(!account.hasCompletedOnboarding)
    }

    @Test func registeringSendsTheLearnerThroughOnboarding() {
        let account = AccountModel(defaults: emptyDefaults())
        account.register(name: " Mira ", email: "mira@example.com")

        #expect(account.isSignedIn)
        #expect(!account.hasCompletedOnboarding)
        #expect(account.displayName == "Mira")
    }

    @Test func signingInSkipsOnboarding() {
        let account = AccountModel(defaults: emptyDefaults())
        account.signIn(email: "mira@example.com")

        #expect(account.isSignedIn)
        #expect(account.hasCompletedOnboarding)
    }

    @Test func theFlagsSurviveARelaunch() {
        let defaults = emptyDefaults()
        let first = AccountModel(defaults: defaults)
        first.register(name: "Mira", email: "mira@example.com")
        first.completeOnboarding()

        let second = AccountModel(defaults: defaults)
        #expect(second.isSignedIn)
        #expect(second.hasCompletedOnboarding)
        #expect(second.displayName == "Mira")
    }

    @Test func aNewProviderAccountWalksOnboarding() {
        let account = AccountModel(defaults: emptyDefaults())
        account.signIn(with: SocialCredential(provider: .apple,
                                              userID: "001.abc",
                                              displayName: "Mira Lee",
                                              email: "mira@privaterelay.appleid.com"))

        #expect(account.isSignedIn)
        #expect(!account.hasCompletedOnboarding)
        #expect(account.provider == .apple)
        #expect(account.displayName == "Mira Lee")
        #expect(account.email == "mira@privaterelay.appleid.com")
    }

    @Test func theSameProviderAccountComingBackSkipsOnboarding() {
        let defaults = emptyDefaults()
        let first = AccountModel(defaults: defaults)
        first.signIn(with: SocialCredential(provider: .apple, userID: "001.abc",
                                            displayName: "Mira Lee", email: "mira@example.com"))
        first.completeOnboarding()

        let second = AccountModel(defaults: defaults)
        second.signOut()
        // Apple only sends the name and email the first time round.
        second.signIn(with: SocialCredential(provider: .apple, userID: "001.abc",
                                             displayName: nil, email: nil))

        #expect(second.hasCompletedOnboarding)
        #expect(second.displayName == "Mira Lee")
        #expect(second.email == "mira@example.com")
    }

    @Test func aDifferentProviderAccountStartsOver() {
        let defaults = emptyDefaults()
        let first = AccountModel(defaults: defaults)
        first.signIn(with: SocialCredential(provider: .google, userID: "104729",
                                            displayName: "Mira", email: "mira@example.com"))
        first.completeOnboarding()

        let second = AccountModel(defaults: defaults)
        second.signIn(with: SocialCredential(provider: .google, userID: "999999",
                                             displayName: "Jae", email: "jae@example.com"))

        #expect(!second.hasCompletedOnboarding)
        #expect(second.displayName == "Jae")
    }

    @Test func signingOutKeepsWhoTheDeviceRemembers() {
        let account = AccountModel(defaults: emptyDefaults())
        account.signIn(with: SocialCredential(provider: .google, userID: "104729",
                                              displayName: "Mira", email: "mira@example.com"))
        account.completeOnboarding()
        account.signOut()

        #expect(!account.isSignedIn)
        #expect(account.provider == .google)
        #expect(account.providerUserID == "104729")
    }

    @Test func signingOutReturnsToSignIn() {
        let account = AccountModel(defaults: emptyDefaults())
        account.signIn(email: "mira@example.com")
        account.signOut()
        #expect(!account.isSignedIn)
    }

    @Test func registeringStampsTheJoinDate() {
        let defaults = UserDefaults(suiteName: "AccountModelTests-\(UUID().uuidString)")!
        let account = AccountModel(defaults: defaults)

        account.register(name: "Mira", email: "mira@example.com")

        #expect(Calendar.current.isDateInToday(account.joinedAt))
    }

    @Test func anAccountThatPredatesTheJoinDateGetsOneAnyway() {
        let defaults = UserDefaults(suiteName: "AccountModelTests-\(UUID().uuidString)")!
        // An install from before joinedAt existed: signed in, nothing stamped.
        defaults.set(true, forKey: "account.isSignedIn")

        let account = AccountModel(defaults: defaults)

        #expect(account.joinedAt <= Date.now)
    }
    // MARK: - Profile

    @Test func startsWithTheDefaultAvatar() {
        let account = AccountModel(defaults: emptyDefaults())
        account.signIn(email: "mira@example.com")
        #expect(account.avatar == .default)
    }

    @Test func editingTheProfileKeepsBothHalves() {
        let account = AccountModel(defaults: emptyDefaults())
        account.signIn(email: "mira@example.com")
        let avatar = Avatar(face: .proud, ground: .sand, pinnedSticker: "Kitchen")
        account.updateProfile(name: " Mira ", avatar: avatar)

        #expect(account.displayName == "Mira")
        #expect(account.avatar == avatar)
    }

    /// An empty field is a slip, not a request to become nameless.
    @Test func anEmptyNameLeavesTheOldOneAlone() {
        let account = AccountModel(defaults: emptyDefaults())
        account.signIn(email: "mira@example.com")
        account.register(name: "Mira", email: "mira@example.com")
        account.updateProfile(name: "   ", avatar: Avatar(face: .sleepy))

        #expect(account.displayName == "Mira")
        #expect(account.avatar.face == .sleepy)
    }

    /// The avatar belongs to a learner, so there has to be one signed in for it
    /// to be saved against — and it is theirs when they come back.
    @Test func theAvatarSurvivesARelaunch() {
        let defaults = emptyDefaults()
        let first = AccountModel(defaults: defaults)
        first.signIn(email: "mira@example.com")
        first.updateProfile(name: "Mira", avatar: Avatar(face: .excited, ground: .ink, pinnedSticker: "Desk"))

        let second = AccountModel(defaults: defaults)
        #expect(second.avatar == Avatar(face: .excited, ground: .ink, pinnedSticker: "Desk"))
    }

    /// Signing out ends the session, not the device's memory of the learner.
    /// Nothing on screen belongs to them once they are out — the sign-in screen
    /// is all there is — but signing back in finds their Ssiat where they left
    /// it.
    @Test func signingOutKeepsTheAvatar() {
        let defaults = emptyDefaults()
        let account = AccountModel(defaults: defaults)
        account.signIn(email: "mira@example.com")
        account.updateProfile(name: "Mira", avatar: Avatar(face: .curious))
        account.signOut()

        account.signIn(email: "mira@example.com")
        #expect(account.avatar.face == .curious)
    }

}
