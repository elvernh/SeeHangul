//
//  ProfileView.swift
//  SeeHangul
//
//  Screen 9 — what the learner has built up, and the three settings that
//  follow them around the app.
//

import SwiftUI

struct ProfileView: View {
    @Environment(AppState.self) private var album
    @Environment(AccountModel.self) private var account

    var body: some View {
        @Bindable var album = album

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header

                statGrid
                    .padding(.top, 22)

                section("Stickers") { stickerRow }

                section("Settings") { settings($album) }

                Spacer().frame(height: 30)
            }
            .padding(.horizontal, 24)
        }
        .scrollIndicators(.hidden)
        .safeAreaPadding(.top, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.bg.ignoresSafeArea())
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 16) {
            StripePattern(colors: [.neutral300, .neutral400], stripeWidth: 8)
                .frame(width: 76, height: 76)
                .clipShape(Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 6) {
                Text(account.displayName.isEmpty ? "Learner" : account.displayName)
                    .font(AppFont.display(26))
                    .foregroundStyle(Color.ink)

                Text("Level \(album.level) · learning since \(joinedMonth)")
                    .font(AppFont.ui(13, .medium))
                    .foregroundStyle(Color.ink.opacity(0.52))
            }
        }
    }

    private var joinedMonth: String {
        account.joinedAt.formatted(.dateTime.month(.wide))
    }

    // MARK: - Stats

    private var statGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                  spacing: 12) {
            statCard(value: "\(album.streakDays)",
                     label: "day streak · best \(album.bestStreak)",
                     background: .neutral100,
                     valueColor: .ink,
                     labelColor: Color.ink.opacity(0.5))

            statCard(value: "\(album.savedWords.count)",
                     label: "objects named",
                     background: .neutral100,
                     valueColor: .ink,
                     labelColor: Color.ink.opacity(0.5))

            statCard(value: "\(album.xp)",
                     label: "XP · \(xpToNextLevel) to level \(album.level + 1)",
                     background: .sage,
                     valueColor: .bg,
                     labelColor: Color.bg.opacity(0.78))

            statCard(value: accuracyLabel,
                     label: "quiz accuracy",
                     background: .neutral100,
                     valueColor: .ink,
                     labelColor: Color.ink.opacity(0.5))
        }
    }

    private var xpToNextLevel: Int { album.level * 100 - album.xp }

    private var accuracyLabel: String {
        guard let accuracy = album.quizAccuracy else { return "—" }
        return "\(Int((accuracy * 100).rounded()))%"
    }

    private func statCard(value: String,
                          label: String,
                          background: Color,
                          valueColor: Color,
                          labelColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(value)
                .font(AppFont.display(30))
                .foregroundStyle(valueColor)
            Text(label)
                .font(AppFont.ui(11, .semibold))
                .lineSpacing(3)
                .foregroundStyle(labelColor)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(background, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: - Stickers

    /// One circle per room the learner has filled, then a dashed slot counting
    /// the rooms still open.
    private var stickerRow: some View {
        let earned = AlbumSummary.rooms(in: album.savedWords).filter { room in
            album.savedWords.filter { $0.room == room }.count >= AlbumSummary.wordsPerSticker
        }
        let grounds: [Color] = [.brand, .sage, .ink, .accent200]
        let remaining = Word.Room.allCases.count - earned.count

        return FlowRow(spacing: 10) {
            ForEach(Array(earned.enumerated()), id: \.offset) { index, room in
                let ground = grounds[index % grounds.count]
                Text(glyph(for: room))
                    .font(AppFont.hangul(26))
                    .foregroundStyle(ground == .accent200 ? Color.accent700 : Color.neutral100)
                    .frame(width: 62, height: 62)
                    .background(ground, in: Circle())
                    .accessibilityLabel("\(room.label) sticker")
            }

            if remaining > 0 {
                Text("\(remaining) left")
                    .font(AppFont.ui(11, .semibold))
                    .foregroundStyle(Color.ink.opacity(0.35))
                    .frame(width: 62, height: 62)
                    .background {
                        Circle().strokeBorder(Color.ink.opacity(0.2),
                                              style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                    }
            }
        }
    }

    private func glyph(for room: Word.Room) -> String {
        let words = album.savedWords.filter { $0.room == room }
        return words.last.map { String($0.hangul.prefix(1)) } ?? "한"
    }

    // MARK: - Settings

    private func settings(_ album: Bindable<AppState>) -> some View {
        VStack(spacing: 10) {
            settingRow(title: "Show romanization",
                       subtitle: "Turn it off once Hangul feels comfortable") {
                DesignSwitch(isOn: album.romanizationEnabled, label: "Show romanization")
            }

            settingRow(title: "Evening nudge",
                       subtitle: "One reminder at 8pm if you haven’t scanned") {
                DesignSwitch(isOn: album.eveningNudgeEnabled, label: "Evening nudge")
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Daily goal")
                    .font(AppFont.ui(14, .bold))
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(AppState.dailyGoalOptions, id: \.self) { goal in
                    GoalOptionRow(goal: goal,
                                  isSelected: album.wrappedValue.dailyGoal == goal,
                                  select: { album.wrappedValue.dailyGoal = goal })
                }
            }

            Button {
                account.signOut()
            } label: {
                Text("Sign out")
                    .font(AppFont.ui(14, .bold))
                    .foregroundStyle(Color.accent700)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private func settingRow<Control: View>(title: String,
                                           subtitle: String,
                                           @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(AppFont.ui(14, .bold))
                    .foregroundStyle(Color.ink)
                Text(subtitle)
                    .font(AppFont.ui(12))
                    .lineSpacing(3)
                    .foregroundStyle(Color.ink.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            control()
        }
        .padding(18)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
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
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 26)
    }
}

#Preview {
    ProfileView()
        .environment(AppState())
        .environment(AccountModel(start: .home))
}
