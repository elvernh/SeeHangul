//
//  PasswordStrengthMeter.swift
//  SeeHangul
//
//  Three sage segments and a verdict under the register password field.
//

import SwiftUI

struct PasswordStrengthMeter: View {
    let strength: PasswordStrength

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(index < strength.filledSegments ? Color.sage : Color.ink.opacity(0.12))
                    .frame(height: 6)
            }

            Text(strength.label)
                .font(AppFont.ui(11, .semibold))
                .foregroundStyle(Color.sage700)
                .frame(width: 64, alignment: .trailing)
        }
        .animation(.easeOut(duration: 0.2), value: strength.filledSegments)
        .accessibilityElement()
        .accessibilityLabel("Password strength: \(strength.label.isEmpty ? "empty" : strength.label)")
    }
}

#Preview {
    VStack(spacing: 14) {
        PasswordStrengthMeter(strength: .weak)
        PasswordStrengthMeter(strength: .ok)
        PasswordStrengthMeter(strength: .good)
    }
    .padding(26)
    .background(Color.bg)
}
