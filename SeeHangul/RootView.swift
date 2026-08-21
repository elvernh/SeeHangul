//
//  RootView.swift
//  SeeHangul
//
//  Created by Christianto Elvern Haryanto on 20/08/26.
//

import SwiftUI

struct RootView: View {
    @State private var album = AppState(resettingStore: LaunchFlags.resetsAlbum)
    @State private var account = AccountModel(start: LaunchFlags.accountStart,
                                             resettingAccount: LaunchFlags.resetsAccount)
    @State private var isRegistering = false
    @State private var isScanning = false
    @State private var reward: SessionResult?

    var body: some View {
        Group {
            if !account.isSignedIn {
                auth
            } else if !account.hasCompletedOnboarding {
                OnboardingView(onFinish: account.completeOnboarding)
            } else {
                MainTabView(
                    onOpenCamera: { isScanning = true },
                    onFinishSession: { reward = .demo }
                )
            }
        }
        .animation(.easeInOut(duration: 0.25), value: account.isSignedIn)
        .animation(.easeInOut(duration: 0.25), value: account.hasCompletedOnboarding)
        .environment(album)
        .environment(account)
        .task { await account.verifyProviderCredential() }
        .fullScreenCover(isPresented: $isScanning) {
            CameraScanView()
                .environment(album)
        }
        .fullScreenCover(item: $reward) { result in
            RewardView(result: result,
                       onSeeAlbum: { reward = nil },
                       onScanAgain: {
                           reward = nil
                           isScanning = true
                       })
            .onAppear { album.finish(result, answers: []) }
        }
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
