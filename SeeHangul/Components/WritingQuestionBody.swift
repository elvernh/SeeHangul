//
//  WritingQuestionBody.swift
//  SeeHangul
//
//  The writing drill: the learner is given the meaning and draws the word in
//  Hangul. "Check" renders the ink and hands it to `HandwritingRecognizer`;
//  `PracticeModel` scores the reading. Same footprint as `AssemblyQuestionBody`
//  — a header, a work area, and a check button at the bottom.
//

import SwiftUI
import PencilKit

struct WritingQuestionBody: View {
    let model: PracticeModel
    let question: QuizQuestion

    @State private var drawing = PKDrawing()
    @State private var isReading = false
    @State private var canvasSize = CGSize(width: 260, height: 230)

    private var hasInk: Bool { !drawing.strokes.isEmpty }
    private var locked: Bool { model.isAnswered }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.top, 10)

            canvas
                .padding(.top, 20)

            controls
                .padding(.top, 16)
                .padding(.bottom, 14)
        }
        .padding(.horizontal, 24)
        .onChange(of: question.id) { _, _ in
            drawing = PKDrawing()
            isReading = false
        }
    }

    // MARK: - Header

    /// The meaning to write. No romanization — the spelling is the answer.
    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("WRITE THIS WORD")
                .font(AppFont.ui(11, .bold))
                .tracking(1.1)
                .foregroundStyle(Color.ink.opacity(0.45))

            Text(question.answer.gloss)
                .font(AppFont.display(26))
                .foregroundStyle(Color.ink)

            Text(question.answer.sentence.english)
                .font(AppFont.ui(13))
                .lineSpacing(4)
                .foregroundStyle(Color.ink.opacity(0.5))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Canvas

    private var canvas: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.neutral100)

            WritingCanvas(drawing: $drawing, isEnabled: !locked)

            // PencilKit is backed by a scroll view and can composite above
            // SwiftUI siblings even with a clear background. Keep the tracing
            // reference above it so the guide never disappears.
            CrosshairGuide()
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            Text(question.answer.hangul)
                .font(AppFont.hangul(124))
                .foregroundStyle(Color.ink.opacity(0.24))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .padding(.horizontal, 18)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            GeometryReader { proxy in
                Color.clear
                    .onAppear { canvasSize = proxy.size }
                    .onChange(of: proxy.size) { _, size in canvasSize = size }
            }
            .allowsHitTesting(false)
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

    // MARK: - Controls

    private var controls: some View {
        HStack(spacing: 12) {
            Button {
                drawing = PKDrawing()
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
            .disabled(!hasInk || locked || isReading)
            .opacity(hasInk && !locked ? 1 : 0.4)

            Button { check() } label: {
                Text(isReading ? "Checking…" : "Check")
                    .font(AppFont.ui(15, .bold))
                    .foregroundStyle(Color.neutral100)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            }
            .buttonStyle(PrimaryCapsuleButtonStyle())
            .disabled(!hasInk || locked || isReading)
            .opacity(hasInk && !locked && !isReading ? 1 : 0.45)
            .accessibilityIdentifier("quiz.check")
        }
    }

    private func check() {
        guard hasInk, !isReading, !locked else { return }
        isReading = true
        let matchedGuide = StrokeShapeMatcher.matchesRetracing(
            drawing,
            guide: question.answer.hangul,
            canvasSize: canvasSize,
            guideFontSize: 124
        )
        let image = rendered(drawing)
        Task { @MainActor in
            let reading = await HandwritingRecognizer.read(image)
            model.submitWriting(reading: reading, matchedGuide: matchedGuide)
            isReading = false
        }
    }

    /// The ink on a white ground, cropped to what was drawn — the contrast and
    /// framing Vision reads best.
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
}
