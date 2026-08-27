//
//  WordDetailView.swift
//  SeeHangul
//
//  Screen 6 — one word, pushed from the album. A focused flow: no tab bar, one
//  back control, and the letter-by-letter breakdown derived by `Hangul`.
//

import SwiftUI

struct WordDetailView: View {
    @Environment(AppState.self) private var album

    var word: Word
    var onBack: () -> Void = {}
    var onPractice: () -> Void = {}

    private var capture: UIImage? { album.capture(of: word) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero

                card
                    .padding(.horizontal, 20)
                    .padding(.top, -34)

                section("In a sentence") { sentenceCard }

                section("Letter by letter") { breakdown }

                practiceButton
                    .padding(.horizontal, 24)
                    .padding(.top, 22)
                    .padding(.bottom, 30)
            }
        }
        .scrollIndicators(.hidden)
        .background(Color.bg.ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
    }

    // MARK: - Hero

    private var hero: some View {
        Group {
            if let capture {
                Image(uiImage: capture)
                    .resizable()
                    .scaledToFill()
            } else {
                StripePattern(colors: [.neutral300, .neutral400], stripeWidth: 10)
            }
        }
        .saturation(0.8)
        .frame(height: 310)
        .frame(maxWidth: .infinity)
        .clipped()
        .overlay(alignment: .topLeading) {
            backButton.padding(.leading, 20).padding(.top, 74)
        }
        .overlay(alignment: .topTrailing) {
            if capture != nil {
                TagPill(text: "SCANNED BY YOU",
                        background: Color.bg.opacity(0.85),
                        foreground: Color.accent700,
                        size: .detail)
                .padding(.trailing, 20)
                .padding(.top, 74)
            }
        }
    }

    private var backButton: some View {
        Button(action: onBack) {
            Image(systemName: "chevron.left")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.ink)
                .frame(width: 38, height: 38)
                .background(Color.bg.opacity(0.85), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back to your album")
    }

    // MARK: - Word card

    private var card: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(word.hangul)
                        .font(AppFont.hangul(46))
                        .foregroundStyle(Color.ink)

                    Spacer().frame(height: 8)

                    if album.romanizationEnabled {
                        Text(word.romanization)
                            .font(AppFont.ui(14, .semibold))
                            .foregroundStyle(Color.accent700)
                            .padding(.bottom, 3)
                    }

                    Text(word.gloss)
                        .font(AppFont.ui(16))
                        .foregroundStyle(Color.ink.opacity(0.58))
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                audioButton
            }

            Spacer().frame(height: 20)

            tagRow
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .cardShadow()
    }

    private var audioButton: some View {
        Button {
            SpeechPlayer.shared.speak(word.hangul)
        } label: {
            Image(systemName: "play.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Color.bg)
                .offset(x: 2)
                .frame(width: 52, height: 52)
                .background(Color.sage, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Hear \(word.gloss) in Korean")
    }

    private var tagRow: some View {
        HStack(spacing: 8) {
            TagPill(text: "NOUN",
                    background: Color.accent200,
                    foreground: Color.accent700,
                    size: .detail)

            RoomTagPill(room: word.room, size: .detail)

            TagPill(text: "TOPIK \(word.topikLevel)",
                    background: Color.ink.opacity(0.07),
                    foreground: Color.ink.opacity(0.55),
                    size: .detail)
        }
    }

    // MARK: - Sections

    private func section<Content: View>(_ title: String,
                                        @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(AppFont.display(20))
                .foregroundStyle(Color.ink)

            content()
        }
        .padding(.horizontal, 24)
        .padding(.top, 22)
    }

    private var sentenceCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(word.sentence.korean)
                .font(AppFont.hangul(19))
                .lineSpacing(9)
                .foregroundStyle(Color.ink)

            Text(word.sentence.english)
                .font(AppFont.ui(13))
                .lineSpacing(6)
                .foregroundStyle(Color.ink.opacity(0.55))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    /// Derived from the syllables, never authored — see `Hangul`. One row per
    /// syllable, so 아침 reads as 아 = ㅇ + ㅏ over 침 = ㅊ + ㅣ + ㅁ rather than
    /// as one line that runs off the screen.
    private var breakdown: some View {
        VStack(spacing: 10) {
            ForEach(word.syllables) { syllable in
                HStack(spacing: 10) {
                    syllableCard(syllable)

                    ForEach(syllable.letters) { letter in
                        letterCard(letter)
                    }

                    // Keep the letter columns lined up down the rows: a
                    // syllable without a final consonant leaves its slot empty.
                    ForEach(syllable.letters.count ..< Hangul.lettersPerSyllable, id: \.self) { _ in
                        Color.clear.frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private func syllableCard(_ syllable: Hangul.Syllable) -> some View {
        VStack(spacing: 6) {
            Text(syllable.glyph)
                .font(AppFont.hangul(26))
                .foregroundStyle(Color.accent700)

            Text(syllable.sound)
                .font(AppFont.ui(10, .semibold))
                .foregroundStyle(Color.accent700.opacity(0.7))
        }
        .frame(width: 66)
        .padding(.vertical, 14)
        .background(Color.accent200, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(syllable.glyph), \(syllable.sound)")
    }

    private func letterCard(_ jamo: Jamo) -> some View {
        VStack(spacing: 6) {
            Text(jamo.glyph)
                .font(AppFont.hangul(26))
                .foregroundStyle(Color.brand)

            Text(jamo.sound)
                .font(AppFont.ui(10, .semibold))
                .foregroundStyle(Color.ink.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 10)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var practiceButton: some View {
        Button(action: onPractice) {
            Text("Practice this word")
                .font(AppFont.ui(15, .bold))
                .foregroundStyle(Color.neutral100)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
        }
        .buttonStyle(PrimaryCapsuleButtonStyle())
    }
}

#Preview {
    WordDetailView(word: WordCatalog.demoWords[0])
        .environment(AppState())
}
