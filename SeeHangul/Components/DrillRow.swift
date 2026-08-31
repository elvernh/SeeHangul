//
//  DrillRow.swift
//  SeeHangul
//
//  One row under "Other drills". A locked drill keeps its place in the list —
//  seeing what is coming is the point — but loses its fill and its colour.
//

import SwiftUI

struct DrillRow: View {
    let drill: PracticeDrill
    let isUnlocked: Bool
    let badge: String
    let start: () -> Void

    var body: some View {
        Button(action: start) {
            HStack(spacing: 14) {
                Text(drill.glyph)
                    .font(AppFont.hangul(20))
                    .foregroundStyle(isUnlocked ? Color.sage800 : Color.ink.opacity(0.35))
                    .frame(width: 46, height: 46)
                    .background(isUnlocked ? Color.sage300 : Color.ink.opacity(0.06), in: Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text(drill.title)
                        .font(AppFont.ui(14, .bold))
                    Text(drill.subtitle)
                        .font(AppFont.ui(12))
                        .opacity(0.6)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(badge)
                    .font(AppFont.ui(11, .bold))
                    .foregroundStyle(isUnlocked ? Color.accent700 : Color.ink.opacity(0.4))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(isUnlocked ? Color.accent200 : Color.ink.opacity(0.06), in: Capsule())
            }
            .foregroundStyle(isUnlocked ? Color.ink : Color.ink.opacity(0.4))
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(isUnlocked ? Color.neutral100 : Color.clear)
                    .overlay {
                        if !isUnlocked {
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .strokeBorder(Color.ink.opacity(0.08), lineWidth: 2)
                        }
                    }
            }
            .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
        .accessibilityIdentifier("practice.drill")
        .accessibilityLabel(drill.title)
        .accessibilityHint(isUnlocked ? drill.subtitle : badge)
    }
}

#Preview {
    VStack(spacing: 10) {
        DrillRow(drill: .listen, isUnlocked: true, badge: "+15 XP") {}
        DrillRow(drill: .syllable, isUnlocked: true, badge: "+20 XP") {}
        DrillRow(drill: .boss, isUnlocked: false, badge: "3 left") {}
    }
    .padding(22)
    .background(Color.bg)
}
