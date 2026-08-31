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
    /// Marks the kicker with an asterisk and says "required" to VoiceOver.
    var isRequired: Bool = false
    var contentType: UITextContentType?
    var keyboard: UIKeyboardType = .default
    var submitLabel: SubmitLabel = .next
    var onSubmit: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            kicker

            field
                .font(AppFont.ui(15, .medium))
                .foregroundStyle(Color.ink)
                .accessibilityIdentifier(label)
                .accessibilityLabel(isRequired ? "\(label), required" : label)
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

    /// The asterisk rides in its own `Text` so it can keep the accent colour and
    /// stay out of VoiceOver — the field itself already says "required".
    private var kicker: some View {
        HStack(spacing: 3) {
            Text(label)
                .font(AppFont.ui(11, .semibold))
                .tracking(1.1)
                .foregroundStyle(Color.ink.opacity(0.45))

            if isRequired {
                Text("*")
                    .font(AppFont.ui(11, .bold))
                    .foregroundStyle(Color.brand)
                    .accessibilityHidden(true)
            }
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
