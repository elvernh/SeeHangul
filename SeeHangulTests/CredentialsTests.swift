//
//  CredentialsTests.swift
//  SeeHangulTests
//

import Testing
@testable import SeeHangul

struct CredentialsTests {

    @Test func acceptsOrdinaryAddresses() {
        #expect(Credentials.isValidEmail("mira@example.com"))
        #expect(Credentials.isValidEmail("mira.lee+scan@mail.co.uk"))
    }

    @Test func rejectsMalformedAddresses() {
        #expect(!Credentials.isValidEmail(""))
        #expect(!Credentials.isValidEmail("mira"))
        #expect(!Credentials.isValidEmail("mira@example"))
        #expect(!Credentials.isValidEmail("@example.com"))
        #expect(!Credentials.isValidEmail("mira@example."))
        #expect(!Credentials.isValidEmail("mi ra@example.com"))
        #expect(!Credentials.isValidEmail("a@b@example.com"))
    }

    @Test func aNameOfOnlyWhitespaceIsNotAName() {
        #expect(Credentials.isValidName("Mira"))
        #expect(!Credentials.isValidName("   "))
        #expect(!Credentials.isValidName(""))
    }

    @Test func strengthTracksLengthAndVariety() {
        #expect(PasswordStrength("") == .none)
        #expect(PasswordStrength("short") == .weak)
        #expect(PasswordStrength("abcdefgh") == .ok)
        #expect(PasswordStrength("abcdefg1") == .good)
        #expect(PasswordStrength("abcdefghijkl") == .good)
    }

    @Test func onlyEightCharactersOrMoreCanBeSubmitted() {
        #expect(!PasswordStrength("").isAcceptable)
        #expect(!PasswordStrength("abcdefg").isAcceptable)
        #expect(PasswordStrength("abcdefgh").isAcceptable)
    }

    @Test func theMeterFillsOneSegmentPerLevel() {
        #expect(PasswordStrength("").filledSegments == 0)
        #expect(PasswordStrength("short").filledSegments == 1)
        #expect(PasswordStrength("abcdefgh").filledSegments == 2)
        #expect(PasswordStrength("abcdefg1").filledSegments == 3)
    }
}
