//
//  AlbumView.swift
//  SeeHangul
//
//  Screen 5 — the object dictionary. Everything the learner scanned, newest
//  first, filtered by the room it was found in. A row pushes screen 6.
//

import SwiftUI

struct AlbumView: View {
    @Environment(AppState.self) private var album

    /// Held by `MainTabView` so the tab bar can step aside for the detail screen.
    @Binding var path: [Word]
    var onPractice: () -> Void = {}

    @State private var selectedRoom: Word.Room?

    private var rooms: [Word.Room] { AlbumSummary.rooms(in: album.savedWords) }

    /// A room that has left the album (a reset, say) falls back to "All".
    private var activeRoom: Word.Room? {
        guard let selectedRoom, rooms.contains(selectedRoom) else { return nil }
        return selectedRoom
    }

    private var words: [Word] { AlbumSummary.words(album.savedWords, in: activeRoom) }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header

                    if !rooms.isEmpty {
                        Spacer().frame(height: 18)
                        chips
                    }

                    Spacer().frame(height: 16)

                    rows
                        .padding(.horizontal, 24)

                    Spacer().frame(height: 22)
                }
            }
            .scrollIndicators(.hidden)
            .safeAreaPadding(.top, 22)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color.bg.ignoresSafeArea())
            .toolbarVisibility(.hidden, for: .navigationBar)
            .navigationDestination(for: Word.self) { word in
                WordDetailView(word: word,
                               onBack: { if !path.isEmpty { path.removeLast() } },
                               onPractice: onPractice)
                .toolbarVisibility(.hidden, for: .navigationBar)
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Your album")
                .font(AppFont.display(32))
                .foregroundStyle(Color.ink)

            Text(AlbumSummary.subtitle(for: album.savedWords))
                .font(AppFont.ui(14))
                .foregroundStyle(Color.ink.opacity(0.55))
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Filter chips

    private var chips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                chip(for: nil)
                ForEach(rooms, id: \.self) { room in
                    chip(for: room)
                }
            }
            .padding(.horizontal, 24)
        }
        .scrollIndicators(.hidden)
    }

    /// `nil` is the "All" chip: selected, it fills with `text`.
    private func chip(for room: Word.Room?) -> some View {
        let isSelected = activeRoom == room

        return Button {
            selectedRoom = room
        } label: {
            Text(room?.label ?? "All")
                .font(AppFont.ui(12, isSelected ? .bold : .semibold))
                .foregroundStyle(isSelected ? Color.bg : (room?.tagForeground ?? Color.ink.opacity(0.55)))
                .padding(.horizontal, 15)
                .padding(.vertical, 9)
                .background(isSelected ? Color.ink : (room?.tagBackground ?? Color.ink.opacity(0.07)),
                            in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    // MARK: - Rows

    private var rows: some View {
        VStack(spacing: 10) {
            ForEach(words) { word in
                Button {
                    path.append(word)
                } label: {
                    row(word)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(word.hangul), \(word.gloss)")
                .accessibilityHint("Opens the word")
            }

            emptySlot
        }
    }

    private func row(_ word: Word) -> some View {
        HStack(spacing: 14) {
            thumbnail(word)

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(word.hangul)
                        .font(AppFont.hangul(22))
                        .foregroundStyle(Color.ink)

                    if album.romanizationEnabled {
                        Text(word.romanization)
                            .font(AppFont.ui(12, .semibold))
                            .foregroundStyle(Color.accent700)
                    }
                }

                Spacer().frame(height: 5)

                Text(word.gloss)
                    .font(AppFont.ui(13, .medium))
                    .foregroundStyle(Color.ink.opacity(0.52))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 7) {
                RoomTagPill(room: word.room)
                MasteryDots(level: word.masteryLevel)
            }
        }
        .padding(.leading, 12)
        .padding(.trailing, 16)
        .padding(.vertical, 12)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    /// The learner's own capture, washed the way the system treats every photo.
    private func thumbnail(_ word: Word) -> some View {
        Group {
            if let photo = album.photo(for: word) {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
            } else {
                StripePattern(colors: [.neutral300, .neutral400], stripeWidth: 7)
            }
        }
        .saturation(0.75)
        .frame(width: 58, height: 58)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        // The fill-scaled capture spills past the frame, and a clip shape does
        // not clip touches — decorative, so it takes none.
        .allowsHitTesting(false)
    }

    // MARK: - Empty slot

    /// The dashed row is the album's own nudge: it appears while today's goal is
    /// still short, and reads differently before the first word ever lands.
    @ViewBuilder
    private var emptySlot: some View {
        if album.todayCount < album.dailyGoal {
            HStack(spacing: 14) {
                Text("?")
                    .font(AppFont.hangul(24))
                    .foregroundStyle(Color.ink.opacity(0.4))
                    .frame(width: 52, height: 52)
                    .background(Color.ink.opacity(0.06), in: Circle())

                Text(emptySlotMessage)
                    .font(AppFont.ui(13, .medium))
                    .lineSpacing(5)
                    .foregroundStyle(Color.ink.opacity(0.45))
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.ink.opacity(0.16), style: StrokeStyle(lineWidth: 2, dash: [7, 6]))
            )
            .accessibilityElement(children: .combine)
        }
    }

    private var emptySlotMessage: String {
        album.savedWords.isEmpty
            ? "Nothing here yet. Scan your first object and it lands right here."
            : "Scan one more object today to keep the streak."
    }
}

#Preview {
    @Previewable @State var path: [Word] = []

    return AlbumView(path: $path)
        .environment(AppState())
}
