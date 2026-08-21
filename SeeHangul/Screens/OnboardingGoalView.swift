//
//  OnboardingGoalView.swift
//  SeeHangul
//
//  Onboarding 3 — daily goal. The streak needs a number the learner chose
//  themselves, plus one opt-in reminder.
//

import SwiftUI

struct OnboardingGoalView: View {
    @Environment(AppState.self) private var album

    var onStart: () async -> Void = {}

    @State private var isStarting = false

    var body: some View {
        @Bindable var album = album

        VStack(alignment: .leading, spacing: 0) {
            OnboardingProgress(step: 2)

            Spacer().frame(height: 34)

            Text("How many a day?")
                .font(AppFont.display(36))
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)

            Spacer().frame(height: 12)

            Text("Hitting your goal keeps the streak alive. You can change it any time in your profile.")
                .font(AppFont.ui(15))
                .lineSpacing(6)
                .foregroundStyle(Color.ink.opacity(0.6))
                .frame(maxWidth: 290, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)

            Spacer().frame(height: 24)

            VStack(spacing: 10) {
                ForEach(AppState.dailyGoalOptions, id: \.self) { goal in
                    GoalOptionRow(goal: goal,
                                  isSelected: album.dailyGoal == goal,
                                  select: { album.dailyGoal = goal })
                }
            }

            Spacer().frame(height: 20)

            nudgeCard(isOn: $album.eveningNudgeEnabled)

            Spacer(minLength: 20)

            Button(action: start) {
                Text("Start learning")
                    .font(AppFont.ui(16, .bold))
                    .foregroundStyle(Color.neutral100)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 19)
            }
            .buttonStyle(PrimaryCapsuleButtonStyle())
            .disabled(isStarting)
        }
        .padding(.horizontal, 26)
        .padding(.bottom, 30)
        .safeAreaPadding(.top, 26)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.bg.ignoresSafeArea())
    }

    private func start() {
        guard !isStarting else { return }
        isStarting = true
        Task {
            await onStart()
            isStarting = false
        }
    }

    private func nudgeCard(isOn: Binding<Bool>) -> some View {
        HStack(spacing: 14) {
            Mascot(expression: .sleepy, loop: .breathe, size: 64)

            VStack(alignment: .leading, spacing: 5) {
                Text("Evening nudge")
                    .font(AppFont.ui(14, .bold))
                    .foregroundStyle(Color.ink)
                Text("One reminder at 8pm if you haven’t scanned")
                    .font(AppFont.ui(12))
                    .lineSpacing(3)
                    .foregroundStyle(Color.ink.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            DesignSwitch(isOn: isOn, label: "Evening nudge")
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

#Preview {
    OnboardingGoalView()
        .environment(AppState())
}
