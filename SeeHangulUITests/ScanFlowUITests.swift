//
//  ScanFlowUITests.swift
//  SeeHangulUITests
//
//  Drives the point-and-hold capture end to end: hold the shutter, read the
//  frame, save the word, see the toast.
//

import XCTest

final class ScanFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testHoldToCaptureSavesTheWordToTheAlbum() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum", "-uiTestingSlowMascotMoment"]
        app.launch()

        XCTAssertTrue(goalRing(in: app, reads: "0 of").waitForExistence(timeout: 15),
                      "A reset album should start the day at zero")
        attachScreenshot(named: "00-home-empty")

        app.buttons["Scan"].tap()
        allowCameraAccessIfAsked()

        let shutter = app.otherElements["Shutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 15), "The camera screen should show a shutter")
        attachScreenshot(named: "01-camera-idle")

        // Releasing before the ring completes cancels — this hold must outlast it.
        shutter.press(forDuration: 1.2)

        // Ssiat holds the frame on his own for a beat before the sheet rises,
        // so this has to be queried before anything slower.
        let bubble = app.staticTexts["Found one! Save it before it gets away."]
        let found = bubble.waitForExistence(timeout: 3)
        if !found {
            let tree = XCTAttachment(string: app.debugDescription)
            tree.name = "tree-at-mascot-moment"
            tree.lifetime = .keepAlways
            add(tree)
        }
        XCTAssertTrue(found, "Ssiat should pop up as soon as a word is found")
        attachScreenshot(named: "02-mascot-moment")

        let saveButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save to album'")).firstMatch
        XCTAssertTrue(saveButton.waitForExistence(timeout: 8), "The result sheet should rise after a completed hold")
        attachScreenshot(named: "03-result-sheet")

        saveButton.tap()

        // The camera stays up behind its toast, so close it before reading Home.
        app.buttons["Back"].tap()

        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 8),
                      "Closing the camera should land back on the tab bar")
        XCTAssertTrue(goalRing(in: app, reads: "1 of").exists,
                      "Saving should count towards today's goal")
        XCTAssertTrue(app.staticTexts["의자"].exists,
                      "The saved word should join the review rail")
        attachScreenshot(named: "04-after-save")
    }

    func testReleasingEarlyCancelsTheCapture() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum"]
        app.launch()

        app.buttons["Scan"].tap()
        allowCameraAccessIfAsked()

        let shutter = app.otherElements["Shutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 15), "The camera screen should show a shutter")

        shutter.press(forDuration: 0.3)

        let saveButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save to album'")).firstMatch
        XCTAssertFalse(saveButton.waitForExistence(timeout: 3), "A short hold must not capture")
        XCTAssertTrue(app.staticTexts["HOLD THE SHUTTER ON ANY OBJECT"].waitForExistence(timeout: 5),
                      "The viewfinder should be back to its idle prompt")
    }

    /// Home's goal ring is one accessibility element reading "n of m objects
    /// today". The goal itself is whatever the last run chose, so only the
    /// count is asserted.
    private func goalRing(in app: XCUIApplication, reads prefix: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", prefix + " ")).firstMatch
    }

    /// The camera prompt is a SpringBoard alert, not one of the app's own.
    private func allowCameraAccessIfAsked() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 3) {
            allow.tap()
        }
    }

    private func attachScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)

        // Also drop a copy where the host can pick it up without unpacking the result bundle.
        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appending(path: "\(name).png")
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: url)
    }
}
