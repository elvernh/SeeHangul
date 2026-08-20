//
//  HomePlaceholderView.swift
//  SeeHangul
//

import SwiftUI

/// Stands in until Home (screen 2) is built. Enough of it exists to reach the
/// scanner and to see what a scan changed.
struct HomePlaceholderView: View {
    @Environment(AppState.self) private var album

    var onOpenCamera: () -> Void
    var onFinishSession: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("안녕, Mira")
                .font(AppFont.display(32))
                .foregroundStyle(Color.ink)

            Text("\(album.todayCount) of \(album.dailyGoal) objects today · \(album.xp) XP · \(album.savedWords.count) in your album")
                .font(AppFont.ui(13, .semibold))
                .foregroundStyle(Color.ink.opacity(0.5))

            Button(action: onOpenCamera) {
                Text("Open camera")
                    .font(AppFont.ui(16, .bold))
                    .foregroundStyle(Color.neutral100)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 19)
            }
            .buttonStyle(PrimaryCapsuleButtonStyle())

            Button("Finish a practice session", action: onFinishSession)
                .font(AppFont.ui(13, .semibold))
                .foregroundStyle(Color.sage700)

            if !album.savedWords.isEmpty {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(album.savedWords) { word in
                            HStack(spacing: 12) {
                                Text(word.hangul)
                                    .font(AppFont.hangul(22))
                                Text(word.gloss)
                                    .font(AppFont.ui(13, .medium))
                                    .foregroundStyle(Color.ink.opacity(0.5))
                                Spacer()
                                Text(word.room.label)
                                    .font(AppFont.ui(11, .bold))
                                    .foregroundStyle(Color.sage700)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.sage300, in: Capsule())
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                        }
                    }
                }
            }

            Spacer()
        }
        .padding(.horizontal, 24)
        .safeAreaPadding(.top, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.bg.ignoresSafeArea())
    }
}
