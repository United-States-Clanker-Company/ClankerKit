import XCTest

@MainActor
final class SurfaceAuthUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    private func enter(_ digits: String) {
        for digit in digits {
            app.buttons[String(digit)].tap()
        }
    }

    private func expectSpinnerOnly() {
        let spinner = app.descendants(matching: .any)["loading"]
        XCTAssertTrue(spinner.waitForExistence(timeout: 3))
        XCTAssertEqual(app.buttons.count, 0)
        XCTAssertEqual(app.staticTexts.count, 0)
        XCTAssertEqual(app.keyboards.count, 0)
    }

    private func requestCode(phone: String = "4155550123") {
        app.launch()
        app.buttons["Sign in"].tap()
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.keyboards.count, 0)
        XCTAssertFalse(app.buttons["Resend"].exists)
        XCTAssertFalse(app.staticTexts["US or Canada. No real SMS will be sent."].exists)
        enter(phone)
        expectSpinnerOnly()
        XCTAssertTrue(app.buttons["Back"].waitForExistence(timeout: 7))
        XCTAssertFalse(app.buttons["Close"].exists)
        XCTAssertFalse(app.buttons["Edit"].exists)
        XCTAssertFalse(app.buttons["Use demo code 123456"].exists)
        XCTAssertEqual(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH '+1 ('")).count, 0)
        XCTAssertFalse(app.buttons["Sign in"].exists)
    }

    func testReportOffersToFollowUpAtTheNumberUsedToSignIn() {
        requestCode(phone: "2125550148")
        enter("123456")
        let flag = app.buttons["Report a bug"]
        XCTAssertTrue(flag.waitForExistence(timeout: 8))
        flag.tap()
        let report = app.descendants(matching: .any)["report"]
        XCTAssertTrue(report.waitForExistence(timeout: 3))
        report.typeText("My photo is missing.")
        let submit = app.buttons["Submit report"]
        submit.tap()
        let back = app.buttons["Back"]
        XCTAssertTrue(back.waitForExistence(timeout: 3))
        let contact = NSPredicate(format: "label CONTAINS %@", "+1 (212) 555-0148")
        XCTAssertTrue(app.staticTexts.containing(contact).firstMatch.exists)
        back.tap()
        XCTAssertTrue(submit.waitForExistence(timeout: 3))
        XCTAssertEqual(report.value as? String, "My photo is missing.")
        submit.tap()
        app.buttons["No thanks"].tap()
        XCTAssertTrue(app.otherElements["Report submitted"].waitForExistence(timeout: 3))
        XCTAssertTrue(flag.wait(for: \.isHittable, toEqual: true, timeout: 4))
    }

    func testResendClearsPartialCodeAndVerificationHandsOffToHome() {
        requestCode()
        enter("12")
        let resend = app.buttons["Resend"]
        let zero = app.buttons["0"]
        XCTAssertLessThan(resend.frame.midX, zero.frame.minX)
        XCTAssertEqual(resend.frame.midY, zero.frame.midY, accuracy: 1)
        resend.tap()
        expectSpinnerOnly()
        XCTAssertTrue(resend.waitForExistence(timeout: 7))
        XCTAssertFalse(app.buttons["Use demo code 654321"].exists)
        enter("1")
        XCTAssertEqual(app.descendants(matching: .any)["code"].value as? String, "1")
        enter("23456")
        expectSpinnerOnly()
        XCTAssertTrue(app.staticTexts["That code didn’t match. Try again."].waitForExistence(timeout: 7))
        enter("654321")
        expectSpinnerOnly()
        let home = app.staticTexts["home"]
        XCTAssertTrue(home.waitForExistence(timeout: 8))
        app.swipeDown()
        XCTAssertTrue(home.exists)
        XCTAssertFalse(app.buttons["Back"].exists)
        XCTAssertFalse(app.buttons["Sign in"].exists)
    }

    func testOnlyTheNavigationControlLeavesEachPage() {
        requestCode()
        app.scrollViews.firstMatch.swipeDown()
        app.buttons["Back"].tap()
        let phone = app.descendants(matching: .any)["phone"]
        XCTAssertTrue(phone.waitForExistence(timeout: 3))
        XCTAssertEqual(phone.value as? String, "4155550123")
        app.buttons["Delete"].tap()
        XCTAssertEqual(phone.value as? String, "415555012")
        app.scrollViews.firstMatch.swipeDown()
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons["Sign in"].waitForExistence(timeout: 3))
    }
}

@MainActor
final class ResolveUITests: XCTestCase {
    func testReportStaysModalUntilCancelledOrCompleted() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--resolve"]
        app.launch()
        let flag = app.buttons["Report a bug"]
        let close = app.buttons["Close report"]
        let submit = app.buttons["Submit report"]
        let report = app.descendants(matching: .any)["report"]
        XCTAssertTrue(flag.waitForExistence(timeout: 4))
        let source = flag.frame
        flag.tap()
        XCTAssertTrue(close.waitForExistence(timeout: 3))
        XCTAssertFalse(flag.isHittable)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.1)).tap()
        XCTAssertTrue(close.isHittable)
        close.tap()
        XCTAssertTrue(flag.wait(for: \.isHittable, toEqual: true, timeout: 3))
        XCTAssertEqual(flag.frame, source)

        flag.tap()
        XCTAssertTrue(submit.waitForExistence(timeout: 3))
        XCTAssertEqual(report.frame.midX, app.frame.midX, accuracy: 1)
        if let keyboard = app.keyboards.allElementsBoundByIndex.first {
            XCTAssertLessThanOrEqual(submit.frame.maxY, keyboard.frame.minY)
        }
        submit.tap()
        XCTAssertTrue(app.staticTexts["Describe the issue before submitting."].waitForExistence(timeout: 2))
        report.typeText("My photo is missing.")
        XCTAssertEqual(report.value as? String, "My photo is missing.")
        XCTAssertTrue(submit.isHittable)
        let panel = app.scrollViews.firstMatch.frame
        submit.tap()
        let yes = app.buttons["Yes, text me"]
        XCTAssertTrue(yes.waitForExistence(timeout: 3))
        XCTAssertFalse(submit.exists)
        XCTAssertFalse(flag.isHittable)
        XCTAssertEqual(app.keyboards.count, 0)
        XCTAssertTrue(app.buttons["No thanks"].isHittable)
        XCTAssertEqual(app.scrollViews.firstMatch.frame.size, panel.size)
        let confirmation = app.otherElements["Report submitted"]
        XCTAssertFalse(confirmation.exists)
        yes.tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        XCTAssertEqual(confirmation.frame.size, panel.size)
        XCTAssertEqual(confirmation.frame.midX, panel.midX, accuracy: 1)
        XCTAssertTrue(flag.wait(for: \.isHittable, toEqual: true, timeout: 4))
        XCTAssertEqual(flag.frame, source)
        flag.tap()
        XCTAssertTrue(report.waitForExistence(timeout: 3))
        XCTAssertNotEqual(report.value as? String, "My photo is missing.")
        close.tap()
        XCTAssertTrue(flag.wait(for: \.isHittable, toEqual: true, timeout: 3))
    }
}

#if targetEnvironment(simulator)
@MainActor
final class QuickCaptureUITests: XCTestCase {
    func testEmptySpaceBelowTheViewfinderDismissesWithoutTakingAPhoto() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--quick-capture"]
        app.launch()
        let camera = app.buttons["Open camera"]
        let shutter = app.buttons["Take photo"]
        let origin = app.coordinate(withNormalizedOffset: .zero)
        XCTAssertTrue(camera.waitForExistence(timeout: 4))
        let button = camera.frame
        let corner = button.insetBy(dx: button.width * 0.1, dy: button.height * 0.1).origin
        let emptySpaces = [
            CGVector(dx: app.frame.width * 0.1, dy: button.midY),
            CGVector(dx: app.frame.width * 0.9, dy: button.minY - 8),
            CGVector(dx: button.midX, dy: (button.maxY + app.frame.maxY) / 2),
            CGVector(dx: corner.x, dy: corner.y)
        ]

        for space in emptySpaces {
            camera.tap()
            XCTAssertTrue(shutter.waitForExistence(timeout: 4))
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).tap()
            XCTAssertTrue(shutter.exists)
            origin.withOffset(space).tap()
            XCTAssertTrue(camera.waitForExistence(timeout: 3))
            XCTAssertFalse(app.buttons["View last photo"].exists)
        }
    }

    func testCaptureReturnsToSameButtonAndCancelKeepsTheShot() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--quick-capture"]
        app.launch()
        let camera = app.buttons["Open camera"]
        let shutter = app.buttons["Take photo"]
        let thumbnail = app.buttons["View last photo"]
        XCTAssertTrue(camera.waitForExistence(timeout: 4))
        let original = camera.frame
        camera.tap()
        XCTAssertTrue(shutter.waitForExistence(timeout: 4))
        XCTAssertEqual(shutter.frame.midX, original.midX, accuracy: 1)
        XCTAssertEqual(shutter.frame.midY, original.midY, accuracy: 1)
        shutter.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(thumbnail.waitForExistence(timeout: 5))
        let besideShutter = NSPredicate { _, _ in
            MainActor.assumeIsolated { thumbnail.frame.minX > original.maxX }
        }
        wait(for: [expectation(for: besideShutter, evaluatedWith: thumbnail)], timeout: 3)
        XCTAssertTrue(camera.exists)
        XCTAssertEqual(camera.frame, original)
        camera.tap()
        app.buttons["Close camera"].tap()
        XCTAssertTrue(thumbnail.waitForExistence(timeout: 3))
        let thumbnailFrame = thumbnail.frame
        XCTAssertEqual(camera.frame, original)
        thumbnail.tap()
        let image = app.otherElements["Image canvas"]
        XCTAssertTrue(image.waitForExistence(timeout: 8))
        XCTAssertGreaterThan(image.frame.width, thumbnailFrame.width)
        let done = app.buttons["close"]
        if !done.exists { image.tap() }
        XCTAssertTrue(done.waitForExistence(timeout: 3))
        done.tap()
        XCTAssertTrue(thumbnail.waitForExistence(timeout: 3))
        XCTAssertEqual(thumbnail.frame, thumbnailFrame)
    }
}
#endif
