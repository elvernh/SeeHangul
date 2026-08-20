//
//  AuthFlowUITests.swift
//  SeeHangulUITests
//
//  Sign in ⇄ register and the hand-off into onboarding.
//

import XCTest

final class AuthFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testSigningInLandsAReturningLearnerOnHome() throws {
        let app = launchFresh()

        XCTAssertTrue(app.staticTexts["Welcome back"].waitForExistence(timeout: 15),
                      "A fresh install should open on Sign in")

        attachScreenshot(named: "00-sign-in")

        let signIn = app.buttons["Sign in"]
        XCTAssertFalse(signIn.isEnabled, "Sign in stays disabled until the form is valid")

        type("mira@example.com", into: app.textFields["EMAIL"])
        type("hunter2222", into: app.secureTextFields["PASSWORD"])

        XCTAssertTrue(signIn.isEnabled, "A valid email and a password should enable Sign in")
        signIn.tap()

        XCTAssertTrue(app.buttons["Open camera"].waitForExistence(timeout: 15),
                      "Signing in should skip onboarding and land on Home")
    }

    func testRegisteringStartsAtOnboarding() throws {
        let app = launchFresh()

        XCTAssertTrue(app.staticTexts["Welcome back"].waitForExistence(timeout: 15))
        app.buttons["Create an account"].tap()

        XCTAssertTrue(app.staticTexts["Start your album"].waitForExistence(timeout: 5),
                      "The footer link should open Register")

        attachScreenshot(named: "00-register")

        let create = app.buttons["Create account"]
        XCTAssertFalse(create.isEnabled, "Create account starts disabled on an empty form")

        type("Mira", into: app.textFields["WHAT SHOULD SSIAT CALL YOU?"])
        type("mira@example.com", into: app.textFields["EMAIL"])
        type("hunter2222", into: app.secureTextFields["PASSWORD"])

        XCTAssertEqual(strengthMeter(in: app).label, "Password strength: Good",
                       "The meter should read the typed password")
        XCTAssertTrue(create.isEnabled,
                      "A name, a valid email and a long enough password enable the button")

        create.tap()

        XCTAssertTrue(app.staticTexts["안녕! I’m Ssiat."].waitForExistence(timeout: 15),
                      "A new account starts at onboarding 1")
    }

    // MARK: - Helpers

    private func launchFresh() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingResetAccount", "-uiTestingResetAlbum"]
        app.launch()
        return app
    }

    private func attachScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// The meter is one accessibility element, so its verdict is read off the label.
    private func strengthMeter(in app: XCUIApplication) -> XCUIElement {
        let meter = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH 'Password strength'")).firstMatch
        XCTAssertTrue(meter.waitForExistence(timeout: 5), "The strength meter should be on screen")
        return meter
    }

    private func type(_ text: String, into field: XCUIElement) {
        XCTAssertTrue(field.waitForExistence(timeout: 5), "Missing field for \"\(text)\"")
        field.tap()
        field.typeText(text)
    }
}
