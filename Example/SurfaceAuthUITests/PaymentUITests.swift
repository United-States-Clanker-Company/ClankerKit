import XCTest

@MainActor
final class PaymentUITests: XCTestCase {
    private let app = XCUIApplication()

    private func launch() {
        continueAfterFailure = false
        app.launchArguments = ["--payment"]
        app.launch()
    }

    private func tap(_ title: String) {
        let button = app.buttons[title]
        XCTAssertTrue(button.waitForExistence(timeout: 4), title)
        button.tap()
    }

    private func openCheckout(from intent: String) {
        let button = app.buttons[intent]
        let checkout = app.buttons["Close checkout"]
        XCTAssertTrue(button.waitForExistence(timeout: 4))
        XCTAssertTrue(button.isHittable)
        XCTAssertFalse(checkout.exists)
        button.tap()
        XCTAssertTrue(checkout.waitForExistence(timeout: 3))
        XCTAssertFalse(button.exists)
    }

    func testProWaitsForTheUserAndKeepsOneActionThroughoutTheRoll() {
        launch()
        openCheckout(from: "Upgrade to Pro")
        tap("Pay by card")
        tap("Pay $19.99")
        let create = app.buttons["Create something"]
        XCTAssertTrue(create.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["You’re Pro"].exists)
        app.scrollViews.firstMatch.swipeDown()
        let original = create.frame
        XCTAssertFalse(app.buttons["Upgrade to Pro"].waitForExistence(timeout: 6))
        XCTAssertEqual(create.frame, original)
        create.tap()
        XCTAssertTrue(app.staticTexts["Studio"].waitForExistence(timeout: 3))
        tap("New variation")
        tap("Done")
        XCTAssertTrue(app.buttons["Upgrade to Pro"].waitForExistence(timeout: 3))
    }

    func testWalletCancellationAndEarlyConfirmationAction() {
        launch()
        openCheckout(from: "Upgrade to Pro")
        tap("Pay with wallet")
        tap("Cancel")
        tap("Pay with wallet")
        tap("Pay $19.99")
        tap("Create something")
        XCTAssertTrue(app.staticTexts["Studio"].waitForExistence(timeout: 3))
    }

    func testDeclineKeepsTheCardAndRetryOpensTheEpisode() {
        launch()
        tap("Coins")
        openCheckout(from: "Buy 100 coins")
        tap("Pay by card")
        tap("Payment result")
        tap("Decline once")
        tap("Pay $9.99")
        XCTAssertTrue(app.buttons["Try again"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["•••• 4242"].exists)
        tap("Try again")
        XCTAssertTrue(app.staticTexts["100 coins added"].waitForExistence(timeout: 5))
        tap("Watch Episode 8")
        XCTAssertTrue(app.staticTexts["Episode 8"].waitForExistence(timeout: 3))
        tap("Pause")
        tap("Play")
    }

    func testPendingOrderCannotBeResubmittedAndTrackingStaysOnReceipt() {
        launch()
        tap("Apparel")
        openCheckout(from: "Checkout · $124")
        tap("Close checkout")
        openCheckout(from: "Checkout · $124")
        tap("Payment result")
        tap("Delayed approval")
        tap("Pay by card")
        tap("Pay $124")
        let pending = app.descendants(matching: .any)["Checking payment"]
        XCTAssertTrue(pending.waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["Pay $124"].exists)
        XCTAssertFalse(app.buttons["Close checkout"].exists)
        XCTAssertTrue(app.staticTexts["Order confirmed"].waitForExistence(timeout: 5))
        tap("Track your order")
        XCTAssertTrue(app.staticTexts["Order #1048 · Preparing for shipment"].waitForExistence(timeout: 3))
        tap("Done")
        XCTAssertTrue(app.buttons["Checkout · $124"].waitForExistence(timeout: 3))
    }
}
