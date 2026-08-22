//
//  PracticeFlowUITests.swift
//  SeeHangulUITests
//
//  Screen 7 into screen 8 — a session drawn from a scanned word, answered to
//  the end, handing the reward screen a real result.
//

import XCTest

final class PracticeFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAnEmptyAlbumHasNothingToPractise() throws {
        let app = launch()
        app.buttons["Practice"].tap()

        XCTAssertTrue(app.staticTexts["Nothing to practise yet"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Scan an object"].exists)
    }

    func testAnsweringASessionReachesTheReward() throws {
        let app = launch()
        scanOneObject(in: app)

        app.buttons["Practice"].tap()
        
        let easyLevel = app.buttons["Easy"]
        XCTAssertTrue(easyLevel.waitForExistence(timeout: 8), "The level picker should show Easy")
        easyLevel.tap()

        // One saved word means one choice question, and 의자 is the answer.
        let answer = app.buttons.containing(NSPredicate(format: "label CONTAINS '의자'")).firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: 8), "The quiz should offer the scanned word")
        answer.tap()

        XCTAssertTrue(app.staticTexts["맞아요!"].waitForExistence(timeout: 4))
        app.buttons["Continue"].tap()

        XCTAssertTrue(app.staticTexts["잘했어요!"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["Clean sweep"].exists)

        app.buttons["See your album"].tap()
        XCTAssertTrue(app.staticTexts["Your album"].waitForExistence(timeout: 6),
                      "The reward should hand the learner to the album")
    }

    func testAWrongAnswerShowsTheMissPanel() throws {
        let app = launch()
        scanOneObject(in: app)

        app.buttons["Practice"].tap()
        
        let easyLevel = app.buttons["Easy"]
        XCTAssertTrue(easyLevel.waitForExistence(timeout: 8), "The level picker should show Easy")
        easyLevel.tap()

        // Choice rows carry the identifier; any row that is not the scanned
        // word is a miss. The distractors come from the catalog, so which one
        // it is cannot be predicted — only that it is not 의자.
        let rows = app.buttons.matching(identifier: "quiz.choice")
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 8))

        var wrong: XCUIElement?
        for index in 0..<rows.count where wrong == nil {
            let row = rows.element(boundBy: index)
            if !row.label.contains("의자") { wrong = row }
        }
        XCTAssertNotNil(wrong, "A four-row question always has a wrong answer")
        wrong?.tap()

        XCTAssertTrue(app.staticTexts["Back in tomorrow's review pile"].waitForExistence(timeout: 4))
    }
    
    func testMediumAndHardAreDisabledForASingleWordAndXReturnsToPicker() throws {
        let app = launch()
        scanOneObject(in: app)

        app.buttons["Practice"].tap()
        
        let easy = app.buttons["Easy"]
        let medium = app.buttons["Medium"]
        let hard = app.buttons["Hard"]
        
        XCTAssertTrue(easy.waitForExistence(timeout: 8))
        XCTAssertTrue(medium.exists)
        XCTAssertTrue(hard.exists)
        
        XCTAssertTrue(easy.isEnabled)
        XCTAssertFalse(medium.isEnabled)
        XCTAssertFalse(hard.isEnabled)
        
        easy.tap()
        
        // Wait for the session to start
        let answer = app.buttons.containing(NSPredicate(format: "label CONTAINS '의자'")).firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: 8))

        app.buttons["Leave the quiz"].tap()

        XCTAssertTrue(app.staticTexts["Pick your level"].waitForExistence(timeout: 8))
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum"]
        app.launch()
        return app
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
        XCTAssertTrue(app.buttons["Practice"].waitForExistence(timeout: 8))
    }
}
