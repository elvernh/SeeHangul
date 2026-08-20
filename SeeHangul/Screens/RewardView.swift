//
//  RewardView.swift
//  SeeHangul
//
//  Screen 8 — Results / XP reward. Full-bleed accent ground, the mascot at its
//  proudest, and the one moment the app hands something back.
//

import SwiftUI

struct RewardView: View {
    var result: SessionResult
    var onSeeAlbum: () -> Void = {}
    var onScanAgain: () -> Void = {}

    /// Held back one beat so the pill and the chip land after the mascot does.
    @State private var hasLanded = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 12)

            stage

            Text("잘했어요!")
                .font(AppFont.hangul(36))
                .foregroundStyle(Color.neutral100)
                .padding(.top, 18)

            Text(result.title)
                .font(AppFont.display(26))
                .foregroundStyle(Color.neutral100)
                .padding(.top, 6)

            Text(result.summary)
                .font(AppFont.ui(14))
                .foregroundStyle(Color.neutral100.opacity(0.78))
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.top, 10)

            if let sticker = result.sticker {
                stickerChip(sticker)
                    .padding(.top, 18)
                    .opacity(hasLanded ? 1 : 0)
                    .offset(y: hasLanded ? 0 : 8)
            }

            Spacer(minLength: 24)

            actions
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.brand.ignoresSafeArea())
        .task {
            guard !hasLanded else { return }
            try? await Task.sleep(for: .milliseconds(280))
            withAnimation(.easeOut(duration: 0.35)) { hasLanded = true }
        }
    }

    // MARK: - Stage

    private var stage: some View {
        ZStack {
            Circle()
                .fill(Color.bg.opacity(0.2))
                .padding(16)

            Mascot(expression: .proud, loop: .jump, size: 220)
        }
        .frame(width: 250, height: 250)
        .overlay(alignment: .bottomTrailing) {
            xpPill
                .opacity(hasLanded ? 1 : 0)
                .scaleEffect(hasLanded ? 1 : 0.8)
        }
    }

    private var xpPill: some View {
        Text("+\(result.xpEarned) XP")
            .font(AppFont.ui(14, .bold))
            .foregroundStyle(Color.bg)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color.sage, in: Capsule())
            .accessibilityLabel("\(result.xpEarned) XP earned")
    }

    // MARK: - Sticker

    private func stickerChip(_ sticker: SessionResult.Sticker) -> some View {
        HStack(spacing: 10) {
            Text(sticker.glyph)
                .font(AppFont.hangul(15))
                .foregroundStyle(Color.ink)
                .frame(width: 26, height: 26)
                .background(Color.bg, in: Circle())

            Text(sticker.label)
                .font(AppFont.ui(13, .semibold))
                .foregroundStyle(Color.neutral100)
        }
        .padding(.leading, 8)
        .padding(.trailing, 16)
        .padding(.vertical, 8)
        .background(Color.ink.opacity(0.22), in: Capsule())
    }

    // MARK: - Actions

    private var actions: some View {
        VStack(spacing: 4) {
            Button(action: onSeeAlbum) {
                Text("See your album")
                    .font(AppFont.ui(16, .bold))
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 19)
            }
            .buttonStyle(.onAccent)

            Button(action: onScanAgain) {
                Text("Scan one more")
                    .font(AppFont.ui(14, .semibold))
                    .foregroundStyle(Color.neutral100.opacity(0.75))
                    .padding(.vertical, 14)
            }
        }
        .padding(.bottom, 8)
    }
}

#Preview("Clean sweep") {
    RewardView(result: SessionResult(correct: 3,
                                     total: 3,
                                     sticker: .init(glyph: "한", room: "Kitchen", collected: 5, total: 5)))
}

#Preview("Partial") {
    RewardView(result: SessionResult(correct: 2, total: 3, sticker: nil))
}
