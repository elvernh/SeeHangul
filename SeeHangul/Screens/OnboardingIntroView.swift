//
//  OnboardingIntroView.swift
//  SeeHangul
//
//  Onboarding 1 — meet Ssiat. What the app is, in one sentence.
//  Sign-in already happened, so the only way forward is the primary button.
//

import SwiftUI

struct OnboardingIntroView: View {
    var onContinue: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            OnboardingProgress(step: 0)

            mascotStage
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Text("안녕! I’m Ssiat.")
                .font(AppFont.display(40))
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)

            Spacer().frame(height: 12)

            Text("Point your camera at anything around you. I’ll tell you its Korean name, keep it in your album, and grow a little every time you learn one.")
                .font(AppFont.ui(15))
                .lineSpacing(6)
                .foregroundStyle(Color.ink.opacity(0.6))
                .frame(maxWidth: 290, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)

            Spacer().frame(height: 26)

            Button(action: onContinue) {
                Text("Show me how")
                    .font(AppFont.ui(16, .bold))
                    .foregroundStyle(Color.neutral100)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 19)
            }
            .buttonStyle(PrimaryCapsuleButtonStyle())
        }
        .padding(.horizontal, 26)
        .padding(.bottom, 30)
        // Content clears the status bar by ~82pt on a modern iPhone without
        // hard-coding the inset.
        .safeAreaPadding(.top, 26)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.bg.ignoresSafeArea())
    }

    private var mascotStage: some View {
        ZStack {
            Circle()
                .fill(Color.accent200)
                .padding(14)

            Mascot(expression: .happy, loop: .bob, size: 240, wave: true)
        }
        .frame(width: 280, height: 280)
    }
}

#Preview {
    OnboardingIntroView()
}
