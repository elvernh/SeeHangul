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

        // The camera stays up behind its toast, so close it before reading Learn.
        app.buttons["Back"].tap()

        XCTAssertTrue(app.buttons["Learn"].waitForExistence(timeout: 8),
                      "Closing the camera should land back on the tab bar")
        XCTAssertTrue(goalRing(in: app, reads: "1 of").exists,
                      "Saving should count towards today's goal")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Chair'")).firstMatch.exists,
                      "The saved word should join the Learn path")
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

        // A hold takes the viewfinder off the live labels, so their coming
        // back is what says the flow is idle again.
        XCTAssertTrue(app.buttons["컵, Cup"].waitForExistence(timeout: 8),
                      "The viewfinder should be back to labelling what it sees")
    }

    func testTappingALiveLabelOpensTheWordWithoutAHold() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum"]
        app.launch()

        app.buttons["Scan"].tap()
        allowCameraAccessIfAsked()

        XCTAssertTrue(app.otherElements["Shutter"].waitForExistence(timeout: 15),
                      "The camera screen should show a shutter")

        // Without a camera the overlay drifts stand-in pins, so the label is
        // one of the demo words rather than whatever is really in frame.
        let pin = app.buttons["컵, Cup"]
        let appeared = pin.waitForExistence(timeout: 10)
        if !appeared {
            let tree = XCTAttachment(string: app.debugDescription)
            tree.name = "tree-at-camera"
            tree.lifetime = .keepAlways
            add(tree)
        }
        XCTAssertTrue(appeared,
                      "A recognised object should carry a label in the live feed")
        attachScreenshot(named: "05-live-labels")

        pin.tap()

        let saveButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save to album'")).firstMatch
        XCTAssertTrue(saveButton.waitForExistence(timeout: 8),
                      "Tapping a label should open the word straight away, no hold needed")
        saveButton.tap()

        app.buttons["Back"].tap()
        XCTAssertTrue(app.buttons["Learn"].waitForExistence(timeout: 8),
                      "Closing the camera should land back on the tab bar")
        XCTAssertTrue(app.staticTexts["컵"].waitForExistence(timeout: 5),
                      "The word behind the label should be the one saved")
    }

    /// Learn's goal ring is one accessibility element reading "n of m objects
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
