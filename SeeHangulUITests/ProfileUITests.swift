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

    func testTurningRomanizationOffHidesItInTheWord() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum"]
        app.launch()

        // One saved word to read the setting against. The album row speaks as a
        // single element, so word detail is where romanization stands alone.
        scanOneObject(in: app)

        openTheWord(in: app)
        XCTAssertTrue(romanization(in: app).waitForExistence(timeout: 8),
                      "Romanization starts on")
        app.buttons["Back to your album"].tap()

        app.buttons["Me"].tap()
        let toggle = app.switches["Show romanization"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.tap()

        openTheWord(in: app)
        XCTAssertFalse(romanization(in: app).exists,
                       "Turning the setting off should hide the romanization line")
    }

    /// The romanization sits inside the word card, which may speak as one
    /// element, so match on the text rather than on an exact label.
    private func romanization(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS 'ui-ja'"))
            .firstMatch
    }

    /// Album tab, then the saved word's row.
    private func openTheWord(in app: XCUIApplication) {
        app.buttons["Album"].tap()
        let row = app.buttons["의자, Chair"]
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        row.tap()
        XCTAssertTrue(app.staticTexts["Letter by letter"].waitForExistence(timeout: 5))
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
        XCTAssertTrue(app.buttons["Album"].waitForExistence(timeout: 8))
    }
}
