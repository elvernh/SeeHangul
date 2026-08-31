//
//  DailyRecord.swift
//  SeeHangul
//
//  One row per day the learner scanned something. The streak used to be an
//  integer that could only ever be trusted or not; here it is a query over the
//  days that actually happened.
//

import Foundation
import SwiftData

@Model
final class DailyRecord {
    /// Start of day, so a day has exactly one row.
    @Attribute(.unique) var day: Date = Date.distantPast
    var scanCount: Int = 0
    /// The goal in force that day. A learner who raises their goal does not
    /// retroactively break days they already met.
    var goalAtTheTime: Int = AppState.defaultDailyGoal

    init(day: Date, scanCount: Int = 0, goalAtTheTime: Int = AppState.defaultDailyGoal) {
        self.day = Calendar.current.startOfDay(for: day)
        self.scanCount = scanCount
        self.goalAtTheTime = goalAtTheTime
    }

    var metGoal: Bool { scanCount >= goalAtTheTime }
}
