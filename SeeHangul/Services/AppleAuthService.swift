//
//  AppleAuthService.swift
//  SeeHangul
//
//  Sign in with Apple. The button is ours — see `ProviderCapsuleButton` — so the
//  authorization request is run here rather than by `SignInWithAppleButton`.
//

import AuthenticationServices
import Foundation

@MainActor
final class AppleAuthService: NSObject {
    private var continuation: CheckedContinuation<SocialCredential, Error>?

    func signIn() async throws -> SocialCredential {
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self

        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            controller.performRequests()
        }
    }

    private func finish(_ result: Result<SocialCredential, Error>) {
        continuation?.resume(with: result)
        continuation = nil
    }

    nonisolated static func credential(from authorization: ASAuthorization) throws -> SocialCredential {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            throw AuthError.provider("Apple returned an unexpected credential.")
        }

        // The name comes back on the first authorization only, so a re-sign-in
        // legitimately carries none.
        let name = credential.fullName.flatMap {
            PersonNameComponentsFormatter().string(from: $0)
        }

        return SocialCredential(provider: .apple,
                                userID: credential.user,
                                displayName: name,
                                email: credential.email)
    }

    /// Apple keeps the authorization on the device, so a launch can ask whether
    /// the learner has since revoked it in Settings.
    nonisolated static func isStillAuthorized(userID: String) async -> Bool {
        await withCheckedContinuation { continuation in
            ASAuthorizationAppleIDProvider().getCredentialState(forUserID: userID) { state, _ in
                continuation.resume(returning: state == .authorized)
            }
        }
    }

    /// Apple reports both "this build carries no applesignin entitlement" and
    /// "nobody is signed in on this device" as `.unknown`, so the message names
    /// both. `docs/auth-setup.md` carries the check for each.
    nonisolated static func translate(_ error: Error) -> Error {
        guard let error = error as? ASAuthorizationError else { return error }
        switch error.code {
        case .canceled: return AuthError.cancelled
        case .unknown: return AuthError.missingCapability
        case .notHandled, .failed, .invalidResponse:
            return AuthError.provider("Apple could not complete the sign-in. Try again.")
        default:
            return AuthError.provider(error.localizedDescription)
        }
    }
}

extension AppleAuthService: ASAuthorizationControllerDelegate {
    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithAuthorization authorization: ASAuthorization) {
        do {
            finish(.success(try Self.credential(from: authorization)))
        } catch {
            finish(.failure(error))
        }
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithError error: Error) {
        finish(.failure(Self.translate(error)))
    }
}

extension AppleAuthService: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        PresentationAnchor.current()
    }
}
