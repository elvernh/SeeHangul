//
//  ListenPromptButton.swift
//  SeeHangul
//
//  The whole prompt for a listening question: there is nothing to read, so the
//  play button is the question. Two controls, like Duolingo's — a large one at
//  full speed and a slow "turtle" replay under it. Sage, like every audio
//  control in the handoff.
//

import SwiftUI

struct ListenPromptButton: View {
    var isPlaying: Bool = false
    let replay: () -> Void
    /// The turtle button. `nil` hides it — a question with no slow track.
    var replaySlowly: (() -> Void)? = nil
    /// The words being read aloud. When set, a "Show text" toggle appears that
    /// reveals them and then hides them again.
    var script: String? = nil

    @State private var showsScript = false

    var body: some View {
        VStack(spacing: 12) {
            Button(action: replay) {
                VStack(spacing: 12) {
                    Image(systemName: "speaker.wave.3.fill")
                        .font(.system(size: 46, weight: .semibold))
                        .foregroundStyle(Color.bg)
                        .symbolEffect(.variableColor.iterative, isActive: isPlaying)

                    Text("TAP TO PLAY")
                        .font(AppFont.ui(11, .bold))
                        .tracking(1.1)
                        .foregroundStyle(Color.bg.opacity(0.8))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 140)
                .background(Color.sage, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            }
            .buttonStyle(.plain)
            .cardShadow()
            .accessibilityLabel("Play the word again")
            .accessibilityIdentifier("quiz.replay")

            if replaySlowly != nil || script != nil {
                HStack(spacing: 10) {
                    if let replaySlowly {
                        secondaryButton("Play slowly", systemImage: "tortoise.fill",
                                        action: replaySlowly)
                            .accessibilityLabel("Play the word slowly")
                            .accessibilityIdentifier("quiz.replaySlow")
                    }

                    if script != nil {
                        secondaryButton(showsScript ? "Hide text" : "Show text",
                                        systemImage: showsScript ? "eye.slash.fill" : "eye.fill") {
                            withAnimation(.easeOut(duration: 0.2)) { showsScript.toggle() }
                        }
                        .accessibilityLabel(showsScript ? "Hide the text" : "Show the text")
                        .accessibilityIdentifier("quiz.reveal")
                    }
                }
            }

            if showsScript, let script {
                Text(script)
                    .font(AppFont.hangul(18))
                    .foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .padding(.horizontal, 16)
                    .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private func secondaryButton(_ title: String,
                                 systemImage: String,
                                 action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .bold))
                Text(title)
                    .font(AppFont.ui(13, .bold))
            }
            .foregroundStyle(Color.sage800)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(Color.sage300, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ListenPromptButton(replay: {}, replaySlowly: {}, script: "컵이 책상 위에 있어요.")
        .padding(24)
        .background(Color.bg)
}
