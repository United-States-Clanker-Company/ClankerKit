import SwiftUI

@MainActor
public struct ResolveActions {
    /// Return to the button without showing a confirmation.
    public let dismiss: () -> Void
    /// Show confirmation in the open popover, then collapse it back into the button.
    public let complete: () -> Void
}

/// A button that opens a centered, content-sized modal over its screen.
/// Keep the button in the layout until the form has returned to it.
public struct Resolve<Label: View, Content: View>: View {
    private let fill: Color
    private let buttonFill: Color
    private let confirmation: LocalizedStringResource
    private let dismissalDisabled: Bool
    private let label: Label
    private let content: (ResolveActions) -> Content

    @State private var presented = false
    @State private var source = CGRect.zero
    @AccessibilityFocusState private var focused: Bool

    public init(
        fill: Color,
        buttonFill: Color? = nil,
        confirmation: LocalizedStringResource = "Completed",
        dismissalDisabled: Bool = false,
        @ViewBuilder label: () -> Label,
        @ViewBuilder content: @escaping (ResolveActions) -> Content
    ) {
        self.fill = fill
        self.buttonFill = buttonFill ?? fill
        self.confirmation = confirmation
        self.dismissalDisabled = dismissalDisabled
        self.label = label()
        self.content = content
    }

    public var body: some View {
        Button {
            withTransaction(\.disablesAnimations, true) { presented = true }
        } label: {
            label
                .fixedSize()
                .background(buttonFill, in: Capsule(style: .circular))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityFocused($focused)
        .allowsHitTesting(!presented)
        .accessibilityHidden(presented)
        .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { source = $0 }
        .opacity(presented ? 0 : 1)
        .fullScreenCover(isPresented: $presented, onDismiss: { focused = true }) {
            ResolvePanel(source: source, fill: fill, buttonFill: buttonFill, confirmation: confirmation,
                         dismissalDisabled: dismissalDisabled, label: label, content: content)
                .presentationBackground(.clear)
                .interactiveDismissDisabled()
        }
    }
}

private struct ResolvePanel<Label: View, Content: View>: View {
    private enum Stage {
        case presenting, form, success, closing
    }

    let source: CGRect
    let fill: Color
    let buttonFill: Color
    let confirmation: LocalizedStringResource
    let dismissalDisabled: Bool
    let label: Label
    let content: (ResolveActions) -> Content

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = Stage.presenting
    @State private var height: CGFloat = 0

    var body: some View {
        GeometryReader { proxy in
            let bounds = proxy.frame(in: .global)
            let button = source.offsetBy(dx: -bounds.minX, dy: -bounds.minY)
            let width = min(420, max(0, bounds.width - 40))
            let available = max(0, bounds.height - 32)
            let panelHeight = min(height, available)
            let panel = CGRect(x: (bounds.width - width) / 2, y: (bounds.height - panelHeight) / 2,
                               width: width, height: panelHeight)
            let expanded = stage == .form || stage == .success
            let frame = expanded ? panel : button
            let radius = expanded ? 34 : min(button.width, button.height) / 2

            Color.black.opacity(expanded ? 0.32 : 0)
                .ignoresSafeArea()
                .accessibilityHidden(true)

            (expanded ? fill : buttonFill)
                .frame(width: frame.width, height: frame.height)
                .overlay {
                    if stage == .presenting || stage == .form {
                        form
                            .frame(width: width, height: height == 0 ? available : panelHeight)
                            .animation(arrival) {
                                $0.opacity(stage == .form ? 1 : 0)
                            }
                            .transition(.opacity.animation(fade))
                    }
                    VStack(spacing: 14) {
                        Image(systemName: "checkmark.circle.fill")
                            .resizable()
                            .scaledToFit()
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .green)
                            .frame(maxWidth: 64, maxHeight: 64)
                        Text(confirmation)
                            .font(.title3.weight(.semibold))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 16)
                    .frame(width: width, height: panelHeight)
                    .contentShape(Rectangle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(confirmation), isEnabled: stage == .success)
                    .accessibilityHidden(stage != .success)
                    .allowsHitTesting(false)
                    .animation(fade) { $0.opacity(stage == .success ? 1 : 0) }
                    label
                        .fixedSize()
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                        .animation(stage == .closing ? arrival : fade) {
                            $0.opacity(expanded ? 0 : 1)
                        }
                }
                .clipShape(.rect(cornerRadius: radius, style: .circular))
                .geometryGroup()
                .position(x: frame.midX, y: frame.midY)
                .allowsHitTesting(stage == .form)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .sensoryFeedback(.success, trigger: stage == .success) { _, success in success }
        .task(id: stage) {
            guard stage == .success else { return }
            AccessibilityNotification.Announcement(String(localized: confirmation)).post()
            do { try await Task.sleep(for: .milliseconds(1100)) }
            catch { return }
            close()
        }
    }

    private var motion: Animation? {
        reduceMotion ? nil : .spring(duration: 0.44, bounce: 0.15)
    }

    private var fade: Animation? {
        reduceMotion ? nil : .easeOut(duration: 0.12)
    }

    private var arrival: Animation? {
        reduceMotion ? nil : .easeOut(duration: 0.16).delay(0.14)
    }

    private var form: some View {
        let actions = ResolveActions(dismiss: {
            guard stage == .form, !dismissalDisabled else { return }
            close()
        }, complete: {
            guard stage == .form else { return }
            withAnimation(fade) { stage = .success }
        })

        return ScrollView {
            content(actions)
                .frame(maxWidth: .infinity)
                .onGeometryChange(for: CGFloat.self, of: { $0.size.height.rounded(.up) }) { measured in
                    withAnimation(motion) {
                        height = measured
                        if stage == .presenting { stage = .form }
                    }
                }
        }
        .scrollBounceBehavior(.basedOnSize)
        .accessibilityAction(.escape, actions.dismiss)
    }

    private func close() {
        withAnimation(motion) {
            stage = .closing
        } completion: {
            withTransaction(\.disablesAnimations, true) { dismiss() }
        }
    }
}
