//
//  HeartsTests.swift
//  SeeHangulTests
//
//  Hearts aren't stored as an integer either — they're measured from how
//  recently the learner missed something, the same way the streak is
//  measured from the days they scanned. See StreakTests.
//

import Foundation
import Testing
@testable import SeeHangul

struct HeartsTests {

    private let now = Date(timeIntervalSince1970: 1_756_000_000)

    private func minutes(ago count: Double) -> Date {
        now.addingTimeInterval(-count * 60)
    }

    @Test func noMistakesIsAFullCount() {
        #expect(Hearts.measure(mistakeTimestamps: [], now: now)
            == Hearts.Measure(current: Hearts.maxHearts, nextRefillAt: nil))
    }

    @Test func eachRecentMistakeCostsOneHeart() {
        let measure = Hearts.measure(mistakeTimestamps: [minutes(ago: 1), minutes(ago: 2)], now: now)
        #expect(measure.current == Hearts.maxHearts - 2)
    }

    /// A miss older than the refill interval has already come back.
    @Test func aMistakeOutsideTheWindowHasAlreadyRefilled() {
        let measure = Hearts.measure(mistakeTimestamps: [minutes(ago: Hearts.refillInterval / 60 + 1)], now: now)
        #expect(measure == Hearts.Measure(current: Hearts.maxHearts, nextRefillAt: nil))
    }

    /// The count never drops below zero, however many misses pile up.
    @Test func missingMoreThanTheMaxStillFloorsAtZero() {
        let manyMistakes = (0..<(Hearts.maxHearts + 4)).map { minutes(ago: Double($0)) }
        #expect(Hearts.measure(mistakeTimestamps: manyMistakes, now: now).current == 0)
    }

    /// The oldest active penalty is the next one to expire, so it sets the
    /// countdown.
    @Test func theNextRefillIsTheOldestActiveMistake() {
        let measure = Hearts.measure(mistakeTimestamps: [minutes(ago: 5), minutes(ago: 20)], now: now)
        #expect(measure.nextRefillAt == minutes(ago: 20).addingTimeInterval(Hearts.refillInterval))
    }

    @Test func aFullCountHasNoRefillTime() {
        #expect(Hearts.measure(mistakeTimestamps: [], now: now).nextRefillAt == nil)
    }
}
