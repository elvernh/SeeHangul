//
//  Hearts.swift
//  SeeHangul
//
//  A practice life, not a stored counter — it is measured from how many
//  recent mistakes are still on cooldown, the same way `Streak` is measured
//  from the days that saw a scan rather than kept as an integer of its own.
//  Pure: it takes timestamps, so a test can hand it whatever moment it likes.
//

import Foundation

enum Hearts {
    static let maxHearts = 5
    /// How long one lost heart takes to come back.
    static let refillInterval: TimeInterval = 30 * 60

    struct Measure: Equatable {
        var current: Int
        /// When the next heart refills. `nil` at a full count.
        var nextRefillAt: Date?
    }

    /// `mistakeTimestamps` is roughly when each recent wrong answer happened
    /// — a session's finish time stands in for every answer inside it, close
    /// enough for a cooldown measured in minutes rather than seconds.
    static func measure(mistakeTimestamps: [Date], now: Date = .now) -> Measure {
        // Only the most recent `maxHearts` mistakes can possibly still be
        // cooling down — anything earlier had already refilled by the time a
        // later mistake could cost a heart, since the count never drops
        // below zero.
        let recent = mistakeTimestamps.sorted(by: >).prefix(maxHearts)
        let active = recent.filter { now < $0.addingTimeInterval(refillInterval) }
        let nextRefillAt = active.map { $0.addingTimeInterval(refillInterval) }.min()
        return Measure(current: maxHearts - active.count, nextRefillAt: nextRefillAt)
    }
}
