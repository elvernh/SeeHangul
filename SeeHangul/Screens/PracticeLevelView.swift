//
//  PracticeLevelView.swift
//  SeeHangul
//
//  Level picker for the Practice tab.
//

import SwiftUI

struct PracticeLevelView: View {
    @Environment(AppState.self) private var album

    var onPick: (PracticeLevel) -> Void = { _ in }
    var onScan: () -> Void = {}

    var body: some View {
        Group {
            if album.savedWords.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        Mascot(expression: .curious, loop: .breathe, size: 96)
                            .padding(.top, 24)
                            .padding(.bottom, 16)

                        Text("Pick your level")
                            .font(AppFont.display(26))
                            .foregroundStyle(Color.ink)
                            .padding(.bottom, 6)

                        Text(subheadText)
                            .font(AppFont.ui(13.5))
                            .foregroundStyle(Color.ink)
                            .opacity(0.55)
                            .padding(.bottom, 24)

                        VStack(spacing: 10) {
                            ForEach(PracticeLevel.allCases) { level in
                                PracticeLevelCard(level: level, wordCount: album.savedWords.count) {
                                    onPick(level)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.bg.ignoresSafeArea())
    }

    private var subheadText: String {
        let count = album.savedWords.count
        if count == 1 {
            return "1 word in your album"
        } else {
            return "\(count) words in your album"
        }
    }

    private var emptyState: some View {
        VStack(spacing: 0) {
            Spacer()

            Mascot(expression: .curious, loop: .breathe, size: 140)

            Text("Nothing to practise yet")
                .font(AppFont.display(26))
                .foregroundStyle(Color.ink)
                .padding(.top, 22)

            Text("Scan something first — the quiz only asks about words you found yourself.")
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

#Preview("Populated") {
    PracticeLevelView()
        .environment(AppState())
}

#Preview("Empty") {
    PracticeLevelView()
        .environment(AppState())
}
