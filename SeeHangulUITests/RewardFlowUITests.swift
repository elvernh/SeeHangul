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
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum"]
        app.launch()
        return app
    }

    func testFinishingASessionShowsTheReward() throws {
        let app = launch()
        scanOneObject(in: app)
        answerTheSession(in: app)

        XCTAssertTrue(app.staticTexts["잘했어요!"].waitForExistence(timeout: 6))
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

        XCTAssertTrue(app.buttons["See your album"].waitForExistence(timeout: 6))
        app.buttons["See your album"].tap()

        XCTAssertTrue(app.staticTexts["Your album"].waitForExistence(timeout: 6))
    }

    /// Scans 의자, then answers the single question it produces.
    private func answerTheSession(in app: XCUIApplication) {
        app.buttons["Practice"].tap()

        // Practice opens on its menu; the review is the only thing a one-word
        // album unlocks.
        let review = app.buttons["Start review"]
        XCTAssertTrue(review.waitForExistence(timeout: 8))
        review.tap()

        let answer = app.buttons.containing(NSPredicate(format: "label CONTAINS '의자'")).firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: 8))
        answer.tap()
        app.buttons["Continue"].tap()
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
