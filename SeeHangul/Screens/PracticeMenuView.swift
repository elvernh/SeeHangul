//
//  PracticeMenuView.swift
//  SeeHangul
//
//  Screen 10 — the practice menu. One loud card for today's review, the
//  winding path through the room the learner is working on, and the drills
//  that ask one kind of question each.
//

import SwiftUI

struct PracticeMenuView: View {
    @Environment(AppState.self) private var album

    var onPick: (PracticeDrill) -> Void = { _ in }
    /// A path node named its own word — the mixed review that follows should
    /// be about that word, not every word in the album.
    var onPickWord: (Word) -> Void = { _ in }
    var onScan: () -> Void = {}

    private var words: [Word] { album.savedWords }
    /// Every room the learner has words in, the one they are working through first.
    private var rooms: [Word.Room] { PracticePath.rooms(in: words) }

    var body: some View {
        Group {
            if words.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        header
                            .padding(.horizontal, 22)

                        PracticeStatsStrip(accuracy: album.quizAccuracy,
                                           sessionsThisWeek: album.sessionsThisWeek,
                                           streakDays: album.streakDays)
                            .padding(.horizontal, 22)
                            .padding(.top, 16)

                        ReviewCard(dueCount: PracticePath.dueCount(in: words),
                                   totalCount: words.count) {
                            onPick(.review)
                        }
                        .padding(.horizontal, 22)
                        .padding(.top, 18)

                        ForEach(rooms, id: \.self) { room in
                            roomSection(room)
                        }

                        drillsSection
                            .padding(.top, 24)

                        Color.clear.frame(height: 26)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.bg.ignoresSafeArea())
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Practice")
                .font(AppFont.display(30))
                .foregroundStyle(Color.ink)
            Text(subtitle)
                .font(AppFont.ui(13, .medium))
                .foregroundStyle(Color.ink.opacity(0.52))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    private var subtitle: String {
        let collected = words.count == 1 ? "1 word collected" : "\(words.count) words collected"
        return "\(collected) · \(PracticePath.dueCount(in: words)) due today"
    }

    // MARK: - The room path

    @ViewBuilder
    private func roomSection(_ room: Word.Room) -> some View {
        let progress = PracticePath.progress(in: words, room: room)

        HStack(alignment: .firstTextBaseline) {
            Text("\(room.label) set")
                .font(AppFont.display(20))
                .foregroundStyle(Color.ink)
            Spacer(minLength: 12)
            Text("\(progress.done) OF \(progress.total) DONE")
                .font(AppFont.ui(11, .bold))
                .tracking(0.9)
                .foregroundStyle(Color.ink.opacity(0.45))
        }
        .padding(.horizontal, 22)
        .padding(.top, 26)

        PracticePathRail(nodes: PracticePath.nodes(in: words, room: room)) { node in
            // A word node runs the mixed review, scoped to that word; the
            // capstone runs the room boss.
            if let word = node.word {
                onPickWord(word)
            } else {
                onPick(.boss)
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 16)
    }

    // MARK: - Other drills

    private var drillsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Other drills")
                .font(AppFont.display(20))
                .foregroundStyle(Color.ink)

            VStack(spacing: 10) {
                ForEach(PracticeDrill.drills) { drill in
                    DrillRow(drill: drill,
                             isUnlocked: drill.isUnlocked(in: words),
                             badge: badge(for: drill)) {
                        onPick(drill)
                    }
                }
            }
        }
        .padding(.horizontal, 22)
    }

    /// An open drill advertises its XP; a locked one says what it is waiting for.
    private func badge(for drill: PracticeDrill) -> String {
        guard !drill.isUnlocked(in: words) else { return drill.reward }
        return "\(drill.wordsNeeded(in: words)) left"
    }

    // MARK: - Empty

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

#Preview("Empty") {
    PracticeMenuView()
        .environment(AppState())
}
