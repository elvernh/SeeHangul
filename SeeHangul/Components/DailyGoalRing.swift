//
//  DailyGoalRing.swift
//  SeeHangul
//
//  The 96pt progress ring on the Home goal card: `accent` for the completed
//  fraction, `text` at 10% for the rest, with the card colour punched out.
//

import SwiftUI

struct DailyGoalRing: View {
    let count: Int
    let goal: Int

    var size: CGFloat = 96
    var punchOut: CGFloat = 74
    var punchColor: Color = .neutral100

    private var fraction: Double {
        guard goal > 0 else { return 0 }
        return min(1, Double(count) / Double(goal))
    }

    /// The band left between the disc and the punched-out middle.
    private var bandWidth: CGFloat { (size - punchOut) / 2 }

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.ink.opacity(0.1))

            Circle()
                .fill(punchColor)
                .frame(width: punchOut, height: punchOut)

            // Stroked along the middle of the band, so it lands exactly on it.
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(Color.brand, lineWidth: bandWidth)
                .rotationEffect(.degrees(-90))
                .frame(width: size - bandWidth, height: size - bandWidth)

            VStack(spacing: 3) {
                Text("\(count)/\(goal)")
                    .font(AppFont.display(24))
                    .foregroundStyle(Color.brand)
                Text("TODAY")
                    .font(AppFont.ui(9, .semibold))
                    .tracking(0.72)
                    .foregroundStyle(Color.ink.opacity(0.45))
            }
        }
        .frame(width: size, height: size)
        .animation(.easeOut(duration: 0.3), value: fraction)
        .accessibilityElement()
        .accessibilityLabel("\(count) of \(goal) objects today")
    }
}

#Preview {
    HStack(spacing: 16) {
        DailyGoalRing(count: 0, goal: 5)
        DailyGoalRing(count: 3, goal: 5)
        DailyGoalRing(count: 5, goal: 5)
    }
    .padding()
    .background(Color.neutral100)
}
