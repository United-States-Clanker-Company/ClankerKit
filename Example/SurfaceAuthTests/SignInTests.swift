import Testing
@testable import SurfaceAuth

@Test func correctingTheNumberDuringThePauseCancelsSubmission() throws {
    var flow = SignIn()
    flow.editPhone("415 555")
    #expect(flow.step == .phone)
    flow.editPhone("015 555 0123")
    #expect(flow.step == .phone)
    #expect(flow.error != nil)
    flow.editPhone("+1 (415) 555-0123")
    let pending = flow.step
    let number = try #require(PhoneNumber("4155550123"))
    #expect(pending == .readyToSend(number))
    #expect(pending.isEditing)
    flow.editPhone("415555012")
    flow.complete(pending)
    #expect(flow.step == .phone)
    #expect(flow.error == nil)
    flow.editPhone("4155550124")
    flow.complete(pending)
    #expect(flow.step.isEditing)
    flow.complete(flow.step)
    let corrected = try #require(PhoneNumber("4155550124"))
    #expect(flow.step == .sending(corrected))
    #expect(!flow.step.isEditing)

    let request = flow.step
    flow.editPhone("415555012")
    flow.complete(request)
    #expect(flow.phone == corrected.digits, "Ignore edits once sending starts.")
    #expect(flow.step.sms?.number == corrected)
}

private func enterPhoneNumber() -> SignIn {
    var flow = SignIn()
    flow.editPhone("4155550123")
    flow.finishSubmission()
    return flow
}

private extension SignIn {
    mutating func finishSubmission() {
        #expect(step.isEditing)
        complete(step)
        #expect(!step.isEditing)
        complete(step)
    }
}

@Test func deletingTheLastCodeDigitKeepsTheCodeEditable() throws {
    var flow = enterPhoneNumber()
    let sms = try #require(flow.step.sms)
    flow.editCode("123459")
    let pending = flow.step
    #expect(pending.isEditing)
    flow.editCode("12345")
    flow.complete(pending)
    #expect(flow.step == .code(sms))
    #expect(flow.code == "12345")
    flow.editCode("123456")
    flow.complete(pending)
    #expect(flow.step.isEditing)
    flow.complete(flow.step)
    #expect(flow.step == .checking(sms, "123456"))
}

@Test func wrongCodeCanBeRetriedAndOnlyTheCurrentCodeWorks() throws {
    var flow = enterPhoneNumber()
    let original = try #require(flow.step.sms)
    flow.resend()
    flow.complete(flow.step)
    let current = try #require(flow.step.sms)
    #expect(current.code != original.code)
    flow.editCode(original.code)
    flow.finishSubmission()
    #expect(flow.error != nil)
    #expect(flow.code.isEmpty)
    flow.editCode("12345")
    #expect(flow.step == .code(current))
    flow.editCode(current.code)
    flow.finishSubmission()
    flow.changeNumber()
    #expect(flow.step == .verified(current))
}

@Test func changingTheNumberDuringVerificationRejectsTheOldReply() throws {
    var flow = enterPhoneNumber()
    let sms = try #require(flow.step.sms)
    flow.editCode(sms.code)
    flow.complete(flow.step)
    let request = flow.step
    #expect(request == .checking(sms, sms.code))
    flow.changeNumber()
    #expect(flow.phone == "4155550123")
    #expect(flow.step == .phone)
    flow.editPhone("6505550123")
    flow.complete(request)
    flow.finishSubmission()
    #expect(flow.step.sms?.number.formatted == "+1 (650) 555-0123")
}
