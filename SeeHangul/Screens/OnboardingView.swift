//
//  OnboardingView.swift
//  SeeHangul
//
//  The three onboarding screens as one flow: meet Ssiat → the hold gesture and
//  the camera permission → the daily goal. Auth already happened.
//

import SwiftUI

struct OnboardingView: View {
    @Environment(AppState.self) private var album

    var onFinish: () -> Void = {}

    @State private var step: Step = .intro

    enum Step: Int { case intro, gesture, goal }

    var body: some View {
        ZStack {
            switch step {
            case .intro:
                OnboardingIntroView(onContinue: { advance(to: .gesture) })
            case .gesture:
                OnboardingGestureView(onAllowCamera: {
                    await CameraPermission.request()
                    advance(to: .goal)
                })
            case .goal:
                OnboardingGoalView(onStart: finish)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: step)
        .transition(.opacity)
    }

    private func advance(to next: Step) {
        withAnimation(.easeInOut(duration: 0.25)) { step = next }
    }

    /// The nudge only asks for notifications when the learner left it on.
    private func finish() async {
        if album.eveningNudgeEnabled {
            let granted = await EveningNudge.enable()
            if !granted { album.eveningNudgeEnabled = false }
        } else {
            EveningNudge.disable()
        }
        onFinish()
    }
}

#Preview {
    OnboardingView()
        .environment(AppState())
}
