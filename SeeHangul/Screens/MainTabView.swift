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

    var body: some View {
        Group {
            switch selection {
            case .home:
                HomeView()
            case .album:
                ComingSoonView(title: "Album",
                               message: "Every word you scan will live here, grouped by the room you found it in.")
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
            TabBar(selection: $selection, onScan: onOpenCamera)
        }
    }
}

#Preview {
    MainTabView()
        .environment(AppState())
        .environment(AccountModel())
}
