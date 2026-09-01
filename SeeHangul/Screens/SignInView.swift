//
//  SignInView.swift
//  SeeHangul
//
//  The app's entry point. Auth sits before onboarding: asking for the camera
//  only makes sense once we know who is scanning.
//

import SwiftUI

struct SignInView: View {
    var onSignIn: (String) -> Void = { _ in }
    var onSocialSignIn: (SocialCredential) -> Void = { _ in }
    var onRegister: () -> Void = {}

    @State private var model = SignInModel()
    @State private var email = ""
    @State private var password = ""
    /// A field's error stays quiet until the learner has actually left it, then
    /// tracks live as it's fixed. `Sign in` keeps gating on `canSubmit` — this
    /// only explains why it's still dim.
    @State private var touchedFields: Set<Field> = []
    @FocusState private var focus: Field?

    private enum Field { case email, password }

    private var canSubmit: Bool {
        Credentials.isValidEmail(email) && !password.isEmpty
    }

    private var emailError: String? {
        guard touchedFields.contains(.email) else { return nil }
        if email.isEmpty { return "Email is required" }
        return Credentials.isValidEmail(email) ? nil : "Enter a valid email address"
    }

    private var passwordError: String? {
        guard touchedFields.contains(.password), password.isEmpty else { return nil }
        return "Password is required"
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Wordmark()

                    Spacer().frame(height: 34)

                    Text("Welcome back")
                        .font(AppFont.display(34))
                        .foregroundStyle(Color.ink)

                    Spacer().frame(height: 10)

                    Text("Your album and streak are waiting on this device.")
                        .font(AppFont.ui(14))
                        .lineSpacing(4)
                        .foregroundStyle(Color.ink.opacity(0.55))
                        .frame(maxWidth: 270, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer().frame(height: 22)

//                    RequiredFieldNote()

                    Spacer().frame(height: 12)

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
                              placeholder: "••••••••",
                              text: $password,
                              isSecure: true,
                              isRequired: true,
                              contentType: .password,
                              submitLabel: .go,
                              onSubmit: submit,
                              errorMessage: passwordError)
                        .focused($focus, equals: .password)

                    Spacer().frame(height: 12)

                    Button("Forgot password?") {}
                        .font(AppFont.ui(12, .semibold))
                        .foregroundStyle(Color.accent700)
                        .frame(maxWidth: .infinity, alignment: .trailing)

                    Spacer().frame(height: 22)

                    Button(action: submit) {
                        Text("Sign in")
                            .font(AppFont.ui(16, .bold))
                            .foregroundStyle(Color.neutral100)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 19)
                    }
                    .buttonStyle(PrimaryCapsuleButtonStyle())
                    .disabled(!canSubmit)
                    .opacity(canSubmit ? 1 : 0.5)

                    Spacer().frame(height: 18)

                    orDivider

                    Spacer().frame(height: 18)

                    providerButtons

                    Spacer(minLength: 30)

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
        .alert("Sign-in failed", isPresented: $model.isShowingError) {
            Button("OK", role: .cancel) { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    private func submit() {
        guard canSubmit else { return }
        onSignIn(email)
    }

    // MARK: - Pieces

    private var orDivider: some View {
        HStack(spacing: 12) {
            hairline
            Text("OR")
                .font(AppFont.ui(11, .semibold))
                .foregroundStyle(Color.ink.opacity(0.4))
            hairline
        }
    }

    private var hairline: some View {
        Rectangle()
            .fill(Color.ink.opacity(0.12))
            .frame(height: 1)
    }

    /// Both marks are drawn at 20pt with the same 12pt gap, so the two capsules
    /// read as one pair rather than two borrowed buttons.
    private var providerButtons: some View {
        VStack(spacing: 10) {
            ProviderCapsuleButton(title: "Continue with Apple",
                                  fill: .ink,
                                  labelColor: .bg) {
                Image(systemName: "apple.logo")
                    .font(.system(size: 17))
                    .foregroundStyle(Color.bg)
                    // The mark's optical centre sits below its box.
                    .offset(y: -1)
            } action: {
                Task { await model.continueWithApple(then: onSocialSignIn) }
            }

            ProviderCapsuleButton(title: "Continue with Google",
                                  fill: .neutral100,
                                  labelColor: .ink) {
                GoogleGlyph()
            } action: {
                Task { await model.continueWithGoogle(then: onSocialSignIn) }
            }
        }
        .disabled(model.isBusy)
        .opacity(model.isBusy ? 0.6 : 1)
    }

    private var footer: some View {
        HStack(spacing: 7) {
            Text("New here?")
                .font(AppFont.ui(13))
                .foregroundStyle(Color.ink.opacity(0.5))
            Button("Create an account", action: onRegister)
                .font(AppFont.ui(13, .bold))
                .foregroundStyle(Color.accent700)
        }
        .frame(maxWidth: .infinity)
    }
}

/// "S" + ㅇㅇ + "Hangul" — the wordmark lockup from the logo system.
private struct Wordmark: View {
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text("S")
                .font(AppFont.display(30))
            Text("ㅇㅇ")
                .font(AppFont.hangul(26))
                .foregroundStyle(Color.brand)
                .padding(.horizontal, 2)
            Text("Hangul")
                .font(AppFont.display(30))
        }
        .foregroundStyle(Color.ink)
        .accessibilityElement()
        .accessibilityLabel("SeeHangul")
    }
}

#Preview {
    SignInView()
}
