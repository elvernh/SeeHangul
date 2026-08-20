//
//  ProviderCapsuleButton.swift
//  SeeHangul
//
//  The two capsules under the OR divider. One shape, one gap, one label size,
//  so Apple and Google sit level with each other.
//

import SwiftUI

struct ProviderCapsuleButton<Icon: View>: View {
    let title: String
    var fill: Color
    var labelColor: Color
    @ViewBuilder var icon: () -> Icon
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                icon()
                    .frame(width: 20, height: 20)
                Text(title)
                    .font(AppFont.ui(14, .bold))
                    .foregroundStyle(labelColor)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
        }
        .buttonStyle(SecondaryCapsuleButtonStyle(fill: fill))
    }
}

#Preview {
    VStack(spacing: 10) {
        ProviderCapsuleButton(title: "Continue with Apple",
                              fill: .ink,
                              labelColor: .bg) {
            Image(systemName: "apple.logo")
                .font(.system(size: 17))
                .foregroundStyle(Color.bg)
        } action: {}

        ProviderCapsuleButton(title: "Continue with Google",
                              fill: .neutral100,
                              labelColor: .ink) {
            GoogleGlyph()
        } action: {}
    }
    .padding(26)
    .background(Color.bg)
}
