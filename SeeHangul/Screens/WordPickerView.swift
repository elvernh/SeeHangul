//
//  WordPickerView.swift
//  SeeHangul
//
//  The catalog picker used when a captured word needs correcting.
//

import SwiftUI

struct WordPickerView: View {
    private let current: Word?
    private let onPick: (Word) -> Void
    private let onCancel: () -> Void

    @State private var query = ""

    init(current: Word?,
         onPick: @escaping (Word) -> Void,
         onCancel: @escaping () -> Void) {
        self.current = current
        self.onPick = onPick
        self.onCancel = onCancel
    }

    private var filteredWords: [Word] {
        let search = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !search.isEmpty else { return WordCatalog.allWords }

        return WordCatalog.allWords.filter { word in
            word.hangul.localizedCaseInsensitiveContains(search)
                || word.romanization.localizedCaseInsensitiveContains(search)
                || word.gloss.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            searchField
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

            ScrollView {
                LazyVStack(alignment: .leading,
                           spacing: 0,
                           pinnedViews: [.sectionHeaders]) {
                    if filteredWords.isEmpty {
                        Text("No words match that search")
                            .font(AppFont.ui(14, .medium))
                            .foregroundStyle(Color.ink.opacity(0.5))
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 44)
                    } else {
                        ForEach(Word.Room.allCases, id: \.self) { room in
                            roomSection(room)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
        }
        .background(Color.bg.ignoresSafeArea())
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            Text("Pick the right word")
                .font(AppFont.display(27))
                .foregroundStyle(Color.ink)

            Spacer(minLength: 0)

            Button(action: onCancel) {
                Text("Cancel")
                    .font(AppFont.ui(15, .semibold))
                    .foregroundStyle(Color.accent700)
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 14)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(AppFont.ui(15, .semibold))
                .foregroundStyle(Color.ink.opacity(0.42))

            TextField("Search Korean, romanization, or English", text: $query)
                .font(AppFont.ui(15, .medium))
                .foregroundStyle(Color.ink)
                .accessibilityIdentifier("picker.search")
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(AppFont.ui(15, .semibold))
                        .foregroundStyle(Color.ink.opacity(0.35))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 14)
        .background(Color.neutral100, in: Capsule())
    }

    @ViewBuilder
    private func roomSection(_ room: Word.Room) -> some View {
        let words = filteredWords.filter { $0.room == room }
        if !words.isEmpty {
            Section {
                ForEach(words) { word in
                    wordRow(word)
                }
            } header: {
                Text(room.label.uppercased())
                    .font(AppFont.ui(11, .semibold))
                    .tracking(1.1)
                    .foregroundStyle(Color.ink.opacity(0.45))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10)
                    .padding(.top, 16)
                    .padding(.bottom, 7)
                    .background(Color.bg)
            }
        }
    }

    private func wordRow(_ word: Word) -> some View {
        Button {
            onPick(word)
        } label: {
            HStack(spacing: 13) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(word.hangul)
                        .font(AppFont.hangul(20))
                        .foregroundStyle(Color.ink)

                    Text(word.gloss)
                        .font(AppFont.ui(13))
                        .foregroundStyle(Color.ink.opacity(0.55))
                }

                Spacer(minLength: 8)

                RoomTagPill(room: word.room)

                if current?.hangul == word.hangul {
                    Image(systemName: "checkmark.circle.fill")
                        .font(AppFont.ui(18, .bold))
                        .foregroundStyle(Color.accent700)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .padding(.horizontal, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("picker.word")
        .accessibilityLabel("\(word.hangul), \(word.gloss)")
    }
}

#Preview {
    WordPickerView(current: WordCatalog.demoWords.first,
                   onPick: { _ in },
                   onCancel: {})
}
