//
//  PracticeLevelCard.swift
//  SeeHangul
//
//  One row in the level picker.
//

import SwiftUI

struct PracticeLevelCard: View {
    let level: PracticeLevel
    let wordCount: Int
    let select: () -> Void

    private var isLocked: Bool {
        !level.isUnlocked(forAlbumOf: wordCount)
    }

    private var tint: Color {
        switch level {
        case .easy: return .sage
        case .medium: return .brand
        case .hard: return .accent700
        }
    }

    var body: some View {
        Button(action: select) {
            HStack(spacing: 14) {
                Circle()
                    .fill(isLocked ? Color.ink.opacity(0.14) : tint)
                    .frame(width: 44, height: 44)
                    .overlay {
                        Image(systemName: isLocked ? "lock.fill" : glyph)
                            .font(AppFont.ui(20, .semibold))
                            .foregroundStyle(Color.neutral100)
                    }

                VStack(alignment: .leading, spacing: 5) {
                    Text(level.title)
                        .font(AppFont.ui(16, .bold))
                        .foregroundStyle(Color.ink)
                    Text(level.subtitle)
                        .font(AppFont.ui(12.5))
                        .opacity(0.62)
                        .foregroundStyle(Color.ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(trailingText)
                    .font(AppFont.ui(12, .bold))
                    .foregroundStyle(isLocked ? Color.ink.opacity(0.4) : tint)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 17)
            .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isLocked)
        .opacity(isLocked ? 0.55 : 1.0)
        .cardShadow()
        .accessibilityIdentifier("practice.level")
        .accessibilityLabel(level.title)
        .accessibilityHint(isLocked ? "Scan \(level.wordsNeeded(forAlbumOf: wordCount)) more" : level.subtitle)
    }

    private var glyph: String {
        switch level {
        case .easy: return "leaf.fill"
        case .medium: return "flame.fill"
        case .hard: return "star.fill"
        }
    }

    private var trailingText: String {
        if isLocked {
            return "Scan \(level.wordsNeeded(forAlbumOf: wordCount)) more"
        } else {
            return "\(level.questionCount(forAlbumOf: wordCount)) questions"
        }
    }
}
