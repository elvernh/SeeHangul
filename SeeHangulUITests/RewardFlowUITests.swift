//
//  RewardFlowUITests.swift
//  SeeHangulUITests
//
//  Screen 8 — finishing a session shows the reward, and the reward hands the
//  learner back to the album.
//

import XCTest

final class RewardFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum", "-uiTestingRevealsCorrectChoice"]
        app.launch()
        return app
    }

    func testFinishingASessionShowsTheReward() throws {
        let app = launch()
        scanOneObject(in: app)
        answerTheSession(in: app)

        // A generous wait: the round just ran up to eight questions, and a
        // cold first launch of the process is slower to render than a warm one.
        XCTAssertTrue(app.staticTexts["잘했어요!"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Clean sweep"].exists)

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "reward-clean-sweep"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testSeeYourAlbumDismissesTheReward() throws {
        let app = launch()
        scanOneObject(in: app)
        answerTheSession(in: app)

        XCTAssertTrue(app.buttons["See your album"].waitForExistence(timeout: 10))
        app.buttons["See your album"].tap()

        XCTAssertTrue(app.staticTexts["Your album"].waitForExistence(timeout: 6))
    }

    /// Scans 의자, then answers every question the round produces, always
    /// correctly — a "clean sweep" needs it. A one-word album backfills the
    /// round to its full length with catalog words (see `Quiz.session`), so
    /// this cannot just answer the one scanned word and stop; `launch()`
    /// tags the right choice with its own identifier so each round of
    /// catalog filler can still be answered right.
    private func answerTheSession(in app: XCUIApplication) {
        app.buttons["Learn"].tap()

        // Today's review lives on Learn in the newest navigation.
        let review = app.buttons["Start review"]
        XCTAssertTrue(review.waitForExistence(timeout: 8))
        review.tap()

        let reward = app.staticTexts["잘했어요!"]
        let continueButton = app.buttons["Continue"]
        var guardRail = 0
        while !reward.exists && guardRail < 12 {
            guardRail += 1

            // A tap can land mid-transition, while the previous question's
            // choices are still animating out, and get swallowed — retry it
            // rather than fail the whole round over one missed tap.
            var reachedFeedback = false
            for _ in 0..<3 {
                let answer = app.buttons["quiz.choice.correct"]
                guard answer.waitForExistence(timeout: 8) else { break }
                answer.tap()
                if continueButton.waitForExistence(timeout: 4) {
                    reachedFeedback = true
                    break
                }
            }
            guard reachedFeedback else { break }
            continueButton.tap()
        }
    }

    /// Puts one word in the album the only way the app allows: a completed hold.
    private func scanOneObject(in app: XCUIApplication) {
        app.buttons["Scan"].tap()

        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }

        let shutter = app.otherElements["Shutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 15))
        shutter.press(forDuration: 1.2)

        let save = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save to album'")).firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 8))
        save.tap()

        app.buttons["Back"].tap()
        XCTAssertTrue(app.buttons["Practice"].waitForExistence(timeout: 8))
    }
}
