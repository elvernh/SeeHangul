//
//  PracticeView.swift
//  SeeHangul
//
//  Screen 7 — questions drawn only from words the learner scanned. A focused
//  flow: no tab bar, one close control, and the session is discarded if it is
//  left early.
//
//  Four kinds end in a row of words to pick. Review is photo-led: the learner
//  recognises their own capture without being given the word in advance.
//

import SwiftUI

struct PracticeView: View {
    @Environment(AppState.self) private var album

    var drill: PracticeDrill = .review
    var focusWord: Word? = nil
    var onClose: () -> Void = {}
    var onFinish: (SessionResult, [QuizAnswer]) -> Void = { _, _ in }
    var onScan: () -> Void = {}

    @State private var model: PracticeModel?
    @State private var isPreparing = true

    /// The room-scoped source list before a review limits itself to words with
    /// a capture that can actually be rendered.
    private var scopedWords: [Word] {
        focusWord.map { word in album.savedWords.filter { $0.room == word.room } }
            ?? album.savedWords
    }

    /// A photo question is only fair when its image is still on disk. Checking
    /// the image, rather than just `photoRef`, also protects older albums whose
    /// files may have been cleaned up outside the app.
    private var reviewWords: [Word] {
        scopedWords.filter { album.photo(for: $0) != nil }
    }

    private var needsCaptureForReview: Bool {
        drill == .review && !scopedWords.isEmpty && reviewWords.isEmpty
    }

    var body: some View {
        ZStack {
            if album.savedWords.isEmpty {
                emptyState
            } else if needsCaptureForReview {
                captureRequiredState
            } else if let model, !model.isEmpty, !isPreparing {
                session(model)
                    .transition(.opacity)
            } else {
                Color.clear
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.bg.ignoresSafeArea())
        .overlay {
            if isPreparing && !album.savedWords.isEmpty && !needsCaptureForReview {
                PracticeLoadingView()
                    .transition(.opacity)
            }
        }
        .onAppear {
            let pool = drill == .review ? reviewWords : scopedWords
            let started = model ?? PracticeModel(album: pool,
                                                 drill: drill,
                                                 includesCatalogAnswerPadding: drill != .review)
            model = started
            if started.isEmpty {
                isPreparing = false
            }
        }
        .task {
            guard !album.savedWords.isEmpty, !needsCaptureForReview else {
                isPreparing = false
                return
            }
            try? await Task.sleep(for: PracticeLoadingView.minimumHold)
            withAnimation(.easeInOut(duration: 0.35)) { isPreparing = false }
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
                    .padding(.horizontal, 20)
                    .padding(.top, 20)

                if question.isAssembly {
                    AssemblyQuestionBody(model: model, question: question)
                } else if question.quizKind == .write {
                    WritingQuestionBody(model: model, question: question)
                } else if question.quizKind == .trace {
                    TraceQuestionBody(model: model, question: question)
                } else if question.quizKind == .spell {
                    SpellQuestionBody(model: model, question: question)
                } else {
                    choiceBody(model, question: question)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .bottom) {
            if model.isAnswered {
                feedbackPanel(model)
                    .transition(.move(edge: .bottom))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.9), value: model.isAnswered)
        .sensoryFeedback(trigger: model.isAnswered) { _, answered in
            answered ? (model.wasCorrect ? .success : .error) : nil
        }
        .onChange(of: model.isAnswered) { _, answered in
            guard answered else { return }
            SoundEffectPlayer.shared.play(model.wasCorrect ? .correct : .incorrect)
        }
        .onAppear { model.speakIfUnprompted() }
        .onChange(of: model.index) { _, _ in model.speakIfUnprompted() }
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

            Text("\(min(model.index + 1, model.questions.count))/\(model.questions.count)")
                .font(AppFont.ui(13, .bold))
                .foregroundStyle(Color.sage)
        }
        .padding(.horizontal, 18)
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
            Spacer(minLength: 16)

            prompt(model, question: question)
                .padding(.horizontal, 18)

            Spacer(minLength: 16)

            VStack(spacing: 10) {
                ForEach(question.options) { option in
                    choiceRow(model, question: question, option: option)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
        }
    }

    /// The prompt occupies the centre of every pick-a-word question. Review
    /// uses the learner's capture as the cue; the other drills keep their own
    /// intentional prompt type.
    @ViewBuilder
    private func prompt(_ model: PracticeModel, question: QuizQuestion) -> some View {
        switch question.quizKind {
        case .choice:
            if let photo = album.photo(for: question.answer) {
                scannedPhotoPrompt(photo)
            } else if drill != .review {
                // Older saved words can outlive their image file. A Boss round
                // must still show a neutral visual clue, while photo-only
                // review continues to require the learner's actual capture.
                WordIconTile(word: question.answer)
            }

        case .icon:
            WordIconTile(word: question.answer)

        case .blank:
            BlankSentenceCard(masked: question.maskedSentence ?? question.answer.sentence.korean,
                              translation: question.answer.sentence.english)

        case .listen:
            let sentence = question.answer.sentence.korean
            ListenPromptButton(replay: { model.speak() },
                               replaySlowly: { model.speak(slowly: true) },
                               script: sentence)
                .id(question.id)

        case .build, .syllable, .write, .trace, .spell:
            EmptyView()
        }
    }

    private func scannedPhotoPrompt(_ photo: UIImage) -> some View {
        Image(uiImage: photo)
            .resizable()
            .scaledToFill()
            .frame(maxWidth: .infinity)
            .frame(height: 196)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(alignment: .bottomLeading) {
                Text("YOUR SCAN")
                    .font(AppFont.ui(10, .bold))
                    .tracking(1.1)
                    .foregroundStyle(Color.bg)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color.ink.opacity(0.72), in: Capsule())
                    .padding(14)
            }
            .cardShadow()
            .accessibilityElement()
            .accessibilityLabel("Your saved scan")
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
            if isAnswer { return .bg }
            if isPicked { return .neutral100 }
            return Color.ink.opacity(0.4)
        }()

        let shadowColor: Color = {
            guard !answered else { return .clear }
            return Color.ink.opacity(0.06)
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
            .shadow(color: shadowColor, radius: 6, x: 0, y: 4)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(answered)
        .animation(.easeOut(duration: 0.15), value: answered)
        .accessibilityIdentifier(LaunchFlags.revealsCorrectChoice && isAnswer ? "quiz.choice.correct" : "quiz.choice")
    }

    // MARK: - Feedback

    private func feedbackPanel(_ model: PracticeModel) -> some View {
        let correct = model.wasCorrect
        let tint = correct ? Color.sage800 : Color.accent700

        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 5) {
                Text(model.feedbackTitle)
                    .font(AppFont.display(20))
                    .foregroundStyle(tint)

                Text(model.feedbackSubtitle)
                    .font(AppFont.ui(13))
                    .foregroundStyle(tint.opacity(0.72))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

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
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 28)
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
            SoundEffectPlayer.shared.play(.complete)
            onFinish(model.result, model.answers)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 0) {
            Spacer()

            Mascot(expression: .curious, loop: .breathe, size: 140)

            Text("Nothing to practise yet")
                .font(AppFont.display(26))
                .foregroundStyle(Color.ink)
                .padding(.top, 22)

            Text("Scan something first — the quiz only asks about words you found yourself.")
                .font(AppFont.ui(14))
                .lineSpacing(5)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.ink.opacity(0.55))
                .frame(maxWidth: 280)
                .padding(.top, 10)

            Button(action: onScan) {
                Text("Scan an object")
                    .font(AppFont.ui(15, .bold))
                    .foregroundStyle(Color.neutral100)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            }
            .buttonStyle(PrimaryCapsuleButtonStyle())
            .padding(.horizontal, 24)
            .padding(.top, 26)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, 24)
    }

    private var captureRequiredState: some View {
        VStack(spacing: 0) {
            Spacer()

            Mascot(expression: .curious, loop: .breathe, size: 140)

            Text("Add a scan to review")
                .font(AppFont.display(26))
                .foregroundStyle(Color.ink)
                .padding(.top, 22)

            Text("Your review uses the photos you capture, so every question has a real visual clue.")
                .font(AppFont.ui(14))
                .lineSpacing(5)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.ink.opacity(0.55))
                .frame(maxWidth: 290)
                .padding(.top, 10)

            Button(action: onScan) {
                Text("Scan an object")
                    .font(AppFont.ui(15, .bold))
                    .foregroundStyle(Color.neutral100)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            }
            .buttonStyle(PrimaryCapsuleButtonStyle())
            .padding(.horizontal, 20)
            .padding(.top, 26)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, 20)
    }
}

#Preview("Empty") {
    PracticeView()
        .environment(AppState())
}
