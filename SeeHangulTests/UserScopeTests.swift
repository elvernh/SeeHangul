//
//  UserScopeTests.swift
//  SeeHangulTests
//
//  The identity every per-learner folder and defaults key hangs off.
//

import Foundation
import Testing
@testable import SeeHangul

struct UserScopeTests {

    @Test func theSameAddressIsTheSameLearner() {
        #expect(UserScope.email("mira@example.com") == UserScope.email("mira@example.com"))
    }

    /// Case and stray whitespace are how the same person types their address
    /// twice, not two people.
    @Test func caseAndSpaceAreNotPartOfTheIdentity() {
        #expect(UserScope.email("  Mira@Example.COM ") == UserScope.email("mira@example.com"))
    }

    @Test func differentAddressesAreDifferentLearners() {
        #expect(UserScope.email("mira@example.com") != UserScope.email("jun@example.com"))
    }

    /// Apple and Google hand out their own id spaces, so the same string from
    /// each is two different people.
    @Test func providersAreNamespacedAgainstEachOther() {
        #expect(UserScope.provider(.apple, userID: "001") != UserScope.provider(.google, userID: "001"))
    }

    /// A provider account is not the email account with the same address —
    /// there is no address involved at all.
    @Test func aProviderIdIsNotAnAddress() {
        #expect(UserScope.provider(.google, userID: "mira@example.com") != UserScope.email("mira@example.com"))
    }

    @Test func nothingToIdentifyIsNoScope() {
        #expect(UserScope.email("") == nil)
        #expect(UserScope.email("   ") == nil)
        #expect(UserScope.provider(.apple, userID: "") == nil)
    }

    /// The id goes into a file path and a defaults key, so it has to be a
    /// digest — not the learner's address written onto the disk.
    @Test func theIdIsADigestAndNotTheAddress() throws {
        let scope = try #require(UserScope.email("mira@example.com"))
        #expect(!scope.id.contains("mira"))
        #expect(!scope.id.contains("@"))
        #expect(scope.id.count == 64)
        // `allSatisfy` is `rethrows`, which `#expect` cannot expand — count instead.
        #expect(scope.id.filter(\.isHexDigit).count == scope.id.count)
    }

    @Test func aKeyIsNamespacedByTheLearner() throws {
        let mira = try #require(UserScope.email("mira@example.com"))
        let jun = try #require(UserScope.email("jun@example.com"))
        #expect(mira.key("dailyGoal") != jun.key("dailyGoal"))
        #expect(mira.key("dailyGoal").hasSuffix("dailyGoal"))
    }
}
