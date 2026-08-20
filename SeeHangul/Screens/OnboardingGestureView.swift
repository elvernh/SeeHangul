//
//  OnboardingGestureView.swift
//  SeeHangul
//
//  Onboarding 2 — hold, don't tap. Teaches the one gesture the app depends on,
//  then asks for the camera. The prompt lands better after the reason.
//

import SwiftUI

struct OnboardingGestureView: View {
    /// Requests camera access, then moves on whatever the answer was — a
    /// refusal is recoverable from the camera screen.
    var onAllowCamera: () async -> Void = {}

    @State private var isRequesting = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            OnboardingProgress(step: 1)

            gestureStage
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Text("Hold, don’t tap.")
                .font(AppFont.display(36))
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)

            Spacer().frame(height: 12)

            Text("Keep the shutter pressed for a second while you aim. Ssiat reads the object, says its name out loud, and drops it into your album. One object is enough to start.")
                .font(AppFont.ui(15))
                .lineSpacing(6)
                .foregroundStyle(Color.ink.opacity(0.6))
                .frame(maxWidth: 295, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)

            Spacer().frame(height: 22)

            privacyCard

            Spacer().frame(height: 22)

            Button(action: allow) {
                Text("Allow camera access")
                    .font(AppFont.ui(16, .bold))
                    .foregroundStyle(Color.neutral100)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 19)
            }
            .buttonStyle(PrimaryCapsuleButtonStyle())
            .disabled(isRequesting)
        }
        .padding(.horizontal, 26)
        .padding(.bottom, 30)
        .safeAreaPadding(.top, 26)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.bg.ignoresSafeArea())
    }

    private func allow() {
        guard !isRequesting else { return }
        isRequesting = true
        Task {
            await onAllowCamera()
            isRequesting = false
        }
    }

    // MARK: - Pieces

    /// The reticle idea: a dashed ring around Ssiat, mid-scan, naming a chair.
    private var gestureStage: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.brand.opacity(0.5),
                              style: StrokeStyle(lineWidth: 3, dash: [10, 8]))
                .padding(22)

            Circle()
                .fill(Color.accent200)
                .padding(52)

            Mascot(expression: .curious, loop: .lean, size: 200)

            Text("의자")
                .font(AppFont.hangul(17))
                .foregroundStyle(Color.bg)
                .padding(.horizontal, 15)
                .padding(.vertical, 11)
                .background(
                    UnevenRoundedRectangle(topLeadingRadius: 999,
                                           bottomLeadingRadius: 999,
                                           bottomTrailingRadius: 4,
                                           topTrailingRadius: 999,
                                           style: .continuous)
                        .fill(Color.ink)
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity,
                       alignment: .bottomTrailing)
                .padding(.trailing, 2)
                .padding(.bottom, 26)
        }
        .frame(width: 280, height: 280)
    }

    private var privacyCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.sage800)
                .frame(width: 36, height: 36)
                .background(Color.sage300, in: Circle())

            Text("Recognition runs on your phone. Nothing you point at is uploaded.")
                .font(AppFont.ui(12.5))
                .lineSpacing(4)
                .foregroundStyle(Color.ink.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

#Preview {
    OnboardingGestureView()
}
