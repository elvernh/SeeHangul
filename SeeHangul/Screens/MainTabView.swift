//
//  MainTabView.swift
//  SeeHangul
//
//  The signed-in shell: one screen at a time under the tab bar. Scan is not a
//  tab — it raises the camera over whatever is showing.
//

import SwiftUI

struct MainTabView: View {
    @Environment(AppState.self) private var album

    var onOpenCamera: () -> Void = {}

    @State private var selection: AppTab = .home
    /// The album's push stack lives here so the tab bar can step aside for the
    /// word-detail screen, which the handoff lists as a bar-free flow.
    @State private var albumPath: [Word] = []
    @State private var reward: RewardSession?

    /// Practice and Word detail are focused flows: they carry their own exit.
    private var showsTabBar: Bool { albumPath.isEmpty && selection != .practice }

    var body: some View {
        Group {
            switch selection {
            case .home:
                HomeView()
            case .album:
                AlbumView(path: $albumPath, onPractice: openPractice)
            case .practice:
                PracticeView(onClose: { selection = .home },
                             onFinish: finish,
                             onScan: onOpenCamera)
                .id(reward == nil)
            case .me:
                ProfileView()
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
        .fullScreenCover(item: $reward) { session in
            RewardView(result: session.result,
                       onSeeAlbum: {
                           reward = nil
                           selection = .album
                       },
                       onScanAgain: {
                           reward = nil
                           selection = .home
                           onOpenCamera()
                       })
            .onAppear { album.finish(session.result, answers: session.answers) }
        }
    }

    /// "Practice this word" leaves the detail screen behind and lands on the
    /// Practice tab — one door per action, per the turn-4 navigation pass.
    private func openPractice() {
        albumPath.removeAll()
        selection = .practice
    }

    /// The session is over: attach whatever sticker the learner has earned but
    /// not yet been shown, and raise the reward.
    private func finish(_ result: SessionResult, answers: [QuizAnswer]) {
        var earned = result
        earned.sticker = album.pendingSticker
        reward = RewardSession(result: earned, answers: answers)
    }

    /// One finished session, waiting to be celebrated.
    private struct RewardSession: Identifiable {
        let id = UUID()
        var result: SessionResult
        var answers: [QuizAnswer]
    }
}

#Preview {
    MainTabView()
        .environment(AppState())
        .environment(AccountModel())
}
