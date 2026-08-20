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

        XCTAssertTrue(app.staticTexts["0 of 5 objects today · 0 XP · 0 in your album"].waitForExistence(timeout: 15),
                      "A reset album should start empty")

        app.buttons["Open camera"].tap()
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

        XCTAssertTrue(app.staticTexts["1 of 5 objects today · 5 XP · 1 in your album"].waitForExistence(timeout: 6),
                      "Saving should add the word, +1 to today, and +5 XP")
        attachScreenshot(named: "04-after-save")
    }

    func testReleasingEarlyCancelsTheCapture() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum"]
        app.launch()

        app.buttons["Open camera"].tap()
        allowCameraAccessIfAsked()

        let shutter = app.otherElements["Shutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 15), "The camera screen should show a shutter")

        shutter.press(forDuration: 0.3)

        let saveButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save to album'")).firstMatch
        XCTAssertFalse(saveButton.waitForExistence(timeout: 3), "A short hold must not capture")
        XCTAssertTrue(app.staticTexts["HOLD THE SHUTTER ON ANY OBJECT"].waitForExistence(timeout: 5),
                      "The viewfinder should be back to its idle prompt")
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
