import SwiftUI
import ClankerKit

private enum Purchase: String, CaseIterable {
    case pro = "Pro"
    case coins = "Coins"
    case apparel = "Apparel"

    var intent: String {
        switch self {
        case .pro: "Upgrade to Pro"
        case .coins: "Buy 100 coins"
        case .apparel: "Checkout · " + price
        }
    }

    var price: String {
        switch self {
        case .pro: "$19.99"
        case .coins: "$9.99"
        case .apparel: "$124"
        }
    }

    var symbol: String {
        switch self {
        case .pro: "sparkles"
        case .coins: "circle.hexagongrid.fill"
        case .apparel: "bag.fill"
        }
    }

    var hue: Angle {
        switch self {
        case .pro: .degrees(255)
        case .coins: .degrees(161)
        case .apparel: .zero
        }
    }
}

private enum Destination {
    case studio, episode
}

struct PaymentExample: View {
    @State private var purchase: Purchase
    @State private var payment = DemoPayment()
    @State private var presenting = false
    @State private var destination: Destination?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init() {
        self.init(startingAt: .pro)
    }

    fileprivate init(startingAt purchase: Purchase) {
        _purchase = State(initialValue: purchase)
    }

    var body: some View {
        if let destination {
            PurchaseDestination(destination: destination) { self.destination = nil }
        } else {
            let step = payment.step
            Surface(fill: .paper, dragToDismiss: false, dismissalDisabled: step.phase.isWaiting,
                    exitStyle: step.phase == .confirmed ? .disappear : .morph,
                    onHandoff: { destination = $0 }) {
                Label(purchase.intent, systemImage: purchase.symbol)
                    .font(.headline)
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 26)
                    .frame(minHeight: 60)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                    .onAppear {
                        presenting = false
                        payment = DemoPayment()
                    }
            } content: { actions in
                PaymentSheet(phase: step.phase) {
                    Checkout(purchase: purchase, payment: $payment, close: actions.dismiss)
                } confirmation: {
                    Receipt(purchase: purchase, actions: actions)
                }
                .foregroundStyle(Color.ink)
                .tint(Color.ink)
                .buttonStyle(.plain)
                .padding(20)
                .onAppear { presenting = true }
                .task(id: step) {
                    switch step {
                    case .processing: try? await Task.sleep(for: .milliseconds(1400))
                    case .pending: try? await Task.sleep(for: .seconds(3))
                    default: return
                    }
                    guard !Task.isCancelled else { return }
                    payment.resolve(step)
                }
                .sensoryFeedback(.error, trigger: step) { _, new in new == .declined }
            }
            .environment(\.colorScheme, .light)
            .overlay(alignment: .top) {
                if !presenting {
                    Picker("Purchase", selection: $purchase) {
                        ForEach(Purchase.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 340)
                    .padding(20)
                }
            }
            .background {
                Artwork()
                    .hueRotation(purchase.hue)
                    .animation(reduceMotion ? nil : .smooth(duration: 0.4), value: purchase)
                    .ignoresSafeArea()
            }
            .preferredColorScheme(.dark)
        }
    }
}

private struct Checkout: View {
    let purchase: Purchase
    @Binding var payment: DemoPayment
    let close: () -> Void
    @State private var card = false
    @State private var wallet = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let details = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 8))
        VStack(spacing: 22) {
            HStack {
                Button(action: close) {
                    Image(systemName: "xmark")
                        .frame(width: 44, height: 44)
                        .background(.primary.opacity(0.06), in: Circle())
                }
                .accessibilityLabel("Close checkout")
                Spacer()
                Text("Demo checkout")
                    .multilineTextAlignment(.center)
                Spacer()
                Menu {
                    Picker("Payment result", selection: $payment.outcome) {
                        ForEach(DemoPayment.Outcome.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .frame(width: 44, height: 44)
                        .background(.primary.opacity(0.06), in: Circle())
                }
                .accessibilityLabel("Payment result")
            }
            .font(.headline)

            HStack(spacing: 14) {
                Image(systemName: purchase.symbol)
                    .font(.title2.weight(.medium))
                    .foregroundStyle(.white)
                    .frame(width: 54, height: 54)
                    .background { Artwork().hueRotation(purchase.hue) }
                    .clipShape(.rect(cornerRadius: 15))
                    .accessibilityHidden(true)
                details {
                    VStack(alignment: .leading, spacing: 3) {
                        switch purchase {
                        case .pro:
                            Text("Pro").font(.headline)
                            Text("One-time upgrade")
                        case .coins:
                            Text("100 coins").font(.headline)
                            Text("Unlock Episode 8")
                        case .apparel:
                            Text("Everyday tee & tote").font(.headline)
                            Text("Free shipping")
                        }
                    }
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text(purchase.price).font(.title3.bold()).fixedSize()
                }
            }
            .padding(.horizontal, 4)

            if payment.step == .declined {
                Text("Payment declined. Try again or switch methods.")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
            if card {
                details {
                    Label("Demo card", systemImage: "creditcard")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("•••• 4242").monospacedDigit().fixedSize()
                }
                .font(.subheadline.weight(.medium))
                .padding()
                .background(.primary.opacity(0.05), in: .rect(cornerRadius: 16))
                .transition(.opacity)
            }
            VStack(spacing: 8) {
                Button {
                    if card { payment.pay() } else { wallet = true }
                } label: {
                    if payment.step == .declined {
                        Text("Try again")
                    } else if card {
                        Text("Pay " + purchase.price)
                    } else {
                        Label("Pay with wallet", systemImage: "wallet.bifold.fill")
                    }
                }
                .buttonStyle(PaymentButtonStyle())
                Button(card ? "Pay with wallet instead" : "Pay by card") { card.toggle() }
                    .font(.headline)
                    .frame(minHeight: 44)
            }
        }
        .animation(reduceMotion ? nil : .spring(duration: 0.4, bounce: 0.12), value: card)
        .alert("Demo wallet", isPresented: $wallet) {
            Button("Pay " + purchase.price) { payment.pay() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This simulated payment won’t charge you.")
        }
    }
}

private struct Receipt: View {
    let purchase: Purchase
    let actions: SurfaceActions<Destination>
    @State private var tracking = false

    var body: some View {
        VStack(spacing: 24) {
            switch purchase {
            case .pro:
                Text("You’re Pro")
                Button {
                    actions.handoff(.studio)
                } label: {
                    HStack(spacing: 8) {
                        RollingLabel("Create something", through: [
                            "Create without limits",
                            "Create with priority",
                            "Create in full resolution"
                        ])
                        .frame(maxWidth: .infinity)
                        Image(systemName: "arrow.right").accessibilityHidden(true)
                    }
                    .padding(.leading, 22)
                }
                .accessibilityLabel("Create something")
            case .coins:
                Text("100 coins added")
                Button { actions.handoff(.episode) } label: {
                    HStack {
                        Text("Watch Episode 8")
                        Image(systemName: "arrow.right")
                    }
                }
            case .apparel:
                VStack(spacing: 8) {
                    Text("Order confirmed")
                    Text("Arriving in 3–5 days")
                        .font(.body)
                        .foregroundStyle(Color.caption)
                }
                HStack(spacing: 12) {
                    Image(systemName: "tshirt.fill")
                    Image(systemName: "handbag.fill")
                }
                .foregroundStyle(Color.ember)
                .accessibilityLabel("Everyday tee and tote")
                DisclosureGroup("Track your order", isExpanded: $tracking) {
                    Text("Order #1048 · Preparing for shipment")
                        .font(.subheadline)
                        .padding(.top, 10)
                }
                .font(.headline)
                .padding(.horizontal, 8)
                Button("Done", action: actions.dismiss)
            }
        }
        .font(.title.bold())
        .multilineTextAlignment(.center)
        .buttonStyle(PaymentButtonStyle())
    }
}

private struct PaymentButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(Color.ink, in: Capsule())
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

private struct PurchaseDestination: View {
    let destination: Destination
    let close: () -> Void
    @State private var hue = Angle.zero
    @State private var start = Date.now
    @State private var paused: Date?

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Text(destination == .studio ? "Studio" : "Episode 8")
                    .font(.largeTitle.bold())
                Spacer()
                Button("Done", action: close).font(.headline)
            }
            switch destination {
            case .studio:
                Artwork()
                    .hueRotation(Purchase.pro.hue + hue)
                    .clipShape(.rect(cornerRadius: 32))
                Button("New variation") { hue += .degrees(53) }
                    .buttonStyle(PaymentButtonStyle())
            case .episode:
                TimelineView(.animation(minimumInterval: 1 / 30, paused: paused != nil)) { time in
                    let elapsed = (paused ?? time.date).timeIntervalSince(start)
                    let progress = elapsed.truncatingRemainder(dividingBy: 12) / 12
                    Artwork()
                        .hueRotation(Purchase.coins.hue + .degrees(progress * 360))
                        .clipShape(.rect(cornerRadius: 32))
                    HStack {
                        Button {
                            if let paused {
                                start.addTimeInterval(Date.now.timeIntervalSince(paused))
                                self.paused = nil
                            } else {
                                paused = .now
                            }
                        } label: {
                            Image(systemName: paused == nil ? "pause.fill" : "play.fill")
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel(paused == nil ? "Pause" : "Play")
                        ProgressView(value: progress)
                            .accessibilityLabel("Episode progress")
                    }
                    .tint(Color.ink)
                }
            }
        }
        .foregroundStyle(Color.ink)
        .padding(24)
        .frame(maxWidth: 540)
        .frame(maxWidth: .infinity)
        .background(Color.paper.ignoresSafeArea())
        .preferredColorScheme(.light)
    }
}

#Preview("Upgrade to Pro") {
    PaymentExample(startingAt: .pro)
}

#Preview("Buy 100 coins") {
    PaymentExample(startingAt: .coins)
}

#Preview("Apparel checkout") {
    PaymentExample(startingAt: .apparel)
}
