//
//  OnboardingFlowUITests.swift
//  SeeHangulUITests
//
//  The three onboarding screens: meet Ssiat, the hold gesture and the camera
//  permission, then the daily goal.
//

import XCTest

final class OnboardingFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testWalkingTheThreeScreensReachesLearn() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingStartAtOnboarding", "-uiTestingResetAlbum"]
        app.launch()

        XCTAssertTrue(app.staticTexts["안녕! I’m Ssiat."].waitForExistence(timeout: 15),
                      "A signed-in learner without onboarding starts on screen 1")
        XCTAssertTrue(app.otherElements["Step 1 of 3"].exists, "The progress bar should read step 1")
        attachScreenshot(named: "01-onboarding-1")

        app.buttons["Show me how"].tap()

        XCTAssertTrue(app.staticTexts["Hold, don’t tap."].waitForExistence(timeout: 15),
                      "Screen 1 should advance to screen 2")
        XCTAssertTrue(app.otherElements["Step 2 of 3"].exists, "The progress bar should read step 2")
        attachScreenshot(named: "02-onboarding-2")

        app.buttons["Allow camera access"].tap()
        allowCameraAccessIfAsked()

        XCTAssertTrue(app.staticTexts["How many a day?"].waitForExistence(timeout: 15),
                      "Answering the camera prompt should advance to screen 3")
        XCTAssertTrue(app.otherElements["Step 3 of 3"].exists, "The progress bar should read step 3")

        // 8 a day, and no evening nudge — the reminder is the only thing here
        // that would raise a second system prompt.
        attachScreenshot(named: "03-onboarding-3")
        app.buttons["8 objects a day, Serious. Expect to hunt for them."].tap()
        app.switches["Evening nudge"].tap()

        app.buttons["Start learning"].tap()

        XCTAssertTrue(app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "0 of 8 objects today")).firstMatch
            .waitForExistence(timeout: 15),
                      "Learn should count against the goal chosen in onboarding")
    }

    private func attachScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// The camera prompt is a SpringBoard alert, not one of the app's own.
    private func allowCameraAccessIfAsked() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 5) {
            allow.tap()
        }
    }
}
