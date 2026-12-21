import Testing
@testable import SurfaceAuth

@Test func aRetryIgnoresTheFirstPaymentResult() {
    var payment = DemoPayment()
    payment.outcome = .declineOnce
    payment.pay()
    let first = payment.step
    payment.resolve(first)
    #expect(payment.step == .declined)
    #expect(payment.step.phase == .checkout)

    payment.pay()
    let retry = payment.step
    payment.resolve(first)
    #expect(payment.step.phase == .processing)
    payment.resolve(retry)
    #expect(payment.step == .confirmed)
    payment.pay()
    #expect(payment.step == .confirmed)
}

@Test func pendingPaymentCannotStartAnotherAttempt() {
    var payment = DemoPayment()
    #expect(!payment.step.phase.isWaiting, "Allow cancellation before the user pays.")
    payment.outcome = .delay
    payment.pay()
    let first = payment.step
    #expect(first.phase.isWaiting, "Block dismissal while submitting payment.")
    payment.pay()
    payment.resolve(first)
    let pending = payment.step
    #expect(pending.phase == .pending)
    #expect(pending.phase.isWaiting)
    payment.pay()
    payment.resolve(pending)
    #expect(payment.step == .confirmed)
    #expect(!payment.step.phase.isWaiting, "Allow the user to dismiss the receipt.")
}
