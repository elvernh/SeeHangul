//
//  PracticeMenuView.swift
//  SeeHangul
//
//  The latest Practice tab: one tactile flashcard built from the learner's
//  album, followed by the focused game formats.
//

import SwiftUI

struct PracticeMenuView: View {
    @Environment(AppState.self) private var album

    var onPick: (PracticeDrill) -> Void = { _ in }
    var onScan: () -> Void = {}

    @State private var isFlipped = false
    @State private var cardIndex = 0
    @State private var isShufflingCard = false
    @State private var isBehindDeck = false

    private var words: [Word] { album.savedWords }
    private var cardWord: Word? {
        guard !words.isEmpty else { return nil }
        return words[cardIndex % words.count]
    }
    private var nextCardWord: Word? {
        guard !words.isEmpty else { return nil }
        return words[(cardIndex + 1) % words.count]
    }

    var body: some View {
        Group {
            if words.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        header
                        flashcard.padding(.top, 20)
                        flashcardActions.padding(.top, 12)
                        drillsSection
                            .padding(.top, 28)
                            .padding(.bottom, 30)
                    }
                    .padding(.horizontal, 22)
                }
                .scrollIndicators(.hidden)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.bg.ignoresSafeArea())
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("Practice")
                .font(AppFont.display(30))
                .foregroundStyle(Color.ink)
            Text("Flashcards and games built from the \(words.count) words in your album.")
                .font(AppFont.ui(13, .medium))
                .foregroundStyle(Color.ink.opacity(0.52))
        }
        .safeAreaPadding(.top, 20)
    }

    private var flashcard: some View {
        Button {
            withAnimation(.spring(response: 0.48, dampingFraction: 0.82)) {
                isFlipped.toggle()
            }
        } label: {
            ZStack(alignment: .top) {
                cardLayer(offset: 14, scale: 0.93, opacity: 0.48)

                flashcardFace(flipped: false, word: nextCardWord)
                    .scaleEffect(x: isShufflingCard ? 1 : 0.965,
                                 y: 1,
                                 anchor: .top)
                    .offset(y: isShufflingCard ? 0 : 7)
                    .zIndex(0)

                ZStack {
                    flashcardFace(flipped: false, word: cardWord)
                        .opacity(isFlipped ? 0 : 1)

                    flashcardFace(flipped: true, word: cardWord)
                        .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                        .opacity(isFlipped ? 1 : 0)
                }
                .rotation3DEffect(.degrees(isFlipped ? 180 : 0),
                                  axis: (x: 0, y: 1, z: 0),
                                  perspective: 0.65)
                .rotationEffect(.degrees(isShufflingCard ? (isBehindDeck ? -1.5 : 3) : 0))
                .offset(x: isShufflingCard && !isBehindDeck ? 44 : 0,
                        y: isShufflingCard ? (isBehindDeck ? 14 : 5) : 0)
                .zIndex(isBehindDeck ? -1 : 1)
            }
            .padding(.bottom, 14)
            .contentShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isShufflingCard)
        .accessibilityLabel(isFlipped ? "Meaning: \(cardWord?.gloss ?? "")" : "Flashcard: \(cardWord?.hangul ?? "")")
        .accessibilityHint("Double tap to flip")
    }

    private func cardLayer(offset: CGFloat, scale: CGFloat, opacity: Double) -> some View {
        RoundedRectangle(cornerRadius: 30, style: .continuous)
            .fill(Color.neutral100.opacity(opacity))
            .overlay {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .strokeBorder(Color.ink.opacity(0.06), lineWidth: 1)
            }
            .frame(maxWidth: .infinity, minHeight: 268)
            .scaleEffect(x: scale, y: 1, anchor: .top)
            .offset(y: offset)
    }

    private func flashcardFace(flipped: Bool, word: Word?) -> some View {
        VStack(spacing: 14) {
            Text(flipped ? "MEANING" : "FLASHCARD · \(PracticePath.dueCount(in: words)) DUE")
                .font(AppFont.ui(10, .semibold))
                .tracking(1.1)
                .foregroundStyle(Color.ink.opacity(0.4))
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 0)

            if let word {
                Text(flipped ? word.gloss.lowercased() : word.hangul)
                    .font(flipped ? AppFont.display(40) : AppFont.hangul(76))
                    .foregroundStyle(Color.ink)

                Text(flipped ? sentence(for: word) : scanContext(for: word))
                    .font(AppFont.ui(13))
                    .lineSpacing(4)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.ink.opacity(0.5))
                    .frame(maxWidth: 250)
            }

            Spacer(minLength: 0)

            HStack {
                Text(flipped ? "Tap to flip back" : "Tap to reveal")
                    .font(AppFont.ui(11, .semibold))
                    .foregroundStyle(Color.ink.opacity(0.38))
                Spacer()
                HStack(spacing: 5) {
                    dot(active: !flipped)
                    dot(active: flipped)
                }
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity, minHeight: 268)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .cardShadow()
    }

    private func dot(active: Bool) -> some View {
        Circle()
            .fill(active ? Color.brand : Color.ink.opacity(0.18))
            .frame(width: 7, height: 7)
    }

    private var flashcardActions: some View {
        HStack(spacing: 10) {
            flashcardButton("Still learning",
                            foreground: .ink,
                            background: Color.ink.opacity(0.07),
                            action: nextCard)
            flashcardButton("Got it",
                            foreground: .bg,
                            background: .sage,
                            action: returnCardToStack)
        }
    }

    private func flashcardButton(_ title: String,
                                 foreground: Color,
                                 background: Color,
                                 action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.ui(13, .bold))
                .foregroundStyle(foreground)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(background, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(isShufflingCard)
    }

    private func nextCard() {
        withAnimation(.easeInOut(duration: 0.2)) {
            isFlipped = false
            cardIndex = (cardIndex + 1) % words.count
        }
    }

    private func returnCardToStack() {
        guard !isShufflingCard else { return }

        withAnimation(.easeInOut(duration: 0.18)) {
            isFlipped = false
            isShufflingCard = true
        }

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(180))
            withAnimation(.spring(response: 0.34, dampingFraction: 0.88)) {
                isBehindDeck = true
            }
            try? await Task.sleep(for: .milliseconds(300))
            cardIndex = (cardIndex + 1) % words.count
            isShufflingCard = false
            isBehindDeck = false
        }
    }

    private var drillsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Other drills")
                .font(AppFont.display(20))
                .foregroundStyle(Color.ink)

            VStack(spacing: 10) {
                ForEach([PracticeDrill.listen, .syllable, .boss]) { drill in
                    DrillRow(drill: drill,
                             isUnlocked: drill.isUnlocked(in: words) && album.canStartPractice,
                             badge: badge(for: drill)) {
                        onPick(drill)
                    }
                }
            }
        }
    }

    private func badge(for drill: PracticeDrill) -> String {
        guard drill.isUnlocked(in: words) else { return "\(drill.wordsNeeded(in: words)) left" }
        guard album.canStartPractice else { return "Out of hearts" }
        return drill.reward
    }

    private func scanContext(for word: Word) -> String {
        guard let date = word.scannedAt else { return "Scanned in your \(word.room.label.lowercased())." }
        return "Scanned in your \(word.room.label.lowercased()) on \(date.formatted(.dateTime.weekday(.wide)))."
    }

    private func sentence(for word: Word) -> String {
        "\(word.sentence.korean) — \(word.sentence.english.lowercased())"
    }

    private var emptyState: some View {
        VStack(spacing: 0) {
            Spacer()
            Mascot(expression: .curious, loop: .breathe, size: 140)
            Text("Nothing to practise yet")
                .font(AppFont.display(26))
                .foregroundStyle(Color.ink)
                .padding(.top, 22)
            Text("Scan something first — your flashcards only use words you found yourself.")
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
    }
}

#Preview("Empty") {
    PracticeMenuView()
        .environment(AppState())
}
