//
//  HomeView.swift
//  SeeHangul
//
//  The Learn tab from the latest handoff: learner status, today's review and
//  the winding path through every room represented in the album.
//

import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var album

    var onStart: (PracticeDrill, Word?) -> Void = { _, _ in }

    private var words: [Word] { album.savedWords }
    private var rooms: [Word.Room] { PracticePath.rooms(in: words) }

    var body: some View {
        Group {
            if words.isEmpty {
                emptyState
            } else {
                VStack(spacing: 0) {
                    statusStrip
                        .padding(.horizontal, 22)
                        .padding(.bottom, 12)
                        .background(Color.bg)
                        .zIndex(10)

                    ScrollView {
                        LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
                            ReviewCard(dueCount: PracticePath.dueCount(in: words),
                                       totalCount: words.count,
                                       isLocked: !album.canStartPractice) {
                                onStart(.review, nil)
                            }
                            .padding(.horizontal, 22)
                            .padding(.bottom, 8)

                            ForEach(Array(rooms.enumerated()), id: \.element) { index, room in
                                Section {
                                    PracticePathRail(nodes: PracticePath.nodes(in: words, room: room)) { node in
                                        guard node.isTappable else { return }
                                        onStart(node.drill, node.word)
                                    }
                                    .padding(.horizontal, 22)
                                    .padding(.top, 16)
                                    .padding(.bottom, 18)
                                } header: {
                                    roomHeader(room, section: index + 1)
                                }
                            }
                        }
                        .padding(.top, 8)
                    }
                    .scrollIndicators(.hidden)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.bg.ignoresSafeArea())
    }

    private var statusStrip: some View {
        HStack(spacing: 10) {
            statusItem(symbol: "leaf.fill", value: "\(album.streakDays)", foreground: .sage800, icon: .sage)
            statusItem(symbol: "heart.fill", value: "\(album.hearts)", foreground: .accent700, icon: .brand)
            statusItem(symbol: "seal.fill", value: "\(album.xp)", foreground: .accent700, icon: .brand)

            HStack(spacing: 7) {
                DailyGoalRing(count: album.todayCount,
                              goal: album.dailyGoal,
                              size: 22,
                              punchOut: 14,
                              punchColor: .bg)
                Text("\(album.todayCount)/\(album.dailyGoal)")
                    .font(AppFont.display(19))
                    .foregroundStyle(Color.ink)
            }
            .frame(maxWidth: .infinity)
        }
        .safeAreaPadding(.top, 14)
        .accessibilityElement(children: .contain)
    }

    private func statusItem(symbol: String, value: String, foreground: Color, icon: Color) -> some View {
        HStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(icon)
                .frame(width: 20, height: 20)
            Text(value)
                .font(AppFont.display(19))
                .foregroundStyle(foreground)
        }
        .frame(maxWidth: .infinity)
    }

    private func roomHeader(_ room: Word.Room, section: Int) -> some View {
        let progress = PracticePath.progress(in: words, room: room)

        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 7) {
                Text("SECTION \(section) · \(room.label.uppercased())")
                    .font(AppFont.ui(10, .semibold))
                    .tracking(1.1)
                    .foregroundStyle(Color.neutral100.opacity(0.72))
                Text("\(room.label) set")
                    .font(AppFont.display(19))
                    .foregroundStyle(Color.neutral100)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text("\(progress.done) / \(progress.total)")
                .font(AppFont.ui(11, .bold))
                .foregroundStyle(Color.neutral100)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Color.ink.opacity(0.2), in: Capsule())
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Color.brand, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accentButtonShadow()
        .padding(.horizontal, 22)
        .padding(.vertical, 8)
        .background(Color.bg.opacity(0.96))
    }

    private var emptyState: some View {
        VStack(spacing: 0) {
            Spacer()
            Mascot(expression: .curious, loop: .breathe, size: 140)
            Text("Your path starts here")
                .font(AppFont.display(26))
                .foregroundStyle(Color.ink)
                .padding(.top, 22)
            Text("Scan an object and its first Korean lesson will appear on your Learn path.")
                .font(AppFont.ui(14))
                .lineSpacing(5)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.ink.opacity(0.55))
                .frame(maxWidth: 290)
                .padding(.top, 10)
            Spacer()
            Spacer()
        }
    }
}

#Preview {
    HomeView()
        .environment(AppState())
}
