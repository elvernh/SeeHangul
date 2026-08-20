//
//  MainTabView.swift
//  SeeHangul
//
//  The signed-in shell: one screen at a time under the tab bar. Scan is not a
//  tab — it raises the camera over whatever is showing.
//

import SwiftUI

struct MainTabView: View {
    var onOpenCamera: () -> Void = {}
    var onFinishSession: () -> Void = {}

    @State private var selection: AppTab = .home
    /// The album's push stack lives here so the tab bar can step aside for the
    /// word-detail screen, which the handoff lists as a bar-free flow.
    @State private var albumPath: [Word] = []

    private var showsTabBar: Bool { albumPath.isEmpty }

    var body: some View {
        Group {
            switch selection {
            case .home:
                HomeView()
            case .album:
                AlbumView(path: $albumPath, onPractice: openPractice)
            case .practice:
                ComingSoonView(title: "Practice",
                               message: "Quizzes built only from words you scanned yourself. Not built yet.",
                               // Until the quiz exists, this is the only way to
                               // reach the reward screen.
                               actionTitle: "Finish a practice session",
                               action: onFinishSession)
            case .me:
                ComingSoonView(title: "Me",
                               message: "Your stats, your streak, and the settings that follow you around the app.")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.bg.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if showsTabBar {
                TabBar(selection: $selection, onScan: onOpenCamera)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: showsTabBar)
    }

    /// "Practice this word" leaves the detail screen behind and lands on the
    /// Practice tab — one door per action, per the turn-4 navigation pass.
    private func openPractice() {
        albumPath.removeAll()
        selection = .practice
    }
}

#Preview {
    MainTabView()
        .environment(AppState())
        .environment(AccountModel())
}
