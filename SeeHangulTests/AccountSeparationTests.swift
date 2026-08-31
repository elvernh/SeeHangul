//
//  AccountSeparationTests.swift
//  SeeHangulTests
//
//  Two learners on one phone. The session is device-wide; everything about a
//  learner is not.
//

import Foundation
import Testing
@testable import SeeHangul

@MainActor
@Suite(.serialized)
struct AccountSeparationTests {

    private func makeDefaults() -> UserDefaults {
        UserDefaults(suiteName: "AccountSeparation-\(UUID().uuidString)")!
    }

    private func address() -> String { "\(UUID().uuidString)@example.com" }

    // MARK: - Scope follows the session

    @Test func theScopeFollowsWhoIsSignedIn() {
        let account = AccountModel(defaults: makeDefaults())
        #expect(account.scope == nil)

        let mira = address()
        account.signIn(email: mira)
        #expect(account.scope == UserScope.email(mira))
    }

    @Test func aProviderAccountIsScopedByItsProviderID() {
        let account = AccountModel(defaults: makeDefaults())
        account.signIn(with: SocialCredential(provider: .google,
                                              userID: "sub-123",
                                              displayName: nil,
                                              email: "mira@example.com"))

        #expect(account.scope == UserScope.provider(.google, userID: "sub-123"))
    }

    /// Signing out leaves the device remembering who was here, but nothing on
    /// screen belongs to them any more.
    @Test func signingOutDropsTheScope() {
        let account = AccountModel(defaults: makeDefaults())
        account.signIn(email: address())
        account.signOut()

        #expect(account.scope == nil)
        #expect(!account.isSignedIn)
    }

    // MARK: - Per-learner records

    @Test func eachLearnerKeepsTheirOwnNameAndAvatar() {
        let defaults = makeDefaults()
        let mira = address()
        let jun = address()

        let first = AccountModel(defaults: defaults)
        first.register(name: "Mira", email: mira)
        first.updateProfile(name: "Mira", avatar: Avatar(face: .proud, ground: .moss, pinnedSticker: nil))

        let second = AccountModel(defaults: defaults)
        second.register(name: "Jun", email: jun)

        #expect(second.displayName == "Jun")
        #expect(second.avatar.face == Avatar.default.face)

        // Mira coming back finds her own Ssiat, not Jun's.
        let returning = AccountModel(defaults: defaults)
        returning.signIn(email: mira)
        #expect(returning.displayName == "Mira")
        #expect(returning.avatar.face == .proud)
        #expect(returning.avatar.ground == .moss)
    }

    /// A brand new account walks the three onboarding screens even when the
    /// last learner on this phone had finished them.
    @Test func aNewAccountStillWalksOnboarding() {
        let defaults = makeDefaults()

        let first = AccountModel(defaults: defaults)
        first.register(name: "Mira", email: address())
        first.completeOnboarding()
        #expect(first.hasCompletedOnboarding)

        let second = AccountModel(defaults: defaults)
        second.register(name: "Jun", email: address())
        #expect(!second.hasCompletedOnboarding)
    }

    @Test func aReturningProviderAccountKeepsItsOnboarding() {
        let defaults = makeDefaults()
        let credential = SocialCredential(provider: .apple,
                                          userID: "apple-1",
                                          displayName: nil,
                                          email: nil)

        let first = AccountModel(defaults: defaults)
        first.signIn(with: credential)
        first.completeOnboarding()

        let returning = AccountModel(defaults: defaults)
        returning.signIn(with: credential)
        #expect(returning.hasCompletedOnboarding)
    }

    // MARK: - Albums

    @Test func oneLearnersAlbumIsNotTheOthers() {
        let defaults = makeDefaults()
        let mira = UserScope.email(address())
        let jun = UserScope.email(address())

        let hers = AppState(defaults: defaults, scope: mira)
        hers.save(WordCatalog.demoWords[0], photo: nil)
        #expect(hers.savedWords.count == 1)

        let his = AppState(defaults: defaults, scope: jun)
        #expect(his.savedWords.isEmpty)
    }

    @Test func signingOutEmptiesTheAlbumInMemory() {
        let defaults = makeDefaults()
        let album = AppState(defaults: defaults, scope: .email(address()))
        album.save(WordCatalog.demoWords[0], photo: nil)
        #expect(!album.savedWords.isEmpty)

        album.adopt(nil)
        #expect(album.savedWords.isEmpty)
        #expect(!album.isStoreOpen)
    }

    /// Settings belong to the learner too: turning romanization off is not a
    /// decision made for the next person to sign in.
    @Test func settingsDoNotCrossBetweenLearners() {
        let defaults = makeDefaults()
        let mira = UserScope.email(address())
        let jun = UserScope.email(address())

        let hers = AppState(defaults: defaults, scope: mira)
        hers.romanizationEnabled = false
        hers.dailyGoal = 8

        let his = AppState(defaults: defaults, scope: jun)
        #expect(his.romanizationEnabled)
        #expect(his.dailyGoal == AppState.defaultDailyGoal)
    }

    /// Nobody signed in: nothing is read, and nothing is written down.
    @Test func anUnscopedAlbumWritesNothingDown() {
        let album = AppState(defaults: makeDefaults(), scope: nil)
        #expect(album.save(WordCatalog.demoWords[0], photo: nil) == false)
        #expect(album.savedWords.isEmpty)
    }
}
