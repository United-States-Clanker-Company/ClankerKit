import SwiftUI

/// The app owns authorization and decides when an attempt has a final result.
public enum PaymentPhase: Equatable, Sendable {
    case checkout
    case processing
    case pending
    case confirmed

    public var isWaiting: Bool { self == .processing || self == .pending }
}

public struct PaymentSheet<Checkout: View, Confirmation: View>: View {
    private let phase: PaymentPhase
    private let checkout: () -> Checkout
    private let confirmation: () -> Confirmation

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        phase: PaymentPhase,
        @ViewBuilder checkout: @escaping () -> Checkout,
        @ViewBuilder confirmation: @escaping () -> Confirmation
    ) {
        self.phase = phase
        self.checkout = checkout
        self.confirmation = confirmation
    }

    public var body: some View {
        ZStack {
            if phase != .confirmed {
                checkout()
                    .opacity(phase.isWaiting ? 0 : 1)
                    .disabled(phase.isWaiting)
                    .accessibilityHidden(phase.isWaiting)
                    .transition(.opacity)
            }
            if phase != .checkout {
                VStack(spacing: 16) {
                    if phase == .confirmed {
                        PaymentCheckmark()
                        confirmation()
                            .transition(.opacity)
                    } else {
                        ProgressView()
                            .controlSize(.large)
                            .accessibilityLabel(phase == .pending ? "Checking payment" : "Processing payment")
                        if phase == .pending {
                            Text("Checking payment…")
                                .font(.headline)
                                .accessibilityHidden(true)
                        }
                    }
                }
                .padding(.top, phase == .confirmed ? 16 : 0)
                .transition(.opacity)
            }
        }
        .geometryGroup()
        .animation(reduceMotion ? nil : .smooth(duration: 0.24), value: phase)
        .sensoryFeedback(.success, trigger: phase) { _, new in new == .confirmed }
    }
}

private struct PaymentCheckmark: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drawn = false

    var body: some View {
        Circle()
            .fill(.green)
            .frame(width: 64, height: 64)
            .overlay {
                Path { path in
                    path.move(to: CGPoint(x: 18, y: 32))
                    path.addLine(to: CGPoint(x: 28, y: 42))
                    path.addLine(to: CGPoint(x: 47, y: 22))
                }
                .trim(from: 0, to: drawn ? 1 : 0)
                .stroke(.white, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }
            .scaleEffect(drawn ? 1 : 0.65)
            .onAppear {
                withAnimation(reduceMotion ? nil : .spring(duration: 0.45, bounce: 0.2)) {
                    drawn = true
                }
            }
            .accessibilityLabel("Payment confirmed")
    }
}
