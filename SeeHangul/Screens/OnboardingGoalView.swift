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
                    GoalRow(goal: goal,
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

            NudgeSwitch(isOn: isOn)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

/// One of the three goal rows. Selection is the whole row, not just the dot.
private struct GoalRow: View {
    let goal: Int
    let isSelected: Bool
    let select: () -> Void

    private var subtitle: String {
        switch goal {
        case 3: "A minute. Good for busy weeks."
        case 8: "Serious. Expect to hunt for them."
        default: "The default. About two minutes."
        }
    }

    private var tint: Color { isSelected ? .accent700 : .ink }

    var body: some View {
        Button(action: select) {
            HStack(spacing: 14) {
                Circle()
                    .strokeBorder(tint, lineWidth: 2.75)
                    .background(Circle().fill(isSelected ? tint : .clear))
                    .frame(width: 22, height: 22)

                VStack(alignment: .leading, spacing: 5) {
                    Text("\(goal) objects a day")
                        .font(AppFont.ui(15, .bold))
                    Text(subtitle)
                        .font(AppFont.ui(12.5))
                        .opacity(0.62)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundStyle(tint)
            .padding(.horizontal, 18)
            .padding(.vertical, 17)
            .background(isSelected ? Color.accent200 : Color.neutral100,
                        in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.brand, lineWidth: isSelected ? 2.75 : 0)
            }
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.15), value: isSelected)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// 52×30 capsule track with a 24pt `bg` knob — the designed switch, since
/// `Toggle` cannot carry these two colours.
private struct NudgeSwitch: View {
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            Capsule()
                .fill(isOn ? Color.sage : Color.ink.opacity(0.14))
                .frame(width: 52, height: 30)
                .overlay(alignment: isOn ? .trailing : .leading) {
                    Circle()
                        .fill(Color.bg)
                        .frame(width: 24, height: 24)
                        .padding(3)
                }
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.2), value: isOn)
        .accessibilityLabel("Evening nudge")
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
    }
}

#Preview {
    OnboardingGoalView()
        .environment(AppState())
}
