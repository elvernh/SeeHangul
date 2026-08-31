//
//  BlankSentenceCard.swift
//  SeeHangul
//
//  The sentence with the word taken out of it. The particle stays behind —
//  Korean glues it to the noun (컵이), so leaving it is both honest to the
//  sentence and a real clue about what kind of word fits.
//

import SwiftUI

struct BlankSentenceCard: View {
    let masked: String
    let translation: String
    var showsTranslation: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(masked)
                .font(AppFont.hangul(21))
                .lineSpacing(6)
                .foregroundStyle(Color.ink)
                .frame(maxWidth: .infinity, alignment: .leading)

            if showsTranslation {
                Text(translation)
                    .font(AppFont.ui(13))
                    .lineSpacing(4)
                    .foregroundStyle(Color.ink.opacity(0.55))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .cardShadow()
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    BlankSentenceCard(masked: "____이 책상 위에 있어요.",
                      translation: "The cup is on the desk.")
        .padding(24)
        .background(Color.bg)
}
