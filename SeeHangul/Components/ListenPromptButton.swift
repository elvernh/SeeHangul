//
//  ListenPromptButton.swift
//  SeeHangul
//
//  The whole prompt for a listening question: there is nothing to read, so the
//  play button is the question. Sage, like every audio control in the handoff.
//

import SwiftUI

struct ListenPromptButton: View {
    var isPlaying: Bool = false
    let replay: () -> Void

    var body: some View {
        Button(action: replay) {
            VStack(spacing: 14) {
                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: 54, weight: .semibold))
                    .foregroundStyle(Color.bg)
                    .symbolEffect(.variableColor.iterative, isActive: isPlaying)

                Text("TAP TO HEAR IT AGAIN")
                    .font(AppFont.ui(11, .bold))
                    .tracking(1.1)
                    .foregroundStyle(Color.bg.opacity(0.8))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 184)
            .background(Color.sage, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .buttonStyle(.plain)
        .cardShadow()
        .accessibilityLabel("Play the word again")
        .accessibilityIdentifier("quiz.replay")
    }
}

#Preview {
    ListenPromptButton {}
        .padding(24)
        .background(Color.bg)
}
