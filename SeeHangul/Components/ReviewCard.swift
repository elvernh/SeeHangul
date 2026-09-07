//
//  ReviewCard.swift
//  SeeHangul
//
//  "Today's review" — the practice menu's one loud card. Sage ground, a ring
//  showing how much of the album is still fading, and the button that starts
//  the mixed session.
//

import SwiftUI

struct ReviewCard: View {
    let dueCount: Int
    let totalCount: Int
    /// Out of hearts — the card stays put but the button won't start a round.
    var isLocked: Bool = false
    let start: () -> Void

    /// The fraction of the album still short of mastery.
    private var fraction: Double {
        guard totalCount > 0 else { return 0 }
        return min(1, Double(dueCount) / Double(totalCount))
    }

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            ring

            VStack(alignment: .leading, spacing: 0) {
                Text(PracticeDrill.review.title)
                    .font(AppFont.display(19))
                    .foregroundStyle(Color.bg)

                Text(PracticeDrill.review.subtitle)
                    .font(AppFont.ui(12.5))
                    .lineSpacing(3)
                    .foregroundStyle(Color.bg.opacity(0.8))
                    .padding(.top, 5)

                Button(action: start) {
                    Text(isLocked ? "Out of hearts" : "Start review")
                        .font(AppFont.ui(13, .bold))
                        .foregroundStyle(Color.sage800)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 13)
                        .background(Color.bg, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(isLocked)
                .padding(.top, 12)
                .accessibilityIdentifier("practice.review")
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.sage, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .opacity(isLocked ? 0.6 : 1)
    }

    /// A 72pt ring with the due count punched into it.
    private var ring: some View {
        ZStack {
            Circle()
                .fill(Color.bg.opacity(0.28))
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(Color.bg, lineWidth: 7)
                .rotationEffect(.degrees(-90))
            Circle()
                .fill(Color.sage)
                .padding(7)
            Text("\(dueCount)")
                .font(AppFont.display(22))
                .foregroundStyle(Color.bg)
        }
        .frame(width: 72, height: 72)
        .accessibilityElement()
        .accessibilityLabel("\(dueCount) words due")
    }
}

#Preview {
    ReviewCard(dueCount: 4, totalCount: 9) {}
        .padding(22)
        .background(Color.bg)
}
