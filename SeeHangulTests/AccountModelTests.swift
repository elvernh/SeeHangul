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
}
