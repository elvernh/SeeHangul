//
//  AlbumFlowUITests.swift
//  SeeHangulUITests
//
//  Screens 5 and 6 — a scanned word reaches the album, the row opens the word,
//  and the detail screen hands the tab bar back on the way out.
//

import XCTest

final class AlbumFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAnEmptyAlbumSaysSo() throws {
        let app = launch()
        app.buttons["Album"].tap()

        XCTAssertTrue(app.staticTexts["Your album"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["0 objects named · 0 stickers earned"].exists,
                      "A reset album should count nothing")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Scan your first object'"))
                        .firstMatch.exists,
                      "The dashed slot should read for a first-time album")
        attach(app, named: "album-empty")
    }

    func testARowOpensTheWordAndBackReturnsToTheAlbum() throws {
        let app = launch()
        scanOneObject(in: app)

        app.buttons["Album"].tap()
        XCTAssertTrue(app.staticTexts["Your album"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["1 object named · 0 stickers earned"].exists,
                      "One saved word should read as one object named")
        attach(app, named: "album-one-word")

        let row = app.buttons["의자, Chair"]
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The saved word should have a row")
        row.tap()

        // Screen 6: the sentence and the jamo breakdown are what the album row
        // does not already show.
        XCTAssertTrue(app.staticTexts["In a sentence"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Letter by letter"].exists)
        XCTAssertTrue(app.buttons["Practice this word"].exists)
        XCTAssertFalse(app.buttons["Album"].exists,
                       "Word detail is a focused flow: no tab bar")
        attach(app, named: "word-detail")

        app.buttons["Back to your album"].tap()

        XCTAssertTrue(app.buttons["Album"].waitForExistence(timeout: 5),
                      "Going back should bring the tab bar with it")
        XCTAssertTrue(app.staticTexts["Your album"].exists)
    }

    func testPracticeThisWordLandsOnThePracticeTab() throws {
        let app = launch()
        scanOneObject(in: app)

        app.buttons["Album"].tap()
        let row = app.buttons["의자, Chair"]
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        row.tap()

        let practice = app.buttons["Practice this word"]
        XCTAssertTrue(practice.waitForExistence(timeout: 5))
        practice.tap()

        // The button lands on the Practice tab, which opens on its menu.
        let review = app.buttons["Start review"]
        XCTAssertTrue(review.waitForExistence(timeout: 8),
                      "The button should land on the Practice tab, on the practice menu")
        review.tap()

        XCTAssertTrue(app.buttons.matching(identifier: "quiz.choice").firstMatch.waitForExistence(timeout: 8),
                      "Starting a review should open a session with a question ready")
    }

    // MARK: - Helpers

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum"]
        app.launch()
        return app
    }

    /// Puts one word in the album the only way the app allows: a completed hold.
    private func scanOneObject(in app: XCUIApplication) {
        app.buttons["Scan"].tap()
        allowCameraAccessIfAsked()

        let shutter = app.otherElements["Shutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 15), "The camera screen should show a shutter")
        shutter.press(forDuration: 1.2)

        let saveButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save to album'")).firstMatch
        XCTAssertTrue(saveButton.waitForExistence(timeout: 8), "The result sheet should rise after a completed hold")
        saveButton.tap()

        app.buttons["Back"].tap()
        XCTAssertTrue(app.buttons["Album"].waitForExistence(timeout: 8))
    }

    /// The camera prompt is a SpringBoard alert, not one of the app's own.
    private func allowCameraAccessIfAsked() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 3) {
            allow.tap()
        }
    }

    private func attach(_ app: XCUIApplication, named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)

        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appending(path: "\(name).png")
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: url)
    }
}
