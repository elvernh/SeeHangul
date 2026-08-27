//
//  ScanResultSheet.swift
//  SeeHangul
//
//  Screen 4 of the handoff — the sheet that rises over the camera once a word
//  has been captured.
//

import SwiftUI

struct ScanResultSheet: View {
    @Environment(AppState.self) private var album

    var word: Word
    var capture: UIImage?
    var onSave: () -> Void
    /// "Details" leaves the sheet for the word's own screen, per the turn-4
    /// navigation rules — a different door from dismissing back to the
    /// viewfinder. It carries the displayed word, which a correction may have
    /// changed.
    var onDetails: (Word) -> Void
    var onDismiss: () -> Void

    @State private var dragOffset: CGFloat = 0
    @State private var displayedWord: Word
    @State private var isShowingWordPicker = false

    init(word: Word,
         capture: UIImage?,
         onSave: @escaping () -> Void,
         onDetails: @escaping (Word) -> Void,
         onDismiss: @escaping () -> Void) {
        self.word = word
        self.capture = capture
        self.onSave = onSave
        self.onDetails = onDetails
        self.onDismiss = onDismiss
        _displayedWord = State(initialValue: word)
    }

    private var isAlreadySaved: Bool { album.isSaved(displayedWord) }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.ink
                .opacity(0.5)
                .background(.ultraThinMaterial.opacity(0.4))
                .ignoresSafeArea()
                .onTapGesture(perform: onDismiss)

            sheet
                .offset(y: dragOffset)
                .gesture(dragToDismiss)
                .transition(.move(edge: .bottom))
        }
        .sheet(isPresented: $isShowingWordPicker) {
            WordPickerView(current: displayedWord,
                           onPick: pick,
                           onCancel: { isShowingWordPicker = false })
        }
        .onChange(of: word) { _, newWord in
            displayedWord = newWord
        }
    }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(Color.ink.opacity(0.16))
                .frame(width: 46, height: 5)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 18)

            tagPill
                .padding(.bottom, 16)

            wordRow

            correctionButton
                .padding(.top, 12)

            Spacer().frame(height: 20)

            sentenceCard

            Spacer().frame(height: 20)

            actions
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 32)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34, style: .continuous)
                .fill(Color.bg)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    // MARK: - Pieces

    private var tagPill: some View {
        Text(isAlreadySaved ? "ALREADY IN YOUR ALBUM" : "NEW OBJECT FOUND")
            .font(AppFont.ui(11, .bold))
            .foregroundStyle(Color.sage700)
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .background(Color.sage300, in: Capsule())
    }

    private var wordRow: some View {
        HStack(alignment: .top, spacing: 16) {
            thumbnail

            VStack(alignment: .leading, spacing: 0) {
                Text(displayedWord.hangul)
                    .font(AppFont.hangul(42))
                    .foregroundStyle(Color.ink)

                Spacer().frame(height: 7)

                if album.romanizationEnabled {
                    Text(displayedWord.romanization)
                        .font(AppFont.ui(12, .semibold))
                        .foregroundStyle(Color.accent700)
                }

                Text(displayedWord.gloss)
                    .font(AppFont.ui(15))
                    .foregroundStyle(Color.ink.opacity(0.58))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            audioButton
        }
    }

    private var thumbnail: some View {
        Group {
            if let capture {
                Image(uiImage: capture)
                    .resizable()
                    .scaledToFill()
                    .saturation(0.78)
            } else {
                StripePattern(colors: [.neutral300, .neutral400], stripeWidth: 8)
                    .saturation(0.78)
            }
        }
        .frame(width: 80, height: 80)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        // The fill-scaled capture spills past the frame, and a clip shape does
        // not clip touches — decorative, so it takes none.
        .allowsHitTesting(false)
    }

    private var audioButton: some View {
        Button {
            SpeechPlayer.shared.speak(displayedWord.hangul)
        } label: {
            Image(systemName: "play.fill")
                .imageScale(.medium)
                .fontWeight(.bold)
                .foregroundStyle(Color.bg)
                .offset(x: 2)
                .frame(width: 50, height: 50)
                .background(Color.sage, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Hear \(displayedWord.gloss) in Korean")
    }

    private var correctionButton: some View {
        Button {
            isShowingWordPicker = true
        } label: {
            Text("Not this? Pick the right word")
                .font(AppFont.ui(13, .semibold))
                .foregroundStyle(Color.accent700)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var sentenceCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(displayedWord.sentence.korean)
                .font(AppFont.hangul(19))
                .lineSpacing(9)
                .foregroundStyle(Color.ink)

            Text(displayedWord.sentence.english)
                .font(AppFont.ui(12.5))
                .lineSpacing(6)
                .foregroundStyle(Color.ink.opacity(0.55))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var actions: some View {
        HStack(spacing: 12) {
            Button(action: onSave) {
                Text(isAlreadySaved ? "Already saved" : "Save to album  +\(AppState.saveReward) XP")
                    .font(AppFont.ui(15, .bold))
                    .foregroundStyle(Color.neutral100)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            }
            .buttonStyle(PrimaryCapsuleButtonStyle())
            .disabled(isAlreadySaved)
            .opacity(isAlreadySaved ? 0.55 : 1)

            Button { onDetails(displayedWord) } label: {
                Text("Details")
                    .font(AppFont.ui(15, .bold))
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 18)
                    .background(Color.ink.opacity(0.07), in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private var dragToDismiss: some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = max(0, value.translation.height)
            }
            .onEnded { value in
                if value.translation.height > 110 {
                    onDismiss()
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        dragOffset = 0
                    }
                }
            }
    }

    private func pick(_ word: Word) {
        ScanFlowModel.active?.correct(to: word)
        displayedWord = word
        isShowingWordPicker = false
    }
}

#Preview {
    ScanResultSheet(word: WordCatalog.demoWords[0],
                    capture: nil,
                    onSave: {},
                    onDetails: { _ in },
                    onDismiss: {})
        .environment(AppState())
        .background(Color.ink)
}
