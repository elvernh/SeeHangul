//
//  SpellQuestionBody.swift
//  SeeHangul
//
//  The spelling drill: one block, drawn letter by letter before the whole
//  thing. Each letter gets a few reps, shape-matched against its own guide —
//  `StrokeShapeMatcher`, not real recognition, since Vision can't read a lone
//  jamo. The final block is scored for real, the same way `.write` is.
//

import SwiftUI
import PencilKit

struct SpellQuestionBody: View {
    let model: PracticeModel
    let question: QuizQuestion

    /// How many times each letter is retraced before moving on.
    static let repsPerLetter = 3
    /// A shape match that's clearly wrong two reps running moves the learner
    /// on anyway — the matcher is a hint, not a gate that can strand them.
    private static let maxAttemptsPerRep = 2

    @State private var step = 0
    @State private var attemptsThisStep = 0
    @State private var drawing = PKDrawing()
    @State private var feedback: StepFeedback?
    @State private var isCheckingFinal = false

    private enum StepFeedback { case matched, tryAgain }

    private var letters: [String] { question.letters }
    private var totalReps: Int { letters.count * Self.repsPerLetter }
    private var isOnFinalBlock: Bool { step >= totalReps }
    private var currentLetter: String? {
        let letterIndex = step / Self.repsPerLetter
        guard !isOnFinalBlock, letters.indices.contains(letterIndex) else { return nil }
        return letters[letterIndex]
    }
    private var repInLetter: Int { step % Self.repsPerLetter + 1 }
    private var letterNumber: Int { step / Self.repsPerLetter + 1 }
    private var guideText: String { isOnFinalBlock ? block : (currentLetter ?? block) }
    private var block: String { question.block ?? question.answer.hangul }

    private var hasInk: Bool { !drawing.strokes.isEmpty }
    private var locked: Bool { model.isAnswered }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.top, 10)

            canvas
                .padding(.top, 18)

            feedbackLine
                .padding(.top, 10)

            controls
                .padding(.top, 12)
                .padding(.bottom, 14)
        }
        .padding(.horizontal, 24)
        .onChange(of: question.id) { _, _ in resetForNewQuestion() }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(isOnFinalBlock ? "NOW WRITE THE WHOLE BLOCK" : "TRACE THIS LETTER")
                .font(AppFont.ui(11, .bold))
                .tracking(1.1)
                .foregroundStyle(Color.ink.opacity(0.45))

            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(guideText)
                    .font(AppFont.hangul(30))
                    .foregroundStyle(Color.ink)

                if !isOnFinalBlock {
                    Text("Letter \(letterNumber) of \(letters.count) · \(repInLetter) of \(Self.repsPerLetter)")
                        .font(AppFont.ui(12, .semibold))
                        .foregroundStyle(Color.ink.opacity(0.4))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Canvas

    private var canvas: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.neutral100)

            CrosshairGuide()

            Text(guideText)
                .font(AppFont.hangul(isOnFinalBlock ? 84 : 120))
                .foregroundStyle(Color.ink.opacity(0.18))

            WritingCanvas(drawing: $drawing, isEnabled: !locked)
        }
        .frame(height: 230)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.ink.opacity(0.12), lineWidth: 2)
        }
        .cardShadow()
        .accessibilityIdentifier("quiz.canvas")
    }

    // MARK: - Feedback

    /// Only for the letter reps — the final block gets the shared feedback
    /// panel, like every other kind.
    private var feedbackLine: some View {
        Group {
            if let feedback {
                Text(feedback == .matched ? "Nice — that's the shape." : "Not quite — trace it again.")
                    .font(AppFont.ui(13, .semibold))
                    .foregroundStyle(feedback == .matched ? Color.sage700 : Color.danger700)
            } else {
                Color.clear
            }
        }
        .frame(height: 16)
    }

    // MARK: - Controls

    private var controls: some View {
        HStack(spacing: 12) {
            Button {
                drawing = PKDrawing()
                feedback = nil
            } label: {
                Text("Clear")
                    .font(AppFont.ui(14, .bold))
                    .foregroundStyle(Color.ink.opacity(0.6))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(Color.ink.opacity(0.06), in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!hasInk || locked || isCheckingFinal)
            .opacity(hasInk && !locked ? 1 : 0.4)

            actionButton
        }
    }

    @ViewBuilder
    private var actionButton: some View {
        if isOnFinalBlock {
            Button { checkFinal() } label: {
                Text(isCheckingFinal ? "Checking…" : "Check")
                    .font(AppFont.ui(15, .bold))
                    .foregroundStyle(Color.neutral100)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            }
            .buttonStyle(PrimaryCapsuleButtonStyle())
            .disabled(!hasInk || locked || isCheckingFinal)
            .opacity(hasInk && !locked && !isCheckingFinal ? 1 : 0.45)
            .accessibilityIdentifier("quiz.check")
        } else {
            Button { checkLetter() } label: {
                Text("Next")
                    .font(AppFont.ui(15, .bold))
                    .foregroundStyle(Color.neutral100)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            }
            .buttonStyle(PrimaryCapsuleButtonStyle())
            .disabled(!hasInk)
            .opacity(hasInk ? 1 : 0.45)
            .accessibilityIdentifier("quiz.next")
        }
    }

    // MARK: - Stepping through letters

    private func checkLetter() {
        guard let currentLetter, hasInk else { return }
        attemptsThisStep += 1
        let matched = StrokeShapeMatcher.matches(drawing, guide: currentLetter)

        if matched || attemptsThisStep >= Self.maxAttemptsPerRep {
            feedback = matched ? .matched : nil
            advanceStep()
        } else {
            feedback = .tryAgain
        }
    }

    private func advanceStep() {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            drawing = PKDrawing()
            feedback = nil
            attemptsThisStep = 0
            step += 1
        }
    }

    private func checkFinal() {
        guard hasInk, !isCheckingFinal, !locked else { return }
        isCheckingFinal = true
        let image = rendered(drawing)
        Task { @MainActor in
            let reading = await HandwritingRecognizer.read(image)
            model.submitSpell(reading: reading)
            isCheckingFinal = false
        }
    }

    /// The ink on a white ground, cropped to what was drawn — the contrast and
    /// framing Vision reads best. Same recipe as `WritingQuestionBody`.
    private func rendered(_ drawing: PKDrawing) -> UIImage {
        let bounds = drawing.bounds.insetBy(dx: -28, dy: -28)
        let size = CGSize(width: max(bounds.width, 1), height: max(bounds.height, 1))
        let ink = drawing.image(from: bounds, scale: 3)

        return UIGraphicsImageRenderer(size: size).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            ink.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    private func resetForNewQuestion() {
        step = 0
        attemptsThisStep = 0
        drawing = PKDrawing()
        feedback = nil
        isCheckingFinal = false
    }
}
