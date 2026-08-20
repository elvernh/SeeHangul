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
        app.buttons["Practice"].tap()
        app.buttons["Finish a practice session"].tap()

        XCTAssertTrue(app.staticTexts["잘했어요!"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Clean sweep"].exists)
        XCTAssertTrue(app.staticTexts["New sticker: Kitchen 5/5"].waitForExistence(timeout: 2))

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "reward-clean-sweep"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testSeeYourAlbumDismissesTheReward() throws {
        let app = launch()
        app.buttons["Practice"].tap()
        app.buttons["Finish a practice session"].tap()
        XCTAssertTrue(app.staticTexts["잘했어요!"].waitForExistence(timeout: 4))

        app.buttons["See your album"].tap()

        XCTAssertTrue(app.buttons["Finish a practice session"].waitForExistence(timeout: 4),
                      "Dismissing the reward returns to the tab it was raised from")
        XCTAssertFalse(app.staticTexts["잘했어요!"].exists)
    }
}
