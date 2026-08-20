//
//  SignInModel.swift
//  SeeHangul
//
//  What the sign-in screen needs beyond its two text fields: which provider is
//  mid-flight, and what to say when one of them fails.
//

import Foundation
import Observation

@MainActor
@Observable
final class SignInModel {
    /// Non-nil while a provider sheet is up; the other buttons stay disabled.
    private(set) var busyProvider: AuthProvider?
    var errorMessage: String?

    var isBusy: Bool { busyProvider != nil }

    var isShowingError: Bool {
        get { errorMessage != nil }
        set { if !newValue { errorMessage = nil } }
    }

    private let apple: AppleAuthService
    private let google: GoogleAuthService

    init(apple: AppleAuthService? = nil, google: GoogleAuthService? = nil) {
        self.apple = apple ?? AppleAuthService()
        self.google = google ?? GoogleAuthService()
    }

    func continueWithApple(then accept: (SocialCredential) -> Void) async {
        await run(.apple, accept: accept) { try await self.apple.signIn() }
    }

    func continueWithGoogle(then accept: (SocialCredential) -> Void) async {
        await run(.google, accept: accept) { try await self.google.signIn() }
    }

    /// One provider sheet at a time, and a cancelled one leaves no trace.
    private func run(_ provider: AuthProvider,
                     accept: (SocialCredential) -> Void,
                     signIn: () async throws -> SocialCredential) async {
        guard busyProvider == nil else { return }
        busyProvider = provider
        defer { busyProvider = nil }

        do {
            accept(try await signIn())
        } catch {
            report(error)
        }
    }

    /// A cancelled sheet is an answer, not a failure — nothing is shown for it.
    private func report(_ error: Error) {
        guard (error as? AuthError) != .cancelled else { return }
        errorMessage = error.localizedDescription
    }
}
