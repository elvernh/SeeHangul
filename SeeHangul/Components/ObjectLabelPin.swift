//
//  ObjectLabelPin.swift
//  SeeHangul
//
//  The card that rides on top of a recognised object in the live feed. Same
//  idea as the pins in the first-pass prototype, drawn in the Organic system
//  the rest of the app settled on.
//

import SwiftUI

struct ObjectLabelPin: View {
    var word: Word
    var showsRomanization: Bool
    var isSaved: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(word.hangul)
                            .font(AppFont.hangul(20))
                            .foregroundStyle(Color.ink)

                        if showsRomanization {
                            Text(word.romanization)
                                .font(AppFont.ui(10, .semibold))
                                .foregroundStyle(Color.accent700)
                        }
                    }

                    Text(word.gloss)
                        .font(AppFont.ui(11, .medium))
                        .foregroundStyle(Color.ink.opacity(0.5))
                }

                badge
            }
            .padding(.leading, 14)
            .padding(.trailing, 10)
            .padding(.vertical, 9)
            .background {
                Capsule(style: .continuous)
                    .fill(Color.neutral100)
                    .shadow(color: Color.ink.opacity(0.28), radius: 10, x: 0, y: 5)
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        // Spelled out rather than left to compose itself: romanization is a
        // reading aid on screen, and letting it into the label would make the
        // pin announce itself differently depending on a setting.
        .accessibilityLabel("\(word.hangul), \(word.gloss)")
        .accessibilityHint(isSaved ? "Already in your album" : "Opens this word so you can save it")
    }

    private var badge: some View {
        Image(systemName: isSaved ? "checkmark" : "plus")
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(isSaved ? Color.sage700 : Color.neutral100)
            .frame(width: 24, height: 24)
            .background(Circle().fill(isSaved ? Color.sage300 : Color.brand))
    }
}

#Preview {
    ZStack {
        Color.ink
        VStack(spacing: 18) {
            ObjectLabelPin(word: WordCatalog.demoWords[0],
                           showsRomanization: true,
                           isSaved: false) {}
            ObjectLabelPin(word: WordCatalog.demoWords[1],
                           showsRomanization: false,
                           isSaved: true) {}
        }
    }
    .ignoresSafeArea()
}
