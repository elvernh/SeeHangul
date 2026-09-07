//
//  CorrectionFlowUITests.swift
//  SeeHangulUITests
//
//  Covers correcting a captured word before saving it.
//

import XCTest

final class CorrectionFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testCapturedWordCanBeCorrectedBeforeSaving() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding",
                               "-uiTestingResetAlbum",
                               "-uiTestingSlowMascotMoment"]
        app.launch()

        app.buttons["Scan"].tap()
        allowCameraAccessIfAsked()

        let shutter = app.otherElements["Shutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 15),
                      "The camera screen should show a shutter")
        shutter.press(forDuration: 1.2)

        let correction = app.buttons["Not this? Pick the right word"]
        XCTAssertTrue(correction.waitForExistence(timeout: 10),
                      "The result sheet should offer a word correction")
        correction.tap()

        let search = app.textFields["picker.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 8),
                      "The correction picker should provide a search field")

        let rows = app.buttons.matching(identifier: "picker.word")
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5),
                      "The picker should show catalog word rows")
        let rowCount = rows.count
        XCTAssertGreaterThan(rowCount, 1,
                             "The picker should initially show more than one word")

        search.tap()
        search.typeText("cup")

        let filteredRows = app.buttons.matching(identifier: "picker.word")
        XCTAssertTrue(filteredRows.firstMatch.waitForExistence(timeout: 5),
                      "Searching should leave a matching word row")
        XCTAssertLessThan(filteredRows.count, rowCount,
                          "Searching should narrow the picker")

        // "cup" legitimately matches 컵, 종이컵 and 찬장 (Cupboard), so narrow
        // to the plain cup rather than assuming a single hit.
        let cupRow = filteredRows.matching(
            NSPredicate(format: "label CONTAINS %@ AND NOT (label CONTAINS %@)", "컵", "종이")
        ).firstMatch
        XCTAssertTrue(cupRow.waitForExistence(timeout: 5), "The picker should offer 컵")
        cupRow.tap()

        XCTAssertTrue(app.staticTexts["컵"].waitForExistence(timeout: 5),
                      "The corrected word should be shown on the result sheet")

        let saveButton = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH 'Save to album'")
        ).firstMatch
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5),
                      "The corrected result should still be saveable")
        saveButton.tap()

        app.buttons["Back"].tap()
        XCTAssertTrue(app.buttons["Learn"].waitForExistence(timeout: 8),
                      "Closing the camera should land back on the tab bar")
        XCTAssertTrue(app.staticTexts["컵"].waitForExistence(timeout: 5),
                      "Saving should keep the corrected word")
    }

    private func allowCameraAccessIfAsked() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 3) {
            allow.tap()
        }
    }
}
