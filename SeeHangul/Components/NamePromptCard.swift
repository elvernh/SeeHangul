//
//  NamePromptCard.swift
//  SeeHangul
//
//  The centre of a plain choice question. Nothing is drawn or spoken for this
//  kind, so Ssiat holds up the meaning and the learner names it in Hangul. Same
//  184pt footprint as `WordIconTile`, so every choice question centres on a
//  block the same size.
//

import SwiftUI

struct NamePromptCard: View {
    let word: Word
    var showsRomanization: Bool = false

    var body: some View {
        HStack(spacing: 14) {
            Mascot(expression: .curious, loop: .breathe, size: 104)

            VStack(alignment: .leading, spacing: 5) {
                Text("MEANING")
                    .font(AppFont.ui(11, .bold))
                    .tracking(1.1)
                    .foregroundStyle(Color.ink.opacity(0.45))

                Text(word.gloss)
                    .font(AppFont.display(26))
                    .foregroundStyle(Color.ink)
                    .minimumScaleFactor(0.6)
                    .lineLimit(2)

                if showsRomanization {
                    Text(word.romanization)
                        .font(AppFont.ui(13, .semibold))
                        .foregroundStyle(Color.accent700)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .frame(height: 184)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .cardShadow()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Name this: \(word.gloss)")
    }
}

#Preview {
    VStack(spacing: 16) {
        NamePromptCard(word: WordCatalog.demoWords[0])
        NamePromptCard(word: WordCatalog.demoWords[1], showsRomanization: true)
    }
    .padding(24)
    .background(Color.bg)
}
