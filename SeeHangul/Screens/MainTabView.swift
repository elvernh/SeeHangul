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
    /// A word the scan sheet asked to open, cleared once it has been pushed.
    /// The album owns the detail screen, so opening one means landing there.
    @Binding var detailWord: Word?

    @State private var selection: AppTab = .home
    /// The album's push stack lives here so the tab bar can step aside for the
    /// word-detail screen, which the handoff lists as a bar-free flow.
    @State private var albumPath: [Word] = []
    @State private var reward: RewardSession?
    @State private var session: PracticeDrill?
    /// Set alongside `session` when it was raised from one word's node on the
    /// room path — that session is about this word, not the whole album.
    @State private var focusWord: Word?

    /// A running quiz and Word detail are focused flows. The Practice menu is
    /// still a tab destination, so its tab bar remains visible.
    private var showsTabBar: Bool { albumPath.isEmpty && (selection != .practice || session == nil) }

    var body: some View {
        Group {
            switch selection {
            case .home:
                HomeView(onStart: { drill, word in
                    session = drill
                    focusWord = word
                    selection = .practice
                })
            case .album:
                AlbumView(path: $albumPath, onPractice: openPractice)
            case .practice:
                Group {
                    if let drill = session {
                        PracticeView(drill: drill,
                                     focusWord: focusWord,
                                     onClose: { session = nil; focusWord = nil },
                                     onFinish: finish,
                                     onScan: onOpenCamera)
                            .transition(.opacity)
                    } else {
                        PracticeMenuView(onPick: { session = $0; focusWord = nil },
                                         onScan: onOpenCamera)
                            .transition(.opacity)
                    }
                }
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
        .animation(.easeInOut(duration: 0.2), value: session)
        .onChange(of: detailWord) { _, word in
            guard let word else { return }
            openDetail(word)
        }
        .fullScreenCover(item: $reward) { rew in
            RewardView(result: rew.result,
                       onSeeAlbum: {
                           reward = nil
                           session = nil
                           focusWord = nil
                           selection = .album
                       },
                       onScanAgain: {
                           reward = nil
                           session = nil
                           focusWord = nil
                           selection = .home
                           onOpenCamera()
                       })
            .onAppear { album.finish(rew.result, answers: rew.answers) }
        }
    }

    /// The scan sheet asked for a word's detail screen: land on the album and
    /// push it, replacing whatever was already on that stack.
    private func openDetail(_ word: Word) {
        session = nil
        focusWord = nil
        selection = .album
        albumPath = [word]
        detailWord = nil
    }

    /// "Practice this word" leaves the detail screen behind and lands on the
    /// Practice tab — one door per action, per the turn-4 navigation pass.
    private func openPractice() {
        albumPath.removeAll()
        selection = .practice
        session = nil
        focusWord = nil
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
    MainTabView(detailWord: .constant(nil))
        .environment(AppState())
        .environment(AccountModel())
}
