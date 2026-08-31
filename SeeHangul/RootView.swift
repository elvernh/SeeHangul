//
//  RootView.swift
//  SeeHangul
//
//  Created by Christianto Elvern Haryanto on 20/08/26.
//

import SwiftUI

struct RootView: View {
    /// Starts unscoped: until someone is signed in there is no album to read.
    @State private var album = AppState(resettingStore: LaunchFlags.resetsAlbum)
    @State private var account = AccountModel(start: LaunchFlags.accountStart,
                                             resettingAccount: LaunchFlags.resetsAccount)
    @State private var isRegistering = false
    @State private var isScanning = false
    @State private var isSplashing = LaunchFlags.showsSplash
    /// A word the scan sheet asked to open. `MainTabView` consumes it — the
    /// detail screen lives in the album's stack.
    @State private var detailWord: Word?

    var body: some View {
        Group {
            if !account.isSignedIn {
                auth
            } else if !account.hasCompletedOnboarding {
                OnboardingView(onFinish: account.completeOnboarding)
            } else {
                MainTabView(onOpenCamera: { isScanning = true },
                            detailWord: $detailWord)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: account.isSignedIn)
        .animation(.easeInOut(duration: 0.25), value: account.hasCompletedOnboarding)
        .environment(album)
        .environment(account)
        .overlay {
            if isSplashing {
                SplashView().transition(.opacity)
            }
        }
        .task { await resolveSession() }
        // The album follows whoever is signed in. Opening their store is what
        // creates the database, so this is where a new account gets its file.
        .onChange(of: account.scope) { _, scope in album.adopt(scope) }
        .fullScreenCover(isPresented: $isScanning) {
            CameraScanView(onOpenDetail: { detailWord = $0 })
                .environment(album)
        }
    }

    /// The splash plays while the stored credential is checked, then cross-fades.
    /// It never blocks: whichever finishes last — the check or the minimum hold —
    /// ends it.
    private func resolveSession() async {
        album.adopt(account.scope)
        async let verified: Void = account.verifyProviderCredential()
        async let held: Void = holdSplash()
        _ = await (verified, held)
        withAnimation(.easeInOut(duration: 0.35)) { isSplashing = false }
    }

    private func holdSplash() async {
        guard isSplashing else { return }
        try? await Task.sleep(for: SplashView.minimumHold)
    }

    /// Sign in and register are the same step of the flow: one goes to the
    /// other and back, and neither shows a tab bar.
    @ViewBuilder
    private var auth: some View {
        if isRegistering {
            RegisterView(
                onRegister: { name, email in account.register(name: name, email: email) },
                onBack: { withAnimation(.easeInOut(duration: 0.2)) { isRegistering = false } }
            )
            .transition(.move(edge: .trailing).combined(with: .opacity))
        } else {
            SignInView(
                onSignIn: { email in account.signIn(email: email) },
                onSocialSignIn: { credential in account.signIn(with: credential) },
                onRegister: { withAnimation(.easeInOut(duration: 0.2)) { isRegistering = true } }
            )
            .transition(.move(edge: .leading).combined(with: .opacity))
        }
    }
}

#Preview {
    RootView()
}
