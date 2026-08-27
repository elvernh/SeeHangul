//
//  GoogleOAuthTests.swift
//  SeeHangulTests
//

import Foundation
import Testing
@testable import SeeHangul

struct GoogleOAuthTests {
    private let clientID = "1234567890-abcdef.apps.googleusercontent.com"

    @Test func derivesTheReversedClientIDRedirect() {
        #expect(GoogleOAuth.redirectScheme(for: clientID) == "com.googleusercontent.apps.1234567890-abcdef")
        #expect(GoogleOAuth.redirectURI(for: clientID) == "com.googleusercontent.apps.1234567890-abcdef:/oauth2redirect")
    }

    @Test func rejectsSomethingThatIsNotAGoogleClientID() {
        #expect(GoogleOAuth.redirectScheme(for: "nonsense") == nil)
        #expect(GoogleOAuth.redirectURI(for: "") == nil)
    }

    @Test func buildsAnAuthorizationURLWithPKCE() throws {
        let pkce = PKCE(verifier: "verifier-for-the-test-that-is-long-enough-1234")
        let url = GoogleOAuth.authorizationURL(clientID: clientID,
                                               redirectURI: "com.example:/oauth2redirect",
                                               pkce: pkce,
                                               state: "state-123",
                                               nonce: "nonce-123")

        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        func value(_ name: String) -> String? { items.first { $0.name == name }?.value }

        #expect(url.host == "accounts.google.com")
        #expect(value("client_id") == clientID)
        #expect(value("response_type") == "code")
        #expect(value("scope") == "openid email profile")
        #expect(value("code_challenge") == pkce.challenge)
        #expect(value("code_challenge_method") == "S256")
        #expect(value("state") == "state-123")
        #expect(value("nonce") == "nonce-123")
        // The verifier itself must never leave the device before the exchange.
        #expect(!url.absoluteString.contains(pkce.verifier))
    }

    @Test func readsTheCodeOutOfAMatchingCallback() throws {
        let callback = URL(string: "com.example:/oauth2redirect?code=abc123&state=state-123")!
        #expect(try GoogleOAuth.authorizationCode(from: callback, state: "state-123") == "abc123")
    }

    @Test func refusesACallbackWhoseStateDoesNotMatch() {
        let callback = URL(string: "com.example:/oauth2redirect?code=abc123&state=someone-else")!
        #expect(throws: AuthError.provider("Google's reply did not match this request.")) {
            try GoogleOAuth.authorizationCode(from: callback, state: "state-123")
        }
    }

    @Test func readsADeclinedConsentAsACancellation() {
        let callback = URL(string: "com.example:/oauth2redirect?error=access_denied&state=state-123")!
        #expect(throws: AuthError.cancelled) {
            try GoogleOAuth.authorizationCode(from: callback, state: "state-123")
        }
    }

    @Test func buildsTheTokenExchangeAsAFormPost() throws {
        let request = GoogleOAuth.tokenRequest(code: "abc123",
                                               clientID: clientID,
                                               redirectURI: "com.example:/oauth2redirect",
                                               verifier: "the-verifier")
        let body = String(decoding: try #require(request.httpBody), as: UTF8.self)

        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/x-www-form-urlencoded")
        #expect(body.contains("grant_type=authorization_code"))
        #expect(body.contains("code=abc123"))
        #expect(body.contains("code_verifier=the-verifier"))
        // A public client has no secret to send.
        #expect(!body.contains("client_secret"))
    }

    // MARK: - The id_token

    /// A token the way Google returns it: claims in the payload, signature we
    /// do not re-verify because it came over TLS from the token endpoint.
    private func idToken(sub: String = "104729",
                         aud: String? = nil,
                         iss: String = "https://accounts.google.com",
                         nonce: String? = "nonce-123",
                         expiresIn: TimeInterval = 3600,
                         extra: String = "") -> String {
        var claims = """
        {"sub":"\(sub)","aud":"\(aud ?? clientID)","iss":"\(iss)",\
        "exp":\(Date.now.addingTimeInterval(expiresIn).timeIntervalSince1970)
        """
        if let nonce { claims += ",\"nonce\":\"\(nonce)\"" }
        claims += extra + "}"
        return "header." + PKCE.base64URL(Data(claims.utf8)) + ".signature"
    }

    @Test func readsTheNameAndEmailOffTheIDToken() throws {
        let token = idToken(extra: ",\"email\":\"mira@example.com\",\"name\":\"Mira Lee\",\"given_name\":\"Mira\"")

        let credential = try GoogleOAuth.credential(fromIDToken: token,
                                                    clientID: clientID,
                                                    nonce: "nonce-123")
        #expect(credential.provider == .google)
        #expect(credential.userID == "104729")
        #expect(credential.displayName == "Mira Lee")
        #expect(credential.email == "mira@example.com")
    }

    @Test func refusesAnIDTokenItCannotRead() {
        #expect(throws: AuthError.provider("Google's reply could not be read.")) {
            try GoogleOAuth.credential(fromIDToken: "not-a-jwt", clientID: clientID, nonce: "nonce-123")
        }
    }

    /// A token minted for a different OAuth client is someone else's sign-in.
    @Test func refusesAnIDTokenIssuedForAnotherApp() {
        let token = idToken(aud: "999-other.apps.googleusercontent.com")
        #expect(throws: AuthError.provider("Google's reply was issued for another app.")) {
            try GoogleOAuth.credential(fromIDToken: token, clientID: clientID, nonce: "nonce-123")
        }
    }

    @Test func refusesAnIDTokenFromAnotherIssuer() {
        let token = idToken(iss: "https://accounts.example.com")
        #expect(throws: AuthError.provider("Google's reply came from somewhere else.")) {
            try GoogleOAuth.credential(fromIDToken: token, clientID: clientID, nonce: "nonce-123")
        }
    }

    @Test func acceptsBothSpellingsOfGooglesIssuer() throws {
        let token = idToken(iss: "accounts.google.com")
        #expect(try GoogleOAuth.credential(fromIDToken: token,
                                           clientID: clientID,
                                           nonce: "nonce-123").userID == "104729")
    }

    /// The nonce ties the token to the request this device just made.
    @Test func refusesAnIDTokenAnsweringADifferentRequest() {
        #expect(throws: AuthError.provider("Google's reply did not match this request.")) {
            try GoogleOAuth.credential(fromIDToken: idToken(nonce: "someone-else"),
                                       clientID: clientID,
                                       nonce: "nonce-123")
        }
        #expect(throws: AuthError.provider("Google's reply did not match this request.")) {
            try GoogleOAuth.credential(fromIDToken: idToken(nonce: nil),
                                       clientID: clientID,
                                       nonce: "nonce-123")
        }
    }

    @Test func refusesAnExpiredIDToken() {
        let token = idToken(expiresIn: -120)
        #expect(throws: AuthError.provider("Google's reply had already expired.")) {
            try GoogleOAuth.credential(fromIDToken: token, clientID: clientID, nonce: "nonce-123")
        }
    }

    /// A minute of clock skew is allowed either way.
    @Test func toleratesASmallClockSkew() throws {
        let token = idToken(expiresIn: -30)
        #expect(try GoogleOAuth.credential(fromIDToken: token,
                                           clientID: clientID,
                                           nonce: "nonce-123").userID == "104729")
    }
}

struct PKCETests {

    @Test func theChallengeIsTheSHA256OfTheVerifier() {
        // The worked example from RFC 7636, appendix B.
        let verifier = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
        #expect(PKCE.challenge(for: verifier) == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
    }

    @Test func verifiersAreLongEnoughAndUnique() {
        let first = PKCE()
        let second = PKCE()

        #expect(first.verifier.count >= 43)
        #expect(first.verifier.count <= 128)
        #expect(first.verifier != second.verifier)
        #expect(first.method == "S256")
    }

    @Test func base64URLCarriesNoCharacterThatNeedsEscaping() {
        let encoded = PKCE.base64URL(Data((0...255).map(UInt8.init)))
        #expect(!encoded.contains("+"))
        #expect(!encoded.contains("/"))
        #expect(!encoded.contains("="))
    }

    @Test func roundTripsThroughTheURLSafeAlphabet() throws {
        let data = Data("씨앗 grows a little".utf8)
        let decoded = try #require(PKCE.decodeBase64URL(PKCE.base64URL(data)))
        #expect(decoded == data)
    }
}
