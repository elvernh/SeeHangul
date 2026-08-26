//
//  ProfileView.swift
//  SeeHangul
//
//  Screen 9 — who the learner is, what they have built up, and the settings
//  that follow them around the app. XP is a running total, not a ladder: there
//  is no level to reach, only a number that keeps going up.
//

import SwiftUI

struct ProfileView: View {
    @Environment(AppState.self) private var album
    @Environment(AccountModel.self) private var account

    @State private var isEditing = false

    var body: some View {
        @Bindable var album = album

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                identity

                xpBanner
                    .padding(.top, 22)

                statGrid
                    .padding(.top, 12)

                section("Sticker case", trailing: stickerTally) { stickerCase }

                section("Settings") { settings($album) }

                Spacer().frame(height: 30)
            }
            .padding(.horizontal, 24)
        }
        .scrollIndicators(.hidden)
        .safeAreaPadding(.top, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.bg.ignoresSafeArea())
        .sheet(isPresented: $isEditing) {
            EditProfileView(stickers: stickers,
                            initialName: name,
                            initialAvatar: account.avatar,
                            onSave: { name, avatar in
                                account.updateProfile(name: name, avatar: avatar)
                                isEditing = false
                            },
                            onCancel: { isEditing = false })
        }
    }

    private var name: String {
        account.displayName.isEmpty ? "Learner" : account.displayName
    }

    private var stickers: [EarnedSticker] { StickerCase.earned(in: album.savedWords) }

    // MARK: - Identity

    /// The avatar leads: it is the one thing on this screen the learner made.
    private var identity: some View {
        VStack(spacing: 14) {
            AvatarView(avatar: account.avatar,
                       sticker: account.avatar.worn(from: stickers),
                       size: 112,
                       isAnimated: true)
                .accessibilityIdentifier("Profile avatar")

            VStack(spacing: 5) {
                Text(name)
                    .font(AppFont.display(26))
                    .foregroundStyle(Color.ink)

                Text("Learning since \(joinedMonth)")
                    .font(AppFont.ui(13, .medium))
                    .foregroundStyle(Color.ink.opacity(0.52))
            }

            Button {
                isEditing = true
            } label: {
                Text("Edit profile")
                    .font(AppFont.ui(14, .bold))
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 26)
                    .padding(.vertical, 13)
            }
            .buttonStyle(.neutralCapsule)
            .accessibilityIdentifier("Edit profile")
        }
        .frame(maxWidth: .infinity)
    }

    private var joinedMonth: String {
        account.joinedAt.formatted(.dateTime.month(.wide))
    }

    // MARK: - XP

    /// The running total, in the sage voice. No ceiling, no next level — the
    /// only thing under it is what earned the last of it.
    private var xpBanner: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(album.xp)")
                    .font(AppFont.display(40))
                    .foregroundStyle(Color.bg)
                    .contentTransition(.numericText())

                Text("total XP")
                    .font(AppFont.ui(12, .semibold))
                    .tracking(0.6)
                    .foregroundStyle(Color.bg.opacity(0.78))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(xpHint)
                .font(AppFont.ui(12, .medium))
                .lineSpacing(3)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(Color.bg.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 132, alignment: .trailing)
        }
        .padding(22)
        .background(Color.sage, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(album.xp) total XP")
    }

    private var xpHint: String {
        album.xp == 0
            ? "Scan an object for \(AppState.saveReward) XP."
            : "\(AppState.saveReward) XP a scan · \(SessionResult.xpPerCorrect) XP a right answer"
    }

    // MARK: - Stats

    private var statGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                  spacing: 12) {
            statCard(value: "\(album.streakDays)",
                     label: "day streak · best \(album.bestStreak)")

            statCard(value: "\(album.savedWords.count)",
                     label: "objects named")

            statCard(value: "\(stickers.count)",
                     label: stickers.count == 1 ? "sticker earned" : "stickers earned")

            statCard(value: accuracyLabel,
                     label: "quiz accuracy")
        }
    }

    private var accuracyLabel: String {
        guard let accuracy = album.quizAccuracy else { return "—" }
        return "\(Int((accuracy * 100).rounded()))%"
    }

    private func statCard(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(value)
                .font(AppFont.display(30))
                .foregroundStyle(Color.ink)
            Text(label)
                .font(AppFont.ui(11, .semibold))
                .lineSpacing(3)
                .foregroundStyle(Color.ink.opacity(0.5))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: - Sticker case

    private var stickerTally: String {
        "\(stickers.count)/\(Word.Room.allCases.count)"
    }

    /// Every room has a slot. Earned ones are filled and can be worn; locked
    /// ones show how far off they are, so the case doubles as a to-do list.
    private var stickerCase: some View {
        FlowRow(spacing: 12) {
            ForEach(StickerCase.slots(in: album.savedWords)) { slot in
                if let glyph = slot.glyph {
                    earnedSlot(slot.room, glyph: glyph)
                } else {
                    lockedSlot(slot)
                }
            }
        }
    }

    private func earnedSlot(_ room: Word.Room, glyph: String) -> some View {
        let isWorn = account.avatar.pinnedSticker == room.rawValue

        return VStack(spacing: 7) {
            Text(glyph)
                .font(AppFont.hangul(26))
                .foregroundStyle(room.stickerForeground)
                .frame(width: 62, height: 62)
                .background(room.stickerBackground, in: Circle())
                .overlay {
                    Circle().strokeBorder(isWorn ? Color.brand : .clear, lineWidth: 2.5)
                }

            Text(isWorn ? "worn" : room.label)
                .font(AppFont.ui(10, .semibold))
                .foregroundStyle(isWorn ? Color.accent700 : Color.ink.opacity(0.5))
        }
        .frame(width: 74)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(isWorn ? "\(room.label) sticker, worn on your avatar" : "\(room.label) sticker")
    }

    private func lockedSlot(_ slot: StickerCase.Slot) -> some View {
        VStack(spacing: 7) {
            Text(slot.progress)
                .font(AppFont.ui(12, .bold))
                .foregroundStyle(Color.ink.opacity(0.35))
                .frame(width: 62, height: 62)
                .background {
                    Circle().strokeBorder(Color.ink.opacity(0.2),
                                          style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                }

            Text(slot.room.label)
                .font(AppFont.ui(10, .semibold))
                .foregroundStyle(Color.ink.opacity(0.35))
        }
        .frame(width: 74)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(slot.room.label) sticker locked, \(slot.progress)")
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
                                        trailing: String? = nil,
                                        @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(AppFont.display(20))
                    .foregroundStyle(Color.ink)

                if let trailing {
                    Spacer()
                    Text(trailing)
                        .font(AppFont.ui(12, .semibold))
                        .foregroundStyle(Color.ink.opacity(0.45))
                }
            }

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
