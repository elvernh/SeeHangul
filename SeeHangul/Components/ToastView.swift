//
//  ToastView.swift
//  SeeHangul
//
//  The sage confirmation that rises after a save and dismisses itself.
//

import SwiftUI

struct ToastMessage: Equatable, Identifiable {
    var text: String
    var id = UUID()

    /// How long the toast sits before it dismisses itself.
    static let lifetime: Duration = .milliseconds(2600)
}

struct ToastView: View {
    var message: ToastMessage

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.bg)
                .frame(width: 28, height: 28)
                .background(Color.bg.opacity(0.25), in: Circle())

            Text(message.text)
                .font(AppFont.ui(13, .bold))
                .foregroundStyle(Color.bg)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 15)
        .background(Color.sage, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.ink.opacity(0.18), radius: 12, x: 0, y: 10)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ToastView(message: .init(text: "의자 saved · +5 XP"))
        .padding(22)
        .background(Color.bg)
}
