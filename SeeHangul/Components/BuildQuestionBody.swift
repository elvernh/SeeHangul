//
//  BuildQuestionBody.swift
//  SeeHangul
//
//  The sentence-building question: tap tiles out of the bank into the answer
//  line, in order. The tile treatment is the handoff's `2c` alternative —
//  filled slots on `neutral-100` with an `accent` border, empty ones dashed.
//

import SwiftUI

struct BuildQuestionBody: View {
    let model: PracticeModel
    let question: QuizQuestion

    private var emptySlots: Int { max(0, question.tokens.count - model.placed.count) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(question.answer.sentence.english)
                .font(AppFont.ui(14))
                .lineSpacing(5)
                .foregroundStyle(Color.ink.opacity(0.55))
                .frame(maxWidth: .infinity, alignment: .leading)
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
                    .frame(width: 74, height: 46)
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
    }

    private func tile(_ token: String) -> some View {
        Text(token)
            .font(AppFont.hangul(19))
            .foregroundStyle(Color.ink)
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
    }
}

/// Wraps its children onto as many lines as they need. `Layout` rather than a
/// `LazyVGrid`, because tiles are as wide as their word.
struct FlowRow: Layout {
    var spacing: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let rows = layout(subviews: subviews, width: width)
        let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: width == .infinity ? rows.map(\.width).max() ?? 0 : width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in layout(subviews: subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func layout(subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = []
        var row = Row()

        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let projected = row.width == 0 ? size.width : row.width + spacing + size.width

            if projected > width, !row.indices.isEmpty {
                rows.append(row)
                row = Row()
                row.indices = [index]
                row.width = size.width
                row.height = size.height
            } else {
                row.indices.append(index)
                row.width = projected
                row.height = max(row.height, size.height)
            }
        }
        if !row.indices.isEmpty { rows.append(row) }
        return rows
    }
}

#Preview {
    let question = QuizQuestion(
        answer: WordCatalog.demoWords[0],
        prompt: "Put the sentence together.",
        kind: .build(tokens: ["의자에", "앉으세요."], bank: ["앉으세요.", "의자에", "빵을"]))

    return BuildQuestionBody(model: PracticeModel(questions: [question]), question: question)
        .background(Color.bg)
}
