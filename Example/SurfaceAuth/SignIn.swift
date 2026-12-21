import Foundation

struct PhoneNumber: Equatable {
    let digits: String

    init?(_ input: String) {
        let digits = Self.localDigits(input)
        guard digits.wholeMatch(of: /[2-9][0-9]{2}[2-9][0-9]{6}/) != nil else { return nil }
        self.digits = digits
    }

    static func localDigits(_ input: String) -> String {
        let digits = input.filter { $0.isASCII && $0.isNumber }
        return digits.first == "1" && digits.count == 11 ? String(digits.dropFirst()) : digits
    }

    var formatted: String {
        "+1 (\(digits.prefix(3))) \(digits.dropFirst(3).prefix(3))-\(digits.suffix(4))"
    }
}

struct DemoSMS: Equatable {
    let number: PhoneNumber
    let code: String
}

struct SignIn {
    enum Step: Equatable {
        case phone
        case readyToSend(PhoneNumber)
        case sending(PhoneNumber)
        case code(DemoSMS)
        case readyToCheck(DemoSMS, String)
        case resending(DemoSMS)
        case checking(DemoSMS, String)
        case verified(DemoSMS)

        var sms: DemoSMS? {
            switch self {
            case .code(let sms), .readyToCheck(let sms, _), .checking(let sms, _),
                 .resending(let sms), .verified(let sms): sms
            case .phone, .readyToSend, .sending: nil
            }
        }

        var isEditing: Bool {
            switch self {
            case .phone, .readyToSend, .code, .readyToCheck: true
            case .sending, .resending, .checking, .verified: false
            }
        }
    }

    private(set) var step = Step.phone
    private(set) var phone = ""
    private(set) var code = ""
    private(set) var error: String?

    mutating func editPhone(_ input: String) {
        guard step.isEditing, step.sms == nil else { return }
        phone = PhoneNumber.localDigits(input)
        error = nil
        if let number = PhoneNumber(phone) {
            step = .readyToSend(number)
        } else {
            step = .phone
            if phone.count >= 10 { error = "Check the area code and number." }
        }
    }

    mutating func changeNumber() {
        switch step {
        case .code, .readyToCheck, .checking, .resending:
            step = .phone
            code = ""
            error = nil
        case .phone, .readyToSend, .sending, .verified:
            break
        }
    }

    mutating func editCode(_ input: String) {
        guard step.isEditing, let sms = step.sms else { return }
        let digits = input.filter { $0.isASCII && $0.isNumber }
        guard digits.count <= 6 else { return }
        code = digits
        error = nil
        step = code.count == 6 ? .readyToCheck(sms, code) : .code(sms)
    }

    mutating func resend() {
        guard step.isEditing, let sms = step.sms else { return }
        code = ""
        error = nil
        step = .resending(sms)
    }

    mutating func complete(_ request: Step) {
        guard request == step else { return }
        switch request {
        case .readyToSend(let number):
            step = .sending(number)
        case .readyToCheck(let sms, let attempt):
            step = .checking(sms, attempt)
        case .sending(let number):
            step = .code(DemoSMS(number: number, code: "123456"))
        case .resending(let sms):
            let next = sms.code == "123456" ? "654321" : "123456"
            step = .code(DemoSMS(number: sms.number, code: next))
        case .checking(let sms, let attempt):
            if attempt == sms.code {
                step = .verified(sms)
            } else {
                code = ""
                error = "That code didn’t match. Try again."
                step = .code(sms)
            }
        case .phone, .code, .verified:
            break
        }
    }
}
