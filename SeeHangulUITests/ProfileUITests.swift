//
//  ProfileUITests.swift
//  SeeHangulUITests
//
//  Screen 9 — the profile reads the album's real numbers, and its romanization
//  switch is the same setting the camera pill writes.
//

import XCTest

final class ProfileUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAFreshProfileReportsAnEmptyAlbum() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum"]
        app.launch()

        app.buttons["Me"].tap()

        XCTAssertTrue(app.staticTexts["objects named"].waitForExistence(timeout: 8)
                      || app.descendants(matching: .any)
                          .matching(NSPredicate(format: "label CONTAINS 'objects named'"))
                          .firstMatch.exists,
                      "The stat grid should be on screen")
        XCTAssertTrue(app.descendants(matching: .any)
                        .matching(NSPredicate(format: "label CONTAINS 'quiz accuracy'"))
                        .firstMatch.exists)

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "profile"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testTurningRomanizationOffHidesItInTheAlbum() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum"]
        app.launch()

        // One word in the album to read the setting against.
        app.buttons["Scan"].tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        if springboard.buttons["Allow"].waitForExistence(timeout: 3) {
            springboard.buttons["Allow"].tap()
        }
        let shutter = app.otherElements["Shutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 15))
        shutter.press(forDuration: 1.2)
        let save = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save to album'")).firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 8))
        save.tap()
        app.buttons["Back"].tap()

        app.buttons["Album"].tap()
        XCTAssertTrue(app.staticTexts["ui-ja"].waitForExistence(timeout: 8),
                      "Romanization starts on")

        app.buttons["Me"].tap()
        app.switches["Show romanization"].tap()

        app.buttons["Album"].tap()
        XCTAssertFalse(app.staticTexts["ui-ja"].exists,
                       "Turning the setting off should hide the romanization line")
    }
}
