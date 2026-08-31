//
//  WordIconTile.swift
//  SeeHangul
//
//  The object, drawn. Practice used to show the learner's own capture here;
//  a scan is often a dim crop of one cup on one desk, which teaches the photo
//  rather than the word. An icon reads at a glance and exists for every word,
//  including one saved before the camera got a picture of it.
//

import SwiftUI

struct WordIconTile: View {
    let word: Word
    var height: CGFloat = 184
    var glyphSize: CGFloat = 88

    var body: some View {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(Color.neutral100)
            .frame(height: height)
            .frame(maxWidth: .infinity)
            .overlay {
                Image(systemName: WordIcon.symbol(for: word))
                    .font(.system(size: glyphSize, weight: .semibold))
                    .foregroundStyle(Color.brand)
                    // Symbols vary wildly in intrinsic width; keep every one
                    // inside the tile rather than letting a wide one bleed.
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(24)
                    .minimumScaleFactor(0.5)
            }
            .cardShadow()
            .accessibilityElement()
            .accessibilityLabel(word.gloss)
    }
}

#Preview {
    VStack(spacing: 16) {
        WordIconTile(word: WordCatalog.demoWords[0])
        WordIconTile(word: WordCatalog.demoWords[2], height: 120, glyphSize: 56)
    }
    .padding(24)
    .background(Color.bg)
}
