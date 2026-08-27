//
//  GoalOptionRow.swift
//  SeeHangul
//
//  One of the three daily-goal rows. Selection is the whole row, not just the
//  dot. Onboarding 3 and Profile both offer the same choice.
//

import SwiftUI

struct GoalOptionRow: View {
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
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.15), value: isSelected)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

#Preview {
    VStack(spacing: 10) {
        GoalOptionRow(goal: 3, isSelected: false, select: {})
        GoalOptionRow(goal: 5, isSelected: true, select: {})
    }
    .padding()
    .background(Color.bg)
}
