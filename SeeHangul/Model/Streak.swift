//
//  Streak.swift
//  SeeHangul
//
//  The streak used to be an integer seeded at twelve and never recomputed.
//  Here it is measured from the days the learner actually turned up. Pure: it
//  takes dates, so a test can hand it a fortnight.
//

import Foundation

enum Streak {
    struct Measure: Equatable {
        var current: Int
        var best: Int
    }

    /// `days` are the days that saw at least one scan, in any order. A run is
    /// consecutive calendar days; the current run has to reach today or
    /// yesterday, so a day still in progress does not break it.
    static func measure(_ days: [Date],
                        today: Date = .now,
                        calendar: Calendar = .current) -> Measure {
        let normalized = Set(days.map { calendar.startOfDay(for: $0) }).sorted()
        guard let last = normalized.last else { return Measure(current: 0, best: 0) }

        var best = 1
        var run = 1
        var currentRun = 1

        for (previous, day) in zip(normalized, normalized.dropFirst()) {
            let gap = calendar.dateComponents([.day], from: previous, to: day).day ?? 0
            run = gap == 1 ? run + 1 : 1
            best = max(best, run)
        }
        currentRun = run

        let startOfToday = calendar.startOfDay(for: today)
        let sinceLast = calendar.dateComponents([.day], from: last, to: startOfToday).day ?? 0
        // A run that ended before yesterday is over.
        let current = sinceLast <= 1 ? currentRun : 0

        return Measure(current: current, best: best)
    }
}
