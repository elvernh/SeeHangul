//
//  TraceQuestionBody.swift
//  SeeHangul
//
//  The tracing drill: the word's own shape sits underneath, faint, and the
//  learner draws over it with a finger. "Done" renders the ink and hands it
//  to `HandwritingRecognizer`, same as `WritingQuestionBody` — tracing over
//  the real shape makes a miss less likely, but it's still a real check.
//

import SwiftUI
import PencilKit

struct TraceQuestionBody: View {
    @Environment(AppState.self) private var album

    let model: PracticeModel
    let question: QuizQuestion

    @State private var drawing = PKDrawing()
    @State private var isChecking = false
    @State private var canvasSize = CGSize(width: 260, height: 230)

    private var hasInk: Bool { !drawing.strokes.isEmpty }
    private var locked: Bool { model.isAnswered }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.top, 10)

            audioRow
                .padding(.top, 14)

            canvas
                .padding(.top, 18)

            controls
                .padding(.top, 16)
                .padding(.bottom, 14)
        }
        .padding(.horizontal, 24)
        .onChange(of: question.id) { _, _ in
            drawing = PKDrawing()
            isChecking = false
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("TRACE THE WORD")
                .font(AppFont.ui(11, .bold))
                .tracking(1.1)
                .foregroundStyle(Color.ink.opacity(0.45))

            Text(question.answer.gloss)
                .font(AppFont.display(26))
                .foregroundStyle(Color.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Audio

    /// The small speaker-and-pronunciation row that sits over the canvas —
    /// hearing the word while tracing it ties the sound to the shape.
    private var audioRow: some View {
        HStack(spacing: 10) {
            Button { model.speak() } label: {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.bg)
                    .frame(width: 40, height: 40)
                    .background(Color.sage, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Play the word")
            .accessibilityIdentifier("quiz.replay")

            if album.romanizationEnabled {
                Text(question.answer.romanization)
                    .font(AppFont.ui(15, .semibold))
                    .foregroundStyle(Color.ink.opacity(0.55))
            }
        }
    }

    // MARK: - Canvas

    private var canvas: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.neutral100)

            CrosshairGuide()

            // The guide to trace over — faint enough to read as a hint, not
            // an answer already given away.
            Text(question.answer.hangul)
                .font(AppFont.hangul(84))
                .foregroundStyle(Color.ink.opacity(0.18))

            WritingCanvas(drawing: $drawing, isEnabled: !locked)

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
            .disabled(!hasInk || locked || isChecking)
            .opacity(hasInk && !locked ? 1 : 0.4)

            Button {
                check()
            } label: {
                Text(isChecking ? "Checking…" : "Done")
                    .font(AppFont.ui(15, .bold))
                    .foregroundStyle(Color.neutral100)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            }
            .buttonStyle(PrimaryCapsuleButtonStyle())
            .disabled(!hasInk || locked || isChecking)
            .opacity(hasInk && !locked && !isChecking ? 1 : 0.45)
            .accessibilityIdentifier("quiz.done")
        }
    }

    private func check() {
        guard hasInk, !isChecking, !locked else { return }
        isChecking = true
        let matchedGuide = StrokeShapeMatcher.matchesRetracing(
            drawing,
            guide: question.answer.hangul,
            canvasSize: canvasSize,
            guideFontSize: 84
        )
        let image = rendered(drawing)
        Task { @MainActor in
            let reading = await HandwritingRecognizer.read(image)
            model.submitTrace(reading: reading, matchedGuide: matchedGuide)
            isChecking = false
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
}
