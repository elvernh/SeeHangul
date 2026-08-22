//
//  HomeView.swift
//  SeeHangul
//
//  Screen 2 — the daily streak. Per the turn-4 navigation pass this screen has
//  no scan card and no practice link: both live in the tab bar, and a second
//  door to the same room is what that pass removed.
//

import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var album

    /// The three words the rail offers. Album order is newest first.
    private var dueWords: [Word] {
        Array(album.savedWords.prefix(3))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header

                Spacer().frame(height: 22)

                goalCard

                Spacer().frame(height: 14)

                statRow

                Spacer().frame(height: 28)

                dueForReview

                Spacer().frame(height: 26)

                napCard

                Spacer().frame(height: 30)
            }
            .padding(.horizontal, 24)
        }
        .scrollIndicators(.hidden)
        .safeAreaPadding(.top, 22)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.bg.ignoresSafeArea())
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text(kicker)
                    .font(AppFont.ui(12, .semibold))
                    .tracking(0.72)
                    .foregroundStyle(Color.ink.opacity(0.45))

                Text(greeting)
                    .font(AppFont.display(32))
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// The streak card two rows down already carries the day count, so the
    /// kicker only has to place today.
    private var kicker: String {
        Date.now.formatted(.dateTime.weekday(.wide)).uppercased()
    }

    /// Jua carries the Hangul inside the Caprasimo run — see `AppFont`. The
    /// learner's name lives on Profile; Home greets the day, not the person.
    private var greeting: String {
        switch Calendar.current.component(.hour, from: .now) {
        case 5..<12: "좋은 아침!"
        case 12..<18: "안녕하세요!"
        default: "좋은 저녁!"
        }
    }

    // MARK: - Daily goal

    private var goalCard: some View {
        HStack(spacing: 20) {
            DailyGoalRing(count: album.todayCount, goal: album.dailyGoal)

            VStack(alignment: .leading, spacing: 6) {
                Text(isGoalDone ? "Daily goal done" : "Daily goal")
                    .font(AppFont.display(20))
                    .foregroundStyle(Color.ink)

                Text(goalSubtitle)
                    .font(AppFont.ui(13))
                    .lineSpacing(4)
                    .foregroundStyle(Color.ink.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(22)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .cardShadow()
    }

    private var isGoalDone: Bool { album.todayCount >= album.dailyGoal }

    private var goalSubtitle: String {
        guard !isGoalDone else {
            return "Streak locked in. Anything else today is bonus XP."
        }
        let remaining = album.dailyGoal - album.todayCount
        let objects = remaining == 1 ? "object" : "objects"
        return "\(remaining) more \(objects) and today counts. Takes about two minutes."
    }

    // MARK: - Stats

    private var statRow: some View {
        HStack(spacing: 12) {
            statCard(value: "\(album.streakDays)",
                     label: "day streak",
                     background: .sage,
                     valueColor: .bg,
                     labelColor: Color.bg.opacity(0.8))

            statCard(value: "\(album.xp)",
                     label: "XP · level \(album.level)",
                     background: .neutral100,
                     valueColor: .ink,
                     labelColor: Color.ink.opacity(0.5))
        }
    }

    private func statCard(value: String,
                          label: String,
                          background: Color,
                          valueColor: Color,
                          labelColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(AppFont.display(26))
                .foregroundStyle(valueColor)
            Text(label)
                .font(AppFont.ui(11, .semibold))
                .foregroundStyle(labelColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(background, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: - Due for review

    private var dueForReview: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Due for review")
                    .font(AppFont.display(20))
                    .foregroundStyle(Color.ink)

                Spacer()

                // A count, not a link: Practice is a tab.
                Text(dueCountLabel)
                    .font(AppFont.ui(12, .semibold))
                    .foregroundStyle(Color.ink.opacity(0.45))
            }

            if dueWords.isEmpty {
                emptyRail
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 10) {
                        ForEach(dueWords) { word in
                            dueCard(word)
                        }
                    }
                    .padding(.vertical, 8)
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private var dueCountLabel: String {
        switch dueWords.count {
        case 0: "nothing yet"
        case 1: "1 word"
        default: "\(dueWords.count) words"
        }
    }

    private func dueCard(_ word: Word) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            photo(for: word)
                .frame(height: 74)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                // `scaledToFill` overflows the frame, and a clip shape does not
                // clip touches: without this the capture swallows taps meant for
                // whatever it overlaps.
                .allowsHitTesting(false)

            Spacer().frame(height: 8)

            Text(word.hangul)
                .font(AppFont.hangul(19))
                .foregroundStyle(Color.ink)

            Text(word.gloss)
                .font(AppFont.ui(11, .medium))
                .foregroundStyle(Color.ink.opacity(0.5))
                .lineLimit(1)
        }
        .padding(10)
        .frame(width: 104, alignment: .leading)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(word.hangul), \(word.gloss)")
    }

    @ViewBuilder
    private func photo(for word: Word) -> some View {
        if let image = album.photo(for: word) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            StripePattern(colors: [.neutral300, .neutral400], stripeWidth: 7)
                .saturation(0.75)
        }
    }

    private var emptyRail: some View {
        Text("Scan a few objects and they will queue up here for practice.")
            .font(AppFont.ui(13))
            .lineSpacing(4)
            .foregroundStyle(Color.ink.opacity(0.5))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Nap

    private var napCard: some View {
        HStack(spacing: 14) {
            Mascot(expression: .sleepy, loop: .breathe, size: 72)

            Text("Ssiat naps if you skip a day. Streaks keep it awake.")
                .font(AppFont.ui(13, .medium))
                .lineSpacing(4)
                .foregroundStyle(Color.ink.opacity(0.5))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(Color.ink.opacity(0.16),
                              style: StrokeStyle(lineWidth: 2, dash: [7, 6]))
        }
    }
}

#Preview {
    HomeView()
        .environment(AppState())
        .environment(AccountModel())
}
