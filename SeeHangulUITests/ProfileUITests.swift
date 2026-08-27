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


    func testEditingTheProfileChangesTheAvatarAndSticks() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum", "-uiTestingResetAccount"]
        app.launch()

        app.buttons["Me"].tap()

        let edit = app.buttons["Edit profile"]
        XCTAssertTrue(edit.waitForExistence(timeout: 8))
        edit.tap()

        let curious = app.buttons["Curious face"]
        XCTAssertTrue(curious.waitForExistence(timeout: 5), "The face picker should be on the sheet")
        curious.tap()
        app.buttons["Save"].tap()

        XCTAssertTrue(avatar(in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(avatar(in: app).label.contains("Curious"),
                      "The chosen face should be on the profile, not \(avatar(in: app).label)")

        // The avatar is stored, not session state.
        app.terminate()
        app.launchArguments = ["-uiTestingSkipOnboarding"]
        app.launch()
        app.buttons["Me"].tap()
        XCTAssertTrue(avatar(in: app).waitForExistence(timeout: 8))
        XCTAssertTrue(avatar(in: app).label.contains("Curious"),
                      "The face should survive a relaunch, not \(avatar(in: app).label)")
    }

    /// The sheet's Cancel throws the edit away.
    func testCancellingTheEditorKeepsTheOldAvatar() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum", "-uiTestingResetAccount"]
        app.launch()

        app.buttons["Me"].tap()
        XCTAssertTrue(avatar(in: app).waitForExistence(timeout: 8))
        let before = avatar(in: app).label

        app.buttons["Edit profile"].tap()
        // Any face the avatar is not already wearing will do.
        let other = before.contains("Sleepy") ? "Oops face" : "Sleepy face"
        let face = app.buttons[other]
        XCTAssertTrue(face.waitForExistence(timeout: 5))
        face.tap()
        app.buttons["Cancel"].tap()

        XCTAssertTrue(avatar(in: app).waitForExistence(timeout: 5))
        XCTAssertEqual(avatar(in: app).label, before, "Cancelling should leave the avatar alone")
    }

    /// The hero avatar speaks its own face, so the label is the assertion.
    private func avatar(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "Profile avatar").firstMatch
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
