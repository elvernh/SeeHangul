//
//  OnboardingProgress.swift
//  SeeHangul
//
//  Three 26×6 dashes at the top of every onboarding screen.
//

import SwiftUI

struct OnboardingProgress: View {
    let step: Int
    var totalSteps: Int = 3

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<totalSteps, id: \.self) { index in
                Capsule()
                    .fill(index == step ? Color.brand : Color.ink.opacity(0.14))
                    .frame(width: 26, height: 6)
            }
        }
        .animation(.easeOut(duration: 0.2), value: step)
        .accessibilityElement()
        .accessibilityLabel("Step \(step + 1) of \(totalSteps)")
    }
}

#Preview {
    VStack(spacing: 12) {
        OnboardingProgress(step: 0)
        OnboardingProgress(step: 1)
        OnboardingProgress(step: 2)
    }
    .padding()
    .background(Color.bg)
}
