//
//  PracticeView.swift
//  SeeHangul
//
//  Screen 7 — three questions drawn only from words the learner scanned. A
//  focused flow: no tab bar, one close control, and the session is discarded
//  if it is left early.
//

import SwiftUI

struct PracticeView: View {
    @Environment(AppState.self) private var album

    var level: PracticeLevel = .easy
    var onClose: () -> Void = {}
    var onFinish: (SessionResult, [QuizAnswer]) -> Void = { _, _ in }

    @State private var model: PracticeModel?

    var body: some View {
        // `Color.clear` rather than an empty branch: modifiers on an empty
        // view are dropped, `onAppear` with them, and the screen would never
        // build its session. The ground stays a background modifier — a
        // safe-area-ignoring view inside the stack moves the layout out from
        // under the header, and the close button's taps land above it.
        ZStack {
            if let model, !model.isEmpty {
                session(model)
            } else {
                Color.clear
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.bg.ignoresSafeArea())
        // A session is only ever raised from the level picker, which knows the
        // album is big enough. If one somehow comes back empty, hand the
        // learner straight back rather than showing a blank screen.
        .onAppear {
            let started = model ?? PracticeModel(album: album.savedWords, level: level)
            model = started
            if started.isEmpty { onClose() }
        }
    }

    // MARK: - A running session

    private func session(_ model: PracticeModel) -> some View {
        VStack(spacing: 0) {
            header(model)

            if let question = model.current {
                Text(question.prompt)
                    .font(AppFont.display(26))
                    .lineSpacing(5)
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.top, 26)

                if question.isBuild {
                    BuildQuestionBody(model: model, question: question)
                } else {
                    choiceBody(model, question: question)
                }
            }
        }
        .overlay(alignment: .bottom) {
            if model.isAnswered {
                feedbackPanel(model)
                    .transition(.move(edge: .bottom))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.9), value: model.isAnswered)
    }

    private func header(_ model: PracticeModel) -> some View {
        HStack(spacing: 14) {
            closeButton

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.ink.opacity(0.1))
                    Capsule()
                        .fill(Color.sage)
                        .frame(width: proxy.size.width * model.progress)
                }
            }
            .frame(height: 12)
            .animation(.easeOut(duration: 0.3), value: model.progress)

            Text(model.counterLabel)
                .font(AppFont.ui(13, .bold))
                .foregroundStyle(Color.sage)
        }
        .padding(.horizontal, 22)
        // Plain padding, not `safeAreaPadding`: on a row nested this deep the
        // safe-area variant drew the row lower than its layout frame, and the
        // close button's taps landed above the pixels. The screens that do use
        // it apply it to their root.
        .padding(.top, 20)
    }

    private var closeButton: some View {
        Button(action: onClose) {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.ink)
                .frame(width: 34, height: 34)
                .background(Color.ink.opacity(0.07), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Leave the quiz")
    }

    // MARK: - Choice question

    private func choiceBody(_ model: PracticeModel, question: QuizQuestion) -> some View {
        VStack(spacing: 0) {
            if model.showsPhoto {
                photo(for: question.answer)
                    .frame(height: 184)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    // `scaledToFill` overflows the frame and a clip shape does
                    // not clip touches: the capture used to swallow every tap
                    // across the top of the screen, close button included.
                    .allowsHitTesting(false)
                    .padding(.horizontal, 24)
                    .padding(.top, 18)

                Spacer(minLength: 12)
            }

            VStack(spacing: 10) {
                ForEach(question.options) { option in
                    choiceRow(model, question: question, option: option)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 14)
        }
    }

    private func photo(for word: Word) -> some View {
        Group {
            if let capture = album.photo(for: word) {
                Image(uiImage: capture)
                    .resizable()
                    .scaledToFill()
            } else {
                StripePattern(colors: [.neutral300, .neutral400], stripeWidth: 9)
            }
        }
        .saturation(0.8)
    }

    private func choiceRow(_ model: PracticeModel, question: QuizQuestion, option: Word) -> some View {
        let isAnswer = option.hangul == question.answer.hangul
        let isPicked = model.picked?.hangul == option.hangul
        let answered = model.isAnswered

        let background: Color = {
            guard answered else { return .neutral100 }
            if isAnswer { return .sage }
            if isPicked { return .brand }
            return Color.neutral100.opacity(0.5)
        }()

        let foreground: Color = {
            guard answered else { return .ink }
            if isAnswer || isPicked { return .bg }
            return Color.ink.opacity(0.4)
        }()

        return Button {
            model.pick(option)
        } label: {
            HStack(spacing: 8) {
                Text(option.hangul)
                    .font(AppFont.hangul(22))
                if album.romanizationEnabled {
                    Text(option.romanization)
                        .font(AppFont.ui(12, .semibold))
                        .opacity(0.6)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(answered)
        .animation(.easeOut(duration: 0.2), value: answered)
        .accessibilityIdentifier("quiz.choice")
    }

    // MARK: - Feedback

    private func feedbackPanel(_ model: PracticeModel) -> some View {
        let correct = model.wasCorrect

        return VStack(alignment: .leading, spacing: 0) {
            Text(model.feedbackTitle)
                .font(AppFont.hangul(22))
                .foregroundStyle(correct ? Color.sage800 : Color.accent700)

            Text(model.feedbackSubtitle)
                .font(AppFont.ui(13))
                .foregroundStyle((correct ? Color.sage800 : Color.accent700).opacity(0.72))
                .padding(.top, 5)

            Button {
                advance(model)
            } label: {
                Text("Continue")
                    .font(AppFont.ui(14, .bold))
                    .foregroundStyle(Color.bg)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.ink, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 14)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30, style: .continuous)
                .fill(correct ? Color.sage300 : Color.accent200)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func advance(_ model: PracticeModel) {
        model.advance()
        if model.isFinished {
            onFinish(model.result, model.answers)
        }
    }
}

#Preview("Empty") {
    PracticeView()
        .environment(AppState())
}
