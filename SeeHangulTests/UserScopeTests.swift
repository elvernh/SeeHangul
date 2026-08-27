//
//  UserScopeTests.swift
//  SeeHangulTests
//

import Foundation
import Testing
@testable import SeeHangul

struct UserScopeTests {

    @Test func theSameProviderAccountAlwaysGetsTheSameScope() {
        #expect(UserScope.provider(.apple, userID: "001.abc") == UserScope.provider(.apple, userID: "001.abc"))
    }

    @Test func twoProviderAccountsGetDifferentScopes() {
        #expect(UserScope.provider(.apple, userID: "001.abc") != UserScope.provider(.apple, userID: "001.xyz"))
    }

    /// Apple's identifiers and Google's `sub` are separate namespaces, so the
    /// same string from each is not the same learner.
    @Test func theTwoProvidersCannotCollide() {
        #expect(UserScope.provider(.apple, userID: "12345") != UserScope.provider(.google, userID: "12345"))
    }

    @Test func anEmailIsTheSameLearnerWhateverTheCasing() {
        #expect(UserScope.email(" Mira@Example.com ") == UserScope.email("mira@example.com"))
    }

    @Test func twoAddressesAreTwoLearners() {
        #expect(UserScope.email("mira@example.com") != UserScope.email("jun@example.com"))
    }

    @Test func hasNoScopeWithoutAnIdentity() {
        #expect(UserScope.email("   ") == nil)
        #expect(UserScope.provider(.google, userID: "") == nil)
    }

    /// The id ends up in a file path and a defaults key, and it must not carry
    /// the address it came from.
    @Test func theIDIsAnOpaqueHexDigest() throws {
        let scope: UserScope = try #require(UserScope.email("mira@example.com"))
        let id = scope.id
        let isHex = id.range(of: "^[0-9a-f]{32}$", options: .regularExpression) != nil
        #expect(isHex, "\(id) should be a 32-character hex digest")
        #expect(!id.contains("mira"))
    }

    @Test func keysAreNamespacedByLearner() throws {
        let mira: UserScope = try #require(UserScope.email("mira@example.com"))
        let jun: UserScope = try #require(UserScope.email("jun@example.com"))
        #expect(mira.key("dailyGoal") != jun.key("dailyGoal"))
        #expect(mira.key("dailyGoal") != "dailyGoal")
    }
}
