//
//  GoogleGlyph.swift
//  SeeHangul
//
//  Google's own four-colour "G", shipped as a vector asset rather than
//  redrawn — their branding terms ask for the supplied artwork. The file is
//  `Assets.xcassets/Icons/GoogleG.imageset/google-g.svg`; the mark is a Google
//  trademark, used here only on the sign-in button, which is what the
//  guidelines allow.
//

import SwiftUI

struct GoogleGlyph: View {
    var size: CGFloat = 18

    var body: some View {
        Image(.googleG)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: 20) {
        GoogleGlyph(size: 18)
        GoogleGlyph(size: 48)
        GoogleGlyph(size: 96)
    }
    .padding()
    .background(Color.neutral100)
}
