//
//  PracticeStatsStrip.swift
//  SeeHangul
//
//  The activity strip at the top of the practice menu: how sharp the learner
//  has been, how much they have practised this week, and the streak they are
//  keeping alive.
//

import SwiftUI

struct PracticeStatsStrip: View {
    /// 0…1, or `nil` before anything has been answered.
    let accuracy: Double?
    let sessionsThisWeek: Int
    let streakDays: Int

    var body: some View {
        HStack(spacing: 10) {
            cell(value: accuracyText, label: "Accuracy")
            cell(value: "\(sessionsThisWeek)", label: "This week")
            cell(value: "\(streakDays)", label: "Day streak")
        }
    }

    private var accuracyText: String {
        guard let accuracy else { return "—" }
        return "\(Int((accuracy * 100).rounded()))%"
    }

    private func cell(value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(AppFont.display(20))
                .foregroundStyle(Color.ink)
            Text(label.uppercased())
                .font(AppFont.ui(10, .bold))
                .tracking(0.8)
                .foregroundStyle(Color.ink.opacity(0.45))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(value)")
    }
}

#Preview {
    VStack(spacing: 16) {
        PracticeStatsStrip(accuracy: 0.82, sessionsThisWeek: 4, streakDays: 6)
        PracticeStatsStrip(accuracy: nil, sessionsThisWeek: 0, streakDays: 0)
    }
    .padding(22)
    .background(Color.bg)
}
