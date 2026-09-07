//
//  AssemblyQuestionBody.swift
//  SeeHangul
//
//  The two questions the learner answers by tapping tiles into slots, in
//  order: arranging a sentence, and spelling one syllable block out of its
//  jamo. The mechanics are identical — only the header above the slots and the
//  size of a tile differ — so they share a body rather than diverging.
//
//  The tile treatment is the handoff's `2c` alternative: filled slots on
//  `neutral-100` with an `accent` border, empty ones dashed.
//

import SwiftUI

struct AssemblyQuestionBody: View {
    @Environment(AppState.self) private var album

    let model: PracticeModel
    let question: QuizQuestion

    private var isSyllable: Bool { question.quizKind == .syllable }
    private var emptySlots: Int { max(0, question.tokens.count - model.placed.count) }

    /// A jamo is one letter wide; a sentence token is a word.
    private var slotWidth: CGFloat { isSyllable ? 56 : 74 }
    private var tileFont: Font { AppFont.hangul(isSyllable ? 24 : 19) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.top, 10)

            answerLine
                .padding(.top, 22)

            Spacer(minLength: 16)

            bankRow

            checkButton
                .padding(.top, 16)
                .padding(.bottom, 14)
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Header

    /// A sentence question shows its translation; a syllable question shows the
    /// word with the block being spelled left out, so the learner can see where
    /// what they are building belongs.
    @ViewBuilder
    private var header: some View {
        if isSyllable {
            VStack(alignment: .leading, spacing: 6) {
                // A word of one block has nothing left once its only syllable
                // is taken out, so the placeholder is dropped rather than shown
                // as a lone empty circle.
                if hasSomethingLeftToShow {
                    Text(maskedWord)
                        .font(AppFont.hangul(30))
                        .foregroundStyle(Color.ink)
                }

                Text(question.answer.gloss)
                    .font(AppFont.ui(17, .bold))
                    .foregroundStyle(Color.ink)

                // The sound is the clue: spelling a block you have only been
                // shown the meaning of is a guess, not a spelling.
                if album.romanizationEnabled {
                    Text(question.answer.romanization)
                        .font(AppFont.ui(14, .semibold))
                        .foregroundStyle(Color.accent700)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text(question.answer.sentence.english)
                .font(AppFont.ui(14))
                .lineSpacing(5)
                .foregroundStyle(Color.ink.opacity(0.55))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// Whether masking the block leaves any of the word behind to read.
    private var hasSomethingLeftToShow: Bool {
        Hangul.syllables(of: question.answer.hangul).count > 1
    }

    /// The word with the target block replaced by a placeholder — by
    /// position, not by matching the character. A word can repeat a syllable
    /// (바나나, 옥수수), so masking the first occurrence of the glyph would
    /// sometimes point at the wrong one.
    private var maskedWord: String {
        let syllables = Hangul.syllables(of: question.answer.hangul)
        guard let blockIndex = question.blockIndex, syllables.indices.contains(blockIndex) else {
            return question.answer.hangul
        }
        return syllables.map { $0.index == blockIndex ? "◯" : $0.glyph }.joined()
    }

    // MARK: - The answer line

    private var answerLine: some View {
        FlowRow(spacing: 10) {
            ForEach(Array(model.placed.enumerated()), id: \.offset) { index, token in
                Button {
                    model.removePlaced(at: index)
                } label: {
                    tile(token)
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Color.brand, lineWidth: 2.75)
                        }
                        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(model.isAnswered)
                .accessibilityLabel("\(token), placed")
            }

            ForEach(0..<emptySlots, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.ink.opacity(0.22),
                                  style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                    .frame(width: slotWidth, height: 46)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - The bank

    private var bankRow: some View {
        FlowRow(spacing: 10) {
            ForEach(Array(model.bank.enumerated()), id: \.offset) { index, token in
                Button {
                    model.place(at: index)
                } label: {
                    tile(token)
                        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(model.isAnswered)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("quiz.bank")
    }

    private func tile(_ token: String) -> some View {
        Text(token)
            .font(tileFont)
            .foregroundStyle(Color.ink)
            .frame(minWidth: isSyllable ? 44 : 0)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Check

    private var checkButton: some View {
        Button {
            model.check()
        } label: {
            Text("Check")
                .font(AppFont.ui(15, .bold))
                .foregroundStyle(Color.neutral100)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
        }
        .buttonStyle(PrimaryCapsuleButtonStyle())
        .disabled(!model.canCheck)
        .opacity(model.canCheck ? 1 : 0.45)
        .accessibilityIdentifier("quiz.check")
    }
}
