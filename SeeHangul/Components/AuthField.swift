//
//  AuthField.swift
//  SeeHangul
//
//  The labelled capsule input shared by Sign in and Register: a tracking-wide
//  kicker over a borderless `neutral-100` capsule.
//

import SwiftUI

struct AuthField: View {
    let label: String
    let placeholder: String
    @Binding var text: String

    var isSecure: Bool = false
    var contentType: UITextContentType?
    var keyboard: UIKeyboardType = .default
    var submitLabel: SubmitLabel = .next
    var onSubmit: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(label)
                .font(AppFont.ui(11, .semibold))
                .tracking(1.1)
                .foregroundStyle(Color.ink.opacity(0.45))

            field
                .font(AppFont.ui(15, .medium))
                .foregroundStyle(Color.ink)
                .accessibilityIdentifier(label)
                .textContentType(contentType)
                .keyboardType(keyboard)
                .textInputAutocapitalization(isSecure || keyboard == .emailAddress ? .never : .words)
                .autocorrectionDisabled()
                .submitLabel(submitLabel)
                .onSubmit(onSubmit)
                .padding(.vertical, 17)
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.neutral100, in: Capsule())
        }
    }

    @ViewBuilder
    private var field: some View {
        if isSecure {
            SecureField(placeholder, text: $text)
        } else {
            TextField(placeholder, text: $text)
        }
    }
}

#Preview {
    @Previewable @State var email = ""
    @Previewable @State var password = ""

    VStack(spacing: 16) {
        AuthField(label: "EMAIL", placeholder: "mira@example.com", text: $email, keyboard: .emailAddress)
        AuthField(label: "PASSWORD", placeholder: "••••••••", text: $password, isSecure: true)
    }
    .padding(26)
    .background(Color.bg)
}
