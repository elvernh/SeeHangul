//
//  RequiredFieldNote.swift
//  SeeHangul
//
//  The legend that tells a learner what the asterisk on an `AuthField` kicker
//  means. Sits above the first field on Sign in and Register.
//

import SwiftUI

struct RequiredFieldNote: View {
    var body: some View {
        HStack(spacing: 3) {
            Text("*")
                .font(AppFont.ui(11, .bold))
                .foregroundStyle(Color.brand)
            Text("Required")
                .font(AppFont.ui(11, .semibold))
                .tracking(0.6)
                .foregroundStyle(Color.ink.opacity(0.45))
        }
        .accessibilityElement()
        .accessibilityLabel("Fields marked with an asterisk are required")
    }
}

#Preview {
    RequiredFieldNote()
        .padding(26)
        .background(Color.bg)
}
