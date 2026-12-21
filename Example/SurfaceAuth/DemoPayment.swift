import Foundation
import ClankerKit

struct DemoPayment {
    enum Outcome: String, CaseIterable {
        case approve = "Approve"
        case declineOnce = "Decline once"
        case delay = "Delayed approval"
    }

    enum Step: Equatable {
        case review
        case processing(UUID, Outcome)
        case pending(UUID)
        case declined
        case confirmed

        var phase: PaymentPhase {
            switch self {
            case .review, .declined: .checkout
            case .processing: .processing
            case .pending: .pending
            case .confirmed: .confirmed
            }
        }
    }

    private(set) var step = Step.review
    var outcome = Outcome.approve

    mutating func pay() {
        guard step.phase == .checkout else { return }
        step = .processing(UUID(), outcome)
        if outcome == .declineOnce { outcome = .approve }
    }

    mutating func resolve(_ request: Step) {
        guard step == request else { return }
        switch request {
        case .processing(_, .approve), .pending:
            step = .confirmed
        case .processing(_, .declineOnce):
            step = .declined
        case .processing(let id, .delay):
            step = .pending(id)
        case .review, .declined, .confirmed:
            break
        }
    }
}
