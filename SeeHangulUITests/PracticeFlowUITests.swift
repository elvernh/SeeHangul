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

        app.buttons["Learn"].tap()
        
        let review = app.buttons["Start review"]
        XCTAssertTrue(review.waitForExistence(timeout: 8), "Learn should offer today's review")
        review.tap()

        // The review runs several questions across a spread of words. Answer
        // each one — any choice will do — until the reward screen arrives.
        let reward = app.staticTexts["잘했어요!"]
        let continueButton = app.buttons["Continue"]
        var guardRail = 0
        while !reward.exists && guardRail < 12 {
            guardRail += 1

            // A tap can land mid-transition, while the previous question's
            // choices are still animating out, and get swallowed — retry it
            // rather than fail the whole round over one missed tap.
            var reachedFeedback = false
            for _ in 0..<3 {
                let answer = app.buttons.matching(identifier: "quiz.choice").firstMatch
                guard answer.waitForExistence(timeout: 8) else { break }
                answer.tap()
                if continueButton.waitForExistence(timeout: 4) {
                    reachedFeedback = true
                    break
                }
            }
            guard reachedFeedback else { break }
            continueButton.tap()
        }

        XCTAssertTrue(reward.waitForExistence(timeout: 6))

        app.buttons["See your album"].tap()
        XCTAssertTrue(app.staticTexts["Your album"].waitForExistence(timeout: 6),
                      "The reward should hand the learner to the album")
    }

    func testAWrongAnswerShowsTheMissPanel() throws {
        let app = launch()
        scanOneObject(in: app)

        app.buttons["Learn"].tap()
        
        let review = app.buttons["Start review"]
        XCTAssertTrue(review.waitForExistence(timeout: 8), "Learn should offer today's review")
        review.tap()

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
    
    /// One scanned word opens the flashcard-based games and the mixed boss.
    func testTheDrillsStayLockedOnASingleWordAndXReturnsToTheMenu() throws {
        let app = launch()
        scanOneObject(in: app)

        app.buttons["Practice"].tap()

        let listen = app.buttons["Listen and pick"]
        let build = app.buttons["Build the block"]
        // "Room boss" also names the room path's capstone node — same session,
        // same name, by design — so this has to name the drill row specifically
        // rather than matching the label alone.
        let boss = app.buttons.matching(NSPredicate(format: "identifier == 'practice.drill' AND label == 'Room boss'")).firstMatch

        XCTAssertTrue(app.staticTexts["FLASHCARD · 1 DUE"].waitForExistence(timeout: 8))
        XCTAssertTrue(listen.exists)
        XCTAssertTrue(build.exists)
        XCTAssertTrue(boss.exists)

        XCTAssertFalse(listen.isEnabled)
        XCTAssertFalse(build.isEnabled)
        XCTAssertTrue(boss.isEnabled)

        app.buttons["Learn"].tap()
        let review = app.buttons["Start review"]
        XCTAssertTrue(review.waitForExistence(timeout: 8))
        review.tap()

        let answer = app.buttons.containing(NSPredicate(format: "label CONTAINS '의자'")).firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: 8))

        app.buttons["Leave the quiz"].tap()

        XCTAssertTrue(app.staticTexts["Practice"].waitForExistence(timeout: 8),
                      "Leaving a session lands on the Practice menu")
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
