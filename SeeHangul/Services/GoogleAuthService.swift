//
//  GoogleAuthService.swift
//  SeeHangul
//
//  Google sign-in over `ASWebAuthenticationSession` and PKCE — the flow Google
//  documents for native apps. No SDK: the session owns the callback scheme, so
//  nothing has to be registered in the Info.plist either.
//

import AuthenticationServices
import Foundation
import UIKit

@MainActor
final class GoogleAuthService: NSObject {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    /// Keeps the web session alive for the length of the sign-in.
    private var webSession: ASWebAuthenticationSession?

    func signIn() async throws -> SocialCredential {
        guard let clientID = AuthConfig.googleClientID,
              let scheme = GoogleOAuth.redirectScheme(for: clientID),
              let redirectURI = GoogleOAuth.redirectURI(for: clientID)
        else { throw AuthError.notConfigured(.google) }

        let pkce = PKCE()
        let state = PKCE.makeVerifier(byteCount: 16)
        let nonce = PKCE.makeVerifier(byteCount: 16)
        let url = GoogleOAuth.authorizationURL(clientID: clientID,
                                               redirectURI: redirectURI,
                                               pkce: pkce,
                                               state: state,
                                               nonce: nonce)

        let callback = try await authorize(url: url, callbackScheme: scheme)
        let code = try GoogleOAuth.authorizationCode(from: callback, state: state)

        return try await exchange(code: code,
                                  clientID: clientID,
                                  redirectURI: redirectURI,
                                  verifier: pkce.verifier,
                                  nonce: nonce)
    }

    private func authorize(url: URL, callbackScheme: String) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(url: url,
                                                    callbackURLScheme: callbackScheme) { callback, error in
                if let callback {
                    continuation.resume(returning: callback)
                } else if let error = error as? ASWebAuthenticationSessionError,
                          error.code == .canceledLogin {
                    continuation.resume(throwing: AuthError.cancelled)
                } else {
                    continuation.resume(throwing: error ?? AuthError.provider("Google sign-in ended early."))
                }
                self.webSession = nil
            }
            session.presentationContextProvider = self
            // Reuse the Safari session so an already signed-in learner is not
            // asked for their password again.
            session.prefersEphemeralWebBrowserSession = false
            webSession = session

            if !session.start() {
                webSession = nil
                continuation.resume(throwing: AuthError.provider("Google sign-in could not be opened."))
            }
        }
    }

    private func exchange(code: String,
                          clientID: String,
                          redirectURI: String,
                          verifier: String,
                          nonce: String) async throws -> SocialCredential {
        let request = GoogleOAuth.tokenRequest(code: code,
                                               clientID: clientID,
                                               redirectURI: redirectURI,
                                               verifier: verifier)
        let (data, response) = try await session.data(for: request)

        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw AuthError.provider("Google refused the sign-in. Try again.")
        }
        guard let token = try? JSONDecoder().decode(GoogleOAuth.TokenResponse.self, from: data) else {
            throw AuthError.provider("Google's reply could not be read.")
        }
        return try GoogleOAuth.credential(fromIDToken: token.idToken,
                                          clientID: clientID,
                                          nonce: nonce)
    }
}

extension GoogleAuthService: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        PresentationAnchor.current()
    }
}

/// Both providers need a window to hang their sheet on.
enum PresentationAnchor {
    @MainActor
    static func current() -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.first { $0.activationState == .foregroundActive }?.keyWindow
            ?? scenes.first?.keyWindow
        return window ?? ASPresentationAnchor()
    }
}
