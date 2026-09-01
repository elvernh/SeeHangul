//
//  RegisterView.swift
//  SeeHangul
//
//  Account creation, framed as starting the album rather than as a form.
//

import SwiftUI

struct RegisterView: View {
    var onRegister: (String, String) -> Void = { _, _ in }
    var onBack: () -> Void = {}

    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    /// A field's error stays quiet until the learner has actually left it,
    /// then tracks live as it's fixed. `Create account` keeps gating on
    /// `canSubmit` — this only explains why it's still dim.
    @State private var touchedFields: Set<Field> = []
    @FocusState private var focus: Field?

    private enum Field { case name, email, password }

    private var strength: PasswordStrength { PasswordStrength(password) }

    private var canSubmit: Bool {
        Credentials.isValidName(name)
            && Credentials.isValidEmail(email)
            && strength.isAcceptable
    }

    private var nameError: String? {
        guard touchedFields.contains(.name), !Credentials.isValidName(name) else { return nil }
        return "Name is required"
    }

    private var emailError: String? {
        guard touchedFields.contains(.email) else { return nil }
        if email.isEmpty { return "Email is required" }
        return Credentials.isValidEmail(email) ? nil : "Enter a valid email address"
    }

    private var passwordError: String? {
        guard touchedFields.contains(.password), !strength.isAcceptable else { return nil }
        return password.isEmpty
            ? "Password is required"
            : "Use at least \(Credentials.minimumPasswordLength) characters"
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    backButton

                    Spacer().frame(height: 22)

                    Text("Start your album")
                        .font(AppFont.display(34))
                        .foregroundStyle(Color.ink)

                    Spacer().frame(height: 10)

                    Text("One account keeps your scanned words safe if you change phones. Everything still works offline.")
                        .font(AppFont.ui(14))
                        .lineSpacing(4)
                        .foregroundStyle(Color.ink.opacity(0.55))
                        .frame(maxWidth: 280, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer().frame(height: 20)

//                    RequiredFieldNote()

                    Spacer().frame(height: 12)

                    AuthField(label: "WHAT SHOULD SSIAT CALL YOU?",
                              placeholder: "Mira",
                              text: $name,
                              isRequired: true,
                              contentType: .givenName,
                              onSubmit: { focus = .email },
                              errorMessage: nameError)
                        .focused($focus, equals: .name)

                    Spacer().frame(height: 16)

                    AuthField(label: "EMAIL",
                              placeholder: "mira@example.com",
                              text: $email,
                              isRequired: true,
                              contentType: .username,
                              keyboard: .emailAddress,
                              onSubmit: { focus = .password },
                              errorMessage: emailError)
                        .focused($focus, equals: .email)

                    Spacer().frame(height: 16)

                    AuthField(label: "PASSWORD",
                              placeholder: "8 characters or more",
                              text: $password,
                              isSecure: true,
                              isRequired: true,
                              // `.password`, not `.newPassword`: the strong-password
                              // suggestion replaces what the learner types.
                              contentType: .password,
                              submitLabel: .go,
                              onSubmit: submit,
                              errorMessage: passwordError)
                        .focused($focus, equals: .password)

                    Spacer().frame(height: 10)

                    PasswordStrengthMeter(strength: strength)

                    Spacer().frame(height: 22)

                    Button(action: submit) {
                        Text("Create account")
                            .font(AppFont.ui(16, .bold))
                            .foregroundStyle(Color.neutral100)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 19)
                    }
                    .buttonStyle(PrimaryCapsuleButtonStyle())
                    .disabled(!canSubmit)
                    .opacity(canSubmit ? 1 : 0.5)

                    Spacer().frame(height: 14)

                    Text("By continuing you agree to the Terms and Privacy Policy. Photos are processed on your device and never uploaded.")
                        .font(AppFont.ui(11.5))
                        .lineSpacing(4)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.ink.opacity(0.45))
                        .frame(maxWidth: 290)
                        .frame(maxWidth: .infinity)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 24)

                    footer
                }
                .padding(.horizontal, 26)
                .padding(.bottom, 30)
                .frame(minHeight: proxy.size.height, alignment: .topLeading)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
        }
        .safeAreaPadding(.top, 26)
        .background(Color.bg.ignoresSafeArea())
        // A field's error only reveals itself once the learner has moved on
        // from it, not while they're still mid-keystroke.
        .onChange(of: focus) { previous, _ in
            if let previous { touchedFields.insert(previous) }
        }
    }

    private func submit() {
        guard canSubmit else { return }
        onRegister(name, email)
    }

    // MARK: - Pieces

    private var backButton: some View {
        Button(action: onBack) {
            Image(systemName: "chevron.left")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.ink)
                .frame(width: 38, height: 38)
                .background(Color.ink.opacity(0.07), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back to sign in")
    }

    private var footer: some View {
        HStack(spacing: 7) {
            Text("Already have an account?")
                .font(AppFont.ui(13))
                .foregroundStyle(Color.ink.opacity(0.5))
            Button("Sign in", action: onBack)
                .font(AppFont.ui(13, .bold))
                .foregroundStyle(Color.accent700)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    RegisterView()
}
