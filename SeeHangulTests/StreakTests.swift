//
//  StreakTests.swift
//  SeeHangulTests
//
//  The streak used to be an integer seeded at twelve. Now it is measured, so it
//  can be wrong in ways worth testing.
//

import Foundation
import Testing
@testable import SeeHangul

struct StreakTests {

    private let calendar = Calendar(identifier: .gregorian)

    private func today() -> Date {
        calendar.startOfDay(for: Date(timeIntervalSince1970: 1_756_000_000))
    }

    private func days(ago offsets: [Int]) -> [Date] {
        offsets.compactMap { calendar.date(byAdding: .day, value: -$0, to: today()) }
    }

    @Test func nothingScannedIsNoStreak() {
        let measure = Streak.measure([], today: today(), calendar: calendar)
        #expect(measure == Streak.Measure(current: 0, best: 0))
    }

    @Test func todayAloneIsAStreakOfOne() {
        let measure = Streak.measure(days(ago: [0]), today: today(), calendar: calendar)
        #expect(measure == Streak.Measure(current: 1, best: 1))
    }

    @Test func consecutiveDaysRunTogether() {
        let measure = Streak.measure(days(ago: [0, 1, 2, 3]), today: today(), calendar: calendar)
        #expect(measure == Streak.Measure(current: 4, best: 4))
    }

    /// A day still in progress must not break the run — the learner has until
    /// midnight.
    @Test func yesterdayStillCounts() {
        let measure = Streak.measure(days(ago: [1, 2, 3]), today: today(), calendar: calendar)
        #expect(measure.current == 3)
    }

    @Test func aGapEndsTheRun() {
        let measure = Streak.measure(days(ago: [0, 1, 4, 5]), today: today(), calendar: calendar)
        #expect(measure.current == 2)
    }

    /// The best run is kept even once it is over.
    @Test func theBestRunOutlivesTheCurrentOne() {
        let measure = Streak.measure(days(ago: [0, 5, 6, 7, 8]), today: today(), calendar: calendar)
        #expect(measure == Streak.Measure(current: 1, best: 4))
    }

    @Test func aRunThatEndedDaysAgoIsOver() {
        let measure = Streak.measure(days(ago: [7, 8, 9]), today: today(), calendar: calendar)
        #expect(measure == Streak.Measure(current: 0, best: 3))
    }

    @Test func scanningTwiceInADayIsStillOneDay() {
        let twice = days(ago: [0, 0])
        #expect(Streak.measure(twice, today: today(), calendar: calendar).current == 1)
    }
}
