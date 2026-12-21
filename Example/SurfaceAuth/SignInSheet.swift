import SwiftUI
import ClankerKit

struct SignInSheet: View {
    let actions: SurfaceActions<PhoneNumber>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var signIn = SignIn()
    @State private var pageWidth: CGFloat = 0
    @State private var showsBack = false

    var body: some View {
        let step = signIn.step
        ZStack {
            if let sms = step.sms {
                page(isCode: true)
                    .opacity(step.isEditing ? 1 : 0)
                    .allowsHitTesting(step.isEditing)
                    .accessibilityHidden(!step.isEditing)
                    .overlay {
                        if !step.isEditing {
                            spinner(requesting: step == .resending(sms))
                        }
                    }
                    .transition(reduceMotion ? .opacity : .move(edge: .trailing))
            } else {
                let sending = !step.isEditing
                page(isCode: false)
                    .offset(x: sending && !reduceMotion ? -pageWidth : 0)
                    .opacity(sending && reduceMotion ? 0 : 1)
                    .allowsHitTesting(!sending)
                    .accessibilityHidden(sending)
                    .transition(reduceMotion ? .opacity : .move(edge: .leading))
                if sending {
                    spinner(requesting: true).transition(reduceMotion ? .opacity : .asymmetric(
                        insertion: .move(edge: .trailing), removal: .move(edge: .leading)
                    ))
                }
            }
        }
        .clipped()
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { pageWidth = $0 }
        .foregroundStyle(Color.ink)
        .buttonStyle(.plain)
        .onChange(of: step.sms != nil) { _, isCode in
            let motion = Animation.smooth(duration: 0.25).delay(isCode ? 0.28 : 0)
            withAnimation(reduceMotion ? nil : motion) { showsBack = isCode }
        }
        .sensoryFeedback(.error, trigger: signIn.error) { _, new in new != nil }
        .task(id: step) {
            switch step {
            case .readyToSend, .readyToCheck:
                try? await Task.sleep(for: .milliseconds(450))
            case .sending, .resending, .checking:
                try? await Task.sleep(for: .seconds(5))
            case .phone, .code, .verified:
                return
            }
            guard !Task.isCancelled else { return }
            withAnimation(step.sms == nil ? slide : fade) {
                signIn.complete(step)
            }
            if case .verified(let sms) = signIn.step {
                actions.handoff(sms.number)
            }
        }
    }

    private var slide: Animation {
        reduceMotion ? fade : .spring(duration: 0.44, bounce: 0.15)
    }

    private var fade: Animation { .easeInOut(duration: 0.18) }

    private func spinner(requesting: Bool) -> some View {
        ProgressView()
            .controlSize(.large)
            .tint(Color.ink)
            .accessibilityLabel(requesting ? "Requesting code" : "Checking code")
            .accessibilityIdentifier("loading")
            .frame(maxWidth: .infinity)
    }

    private func page(isCode: Bool) -> some View {
        let digits = Binding(
            get: { isCode ? signIn.code : signIn.phone },
            set: { value in
                withAnimation(typing) {
                    if isCode {
                        signIn.editCode(value)
                    } else {
                        signIn.editPhone(value)
                    }
                }
            }
        )

        return VStack(spacing: 20) {
            header(isCode: isCode)
            VStack(spacing: 6) {
                if isCode {
                    CodeDigits(code: signIn.code)
                } else {
                    PhoneDigits(digits: signIn.phone)
                }
                if let error = signIn.error {
                    Text(error)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.red)
                }
            }
            NumericKeypad(
                digits: digits,
                limit: isCode ? 6 : 10,
                bottomLeading: isCode ? .init("Resend") {
                    withAnimation(fade) { signIn.resend() }
                } : nil
            )
        }
        .padding(20)
        .geometryGroup()
    }

    private var typing: Animation? {
        reduceMotion ? nil : .smooth(duration: 0.32)
    }

    private func header(isCode: Bool) -> some View {
        Text(isCode ? "Enter code" : "Phone number")
            .font(.title3.weight(.semibold))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 48)
            .frame(maxWidth: .infinity, minHeight: 44)
            .accessibilityAddTraits(.isHeader)
            .overlay(alignment: .leading) {
                Button {
                    if isCode {
                        withAnimation(slide) { signIn.changeNumber() }
                    } else {
                        actions.dismiss()
                    }
                } label: {
                    NavigationMark(progress: showsBack ? 1 : 0)
                        .stroke(style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                        .frame(width: 14, height: 14)
                        .frame(width: 38, height: 38)
                        .background(.primary.opacity(0.06), in: .circle)
                        .frame(width: 44, height: 44)
                        .contentShape(.circle)
                }
                .accessibilityLabel(isCode ? "Back" : "Close")
            }
    }
}

private struct NavigationMark: Shape {
    var progress: CGFloat
    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let inset = rect.width * 0.2 * progress
        let rise = rect.height * 0.5 * progress
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX - inset, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + inset, y: rect.maxY - rise))
        path.move(to: CGPoint(x: rect.maxX - inset, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + inset, y: rect.minY + rise))
        return path
    }
}

private struct PhoneDigits: View {
    let digits: String

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(digits.enumerated()), id: \.offset) { index, digit in
                if index == 3 || index == 6 {
                    Color.clear.frame(width: 9)
                }
                Text(String(digit))
                    .transition(DigitTransition())
            }
        }
        .font(.system(.largeTitle, design: .rounded, weight: .medium).monospacedDigit())
        .lineLimit(1)
        .minimumScaleFactor(0.25)
        .geometryGroup()
        .frame(maxWidth: .infinity)
        .frame(height: 60)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Phone number")
        .accessibilityValue(digits)
        .accessibilityIdentifier("phone")
    }
}

private struct CodeDigits: View {
    let code: String

    var body: some View {
        let digits = Array(code)
        HStack(spacing: 7) {
            ForEach(0..<6) { index in
                ZStack {
                    if index < digits.count {
                        Text(String(digits[index]))
                            .font(.title.weight(.medium).monospacedDigit())
                            .minimumScaleFactor(0.5)
                            .transition(DigitTransition())
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(height: 60)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Verification code")
        .accessibilityValue(code)
        .accessibilityIdentifier("code")
    }
}
