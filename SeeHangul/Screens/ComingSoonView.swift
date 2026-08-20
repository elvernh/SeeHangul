//
//  ComingSoonView.swift
//  SeeHangul
//
//  Stands behind the tabs whose screens are designed but not built yet, so a
//  tap lands somewhere honest instead of nowhere.
//

import SwiftUI

struct ComingSoonView: View {
    let title: String
    let message: String
    var actionTitle: String?
    var action: () -> Void = {}

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Mascot(expression: .curious, loop: .breathe, size: 140)

            Spacer().frame(height: 24)

            Text(title)
                .font(AppFont.display(28))
                .foregroundStyle(Color.ink)

            Spacer().frame(height: 10)

            Text(message)
                .font(AppFont.ui(14))
                .lineSpacing(5)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.ink.opacity(0.55))
                .frame(maxWidth: 280)

            if let actionTitle {
                Spacer().frame(height: 24)

                Button(actionTitle, action: action)
                    .font(AppFont.ui(13, .semibold))
                    .foregroundStyle(Color.sage700)
            }

            Spacer()
            Spacer()
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.bg.ignoresSafeArea())
    }
}

#Preview {
    ComingSoonView(title: "Album", message: "Every word you scan will live here, grouped by room.")
}
