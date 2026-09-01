//
//  PracticeView.swift
//  SeeHangul
//
//  Screen 7 — questions drawn only from words the learner scanned. A focused
//  flow: no tab bar, one close control, and the session is discarded if it is
//  left early.
//
//  Eight kinds of question share this screen. Four end in a row of words to
//  pick from and differ only in what stands above them — an icon, a sentence
//  with a gap, the audio buttons, or Ssiat holding up the meaning; two hand
//  the learner tiles instead; two hand them a pen.
//

import SwiftUI

struct PracticeView: View {
    @Environment(AppState.self) private var album

    var drill: PracticeDrill = .review
    /// Set when the session was raised from one word's node on the room path
    /// — the session draws from that word's room rather than the whole
    /// album, so a different node gives a different round. Scoping to the
    /// room rather than the single word keeps the round-to-round variety a
    /// plain review has — a lone focus word would else lead off every round.
    /// `nil` runs the drill over every saved word, as the menu's other entry
    /// points do.
    var focusWord: Word? = nil
    var onClose: () -> Void = {}
    var onFinish: (SessionResult, [QuizAnswer]) -> Void = { _, _ in }

    @State private var model: PracticeModel?
    /// Holds the splash-style loader over the session for a beat as it opens.
    @State private var isPreparing = true

    var body: some View {
        // `Color.clear` rather than an empty branch: modifiers on an empty
        // view are dropped, `onAppear` with them, and the screen would never
        // build its session. The ground stays a background modifier — a
        // safe-area-ignoring view inside the stack moves the layout out from
        // under the header, and the close button's taps land above it.
        ZStack {
            if let model, !model.isEmpty, !isPreparing {
                session(model)
                    .transition(.opacity)
            } else {
                Color.clear
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.bg.ignoresSafeArea())
        .overlay {
            if isPreparing {
                PracticeLoadingView()
                    .transition(.opacity)
            }
        }
        // A session is only ever raised from the level picker, which knows the
        // album is big enough. If one somehow comes back empty, hand the
        // learner straight back rather than showing a blank screen.
        .onAppear {
            let pool = focusWord.map { word in album.savedWords.filter { $0.room == word.room } }
                ?? album.savedWords
            let started = model ?? PracticeModel(album: pool, drill: drill)
            model = started
            if started.isEmpty { onClose() }
        }
        // The session is built synchronously above; the loader is a deliberate
        // beat, not a spinner on real work. Let it play, then cross-fade in.
        .task {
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
                    .padding(.horizontal, 24)
                    .padding(.top, 16)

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
        // A choice question fills the screen on its own — the choice rows sit
        // behind flexible spacers. The drawing kinds don't: their content is a
        // fixed-height card, so without this the column would only be as tall
        // as that card and the feedback panel below would dock right under it
        // instead of at the true bottom of the screen.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .bottom) {
            if model.isAnswered {
                feedbackPanel(model)
                    .transition(.move(edge: .bottom))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.9), value: model.isAnswered)
        // A Duolingo-style beat the moment an answer locks: a soft success tap
        // when it is right, a sharper one when it is not.
        .sensoryFeedback(trigger: model.isAnswered) { _, answered in
            answered ? (model.wasCorrect ? .success : .error) : nil
        }
        .onChange(of: model.isAnswered) { _, answered in
            guard answered else { return }
            SoundEffectPlayer.shared.play(model.wasCorrect ? .correct : .incorrect)
        }
        // A `.listen` question has nothing to read, so it says itself when it
        // arrives — on the first question and on every one after it.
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
            .frame(height: 14)
            .animation(.easeOut(duration: 0.3), value: model.progress)

            heartsRow(model)
        }
        .padding(.horizontal, 22)
        // Plain padding, not `safeAreaPadding`: on a row nested this deep the
        // safe-area variant drew the row lower than its layout frame, and the
        // close button's taps landed above the pixels. The screens that do use
        // it apply it to their root.
        .padding(.top, 20)
    }

    /// Lives left this session — a miss costs one, and the session ends early
    /// at zero. Filled hearts read as `danger`, the only red in the palette.
    private func heartsRow(_ model: PracticeModel) -> some View {
        HStack(spacing: 3) {
            ForEach(0..<PracticeModel.maxHearts, id: \.self) { slot in
                Image(systemName: slot < model.hearts ? "heart.fill" : "heart")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(slot < model.hearts ? Color.danger : Color.ink.opacity(0.15))
            }
        }
        .animation(.easeOut(duration: 0.25), value: model.hearts)
        .accessibilityElement()
        .accessibilityLabel("\(model.hearts) of \(PracticeModel.maxHearts) hearts left")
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
            // The choices sit at the bottom, per the handoff. Every choice kind
            // now carries a prompt block — an icon, a sentence card, the audio
            // buttons, or Ssiat holding up the meaning — centred in the room
            // above them so the middle of the screen is never empty.
            Spacer(minLength: 16)

            prompt(model, question: question)
                .padding(.horizontal, 24)

            Spacer(minLength: 16)

            VStack(spacing: 10) {
                ForEach(question.options) { option in
                    choiceRow(model, question: question, option: option)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 14)
        }
    }

    /// What stands above the choices, centred in the space between the question
    /// and the answers. Every choice kind has one.
    @ViewBuilder
    private func prompt(_ model: PracticeModel, question: QuizQuestion) -> some View {
        switch question.quizKind {
        case .icon:
            WordIconTile(word: question.answer)

        case .blank:
            BlankSentenceCard(masked: question.maskedSentence ?? question.answer.sentence.korean,
                              translation: question.answer.sentence.english)

        case .listen:
            let sentence = question.answer.sentence.korean
            let script = sentence.contains(question.answer.hangul) ? sentence : question.answer.hangul
            ListenPromptButton(replay: { model.speak() },
                               replaySlowly: { model.speak(slowly: true) },
                               script: script)
                .id(question.id)

        case .choice:
            NamePromptCard(word: question.answer,
                           showsRomanization: album.romanizationEnabled)

        case .build, .syllable, .write, .trace, .spell:
            EmptyView()
        }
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
        let tint = correct ? Color.sage800 : Color.accent700

        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 5) {
                    Text(model.feedbackTitle)
                        .font(AppFont.hangul(22))
                        .foregroundStyle(tint)

                    Text(model.feedbackSubtitle)
                        .font(AppFont.ui(13))
                        .foregroundStyle(tint.opacity(0.72))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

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
            SoundEffectPlayer.shared.play(.complete)
            onFinish(model.result, model.answers)
        }
    }
}

#Preview("Empty") {
    PracticeView()
        .environment(AppState())
}
