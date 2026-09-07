//
//  LaunchFlags.swift
//  SeeHangul
//

import Foundation

/// Launch arguments the UI tests use to reach a screen directly.
enum LaunchFlags {
    static var skipsOnboarding: Bool { has("-uiTestingSkipOnboarding") }
    static var resetsAlbum: Bool { has("-uiTestingResetAlbum") }
    static var resetsAccount: Bool { has("-uiTestingResetAccount") }
    /// Signed in, but onboarding not yet done — drops the run on onboarding 1.
    static var startsAtOnboarding: Bool { has("-uiTestingStartAtOnboarding") }
    static var slowsMascotMoment: Bool { has("-uiTestingSlowMascotMoment") }
    /// Tags the correct choice in a quiz with its own identifier. A review
    /// round backfills a thin album with catalog words a test cannot predict
    /// — this is the only way a test can answer every one of them correctly.
    static var revealsCorrectChoice: Bool { has("-uiTestingRevealsCorrectChoice") }

    /// The splash is a launch flourish, not a screen a test ever needs to sit
    /// through — every UI test run skips it.
    static var showsSplash: Bool {
        !ProcessInfo.processInfo.arguments.contains { $0.hasPrefix("-uiTesting") }
    }

    /// The two skip flags collapse into the one thing `AccountModel` needs.
    static var accountStart: AccountModel.Start {
        if skipsOnboarding { .home }
        else if startsAtOnboarding { .onboarding }
        else { .stored }
    }

    private static func has(_ flag: String) -> Bool {
        ProcessInfo.processInfo.arguments.contains(flag)
    }
}
