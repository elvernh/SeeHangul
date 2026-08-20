//
//  GoogleOAuth.swift
//  SeeHangul
//
//  The pure half of Google sign-in: the URLs, the form bodies and the id_token
//  claims. `GoogleAuthService` does the talking; everything here is testable
//  without a network or a browser.
//

import Foundation

enum GoogleOAuth {
    static let authorizationEndpoint = URL(string: "https://accounts.google.com/o/oauth2/v2/auth")!
    static let tokenEndpoint = URL(string: "https://oauth2.googleapis.com/token")!
    /// `openid` for the id_token, the other two for the name and email on it.
    static let scopes = ["openid", "email", "profile"]

    /// An iOS OAuth client redirects back through its own reversed client id.
    static func redirectScheme(for clientID: String) -> String? {
        let suffix = ".apps.googleusercontent.com"
        guard clientID.hasSuffix(suffix) else { return nil }
        return "com.googleusercontent.apps." + String(clientID.dropLast(suffix.count))
    }

    static func redirectURI(for clientID: String) -> String? {
        redirectScheme(for: clientID).map { $0 + ":/oauth2redirect" }
    }

    static func authorizationURL(clientID: String,
                                 redirectURI: String,
                                 pkce: PKCE,
                                 state: String) -> URL {
        var components = URLComponents(url: authorizationEndpoint, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: scopes.joined(separator: " ")),
            URLQueryItem(name: "code_challenge", value: pkce.challenge),
            URLQueryItem(name: "code_challenge_method", value: pkce.method),
            URLQueryItem(name: "state", value: state),
        ]
        return components.url!
    }

    /// The authorization code, once the callback URL has been checked against
    /// the state we sent. A mismatch means the response is not ours.
    static func authorizationCode(from callback: URL, state: String) throws -> String {
        let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ name: String) -> String? {
            items.first { $0.name == name }?.value
        }

        if let error = value("error") {
            throw error == "access_denied" ? AuthError.cancelled : AuthError.provider("Google returned \(error).")
        }
        guard value("state") == state else {
            throw AuthError.provider("Google's reply did not match this request.")
        }
        guard let code = value("code") else {
            throw AuthError.provider("Google's reply carried no authorization code.")
        }
        return code
    }

    static func tokenRequest(code: String,
                             clientID: String,
                             redirectURI: String,
                             verifier: String) -> URLRequest {
        var request = URLRequest(url: tokenEndpoint)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        var form = URLComponents()
        form.queryItems = [
            URLQueryItem(name: "grant_type", value: "authorization_code"),
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "code_verifier", value: verifier),
        ]
        request.httpBody = form.percentEncodedQuery.map { Data($0.utf8) }
        return request
    }

    /// The id_token is a JWT. It arrives over TLS straight from Google's token
    /// endpoint, so the payload is read without re-verifying the signature —
    /// exactly what Google's own documentation allows for this hop.
    static func credential(fromIDToken token: String) throws -> SocialCredential {
        let segments = token.split(separator: ".")
        guard segments.count == 3,
              let payload = PKCE.decodeBase64URL(String(segments[1])),
              let claims = try? JSONDecoder().decode(IDTokenClaims.self, from: payload)
        else {
            throw AuthError.provider("Google's reply could not be read.")
        }

        return SocialCredential(provider: .google,
                                userID: claims.sub,
                                displayName: claims.name ?? claims.givenName,
                                email: claims.email)
    }

    private struct IDTokenClaims: Decodable {
        let sub: String
        let email: String?
        let name: String?
        let givenName: String?

        enum CodingKeys: String, CodingKey {
            case sub, email, name
            case givenName = "given_name"
        }
    }

    struct TokenResponse: Decodable {
        let idToken: String

        enum CodingKeys: String, CodingKey {
            case idToken = "id_token"
        }
    }
}
