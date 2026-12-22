import SwiftUI
import ClankerKit

private enum ReportStep: Equatable {
    case draft
    case followUp
    case submitting(contact: PhoneNumber?)

    var isSubmitting: Bool {
        if case .submitting = self { return true }
        return false
    }
}

struct HelpFlag: View {
    let member: PhoneNumber
    @State private var step = ReportStep.draft

    var body: some View {
        Resolve(fill: .paper, buttonFill: .ember, confirmation: "Report submitted",
                dismissalDisabled: step.isSubmitting) {
            Image(systemName: "flag.fill")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .accessibilityLabel("Report a bug")
        } content: { actions in
            BugReport(member: member, actions: actions, step: $step)
        }
    }
}

private struct BugReport: View {
    let member: PhoneNumber
    let actions: ResolveActions
    @Binding var step: ReportStep
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pageWidth: CGFloat = 0
    @State private var draft = ""
    @State private var needsDescription = false
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            page(followUp: false)
            page(followUp: true)
        }
        .clipped()
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { pageWidth = $0 }
        .animation(reduceMotion ? .easeInOut(duration: 0.18) : .spring(duration: 0.44, bounce: 0.15),
                   value: step == .draft)
        .buttonStyle(.plain)
        .foregroundStyle(Color.ink)
        .tint(Color.ember)
        .onAppear { focused = true }
        .onDisappear { step = .draft }
        .task(id: step) {
            guard step.isSubmitting else { return }
            do { try await Task.sleep(for: .milliseconds(600)) }
            catch { return }
            actions.complete()
        }
    }

    private func page(followUp: Bool) -> some View {
        let active = followUp == (step != .draft)
        return VStack(spacing: 16) {
            Text(followUp ? "Can we follow up?" : "What went wrong?")
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 44)
                .frame(maxWidth: .infinity, minHeight: 44)
                .accessibilityAddTraits(.isHeader)
                .overlay(alignment: .leading) {
                    Button {
                        if followUp {
                            step = .draft
                            focused = true
                        } else {
                            actions.dismiss()
                        }
                    } label: {
                        Image(systemName: followUp ? "chevron.left" : "xmark")
                            .font(.system(size: 17, weight: .semibold))
                            .frame(width: 44, height: 44)
                            .background(.primary.opacity(0.06), in: Circle())
                    }
                    .keyboardShortcut(.cancelAction)
                    .accessibilityLabel(followUp ? "Back" : "Close report")
                }
            if followUp {
                Text("We’ll only text \(member.formatted) if we need more details about your report.")
                    .multilineTextAlignment(.center)
                VStack(spacing: 10) {
                    Button { step = .submitting(contact: member) } label: {
                        label("Yes, text me", loading: step == .submitting(contact: member))
                    }
                    Button { step = .submitting(contact: nil) } label: {
                        label("No thanks", loading: step == .submitting(contact: nil), secondary: true)
                    }
                }
            } else {
                editor
            }
        }
        .padding(20)
        .geometryGroup()
        .offset(x: active || reduceMotion ? 0 : (followUp ? pageWidth : -pageWidth))
        .opacity(active || !reduceMotion ? 1 : 0)
        .disabled(!active || step.isSubmitting)
        .accessibilityHidden(!active)
    }

    private var editor: some View {
        Group {
            TextField("Describe the issue…", text: $draft, axis: .vertical)
                .lineLimit(4...7)
                .focused($focused)
                .padding(16)
                .background(.primary.opacity(0.05), in: .rect(cornerRadius: 18))
                .accessibilityIdentifier("report")
                .onChange(of: draft) { needsDescription = false }
            if needsDescription {
                Text("Describe the issue before submitting.")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.red)
            }
            Button {
                guard !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    needsDescription = true
                    focused = true
                    return
                }
                focused = false
                step = .followUp
            } label: {
                label("Submit report")
            }
        }
    }

    private func label(_ title: LocalizedStringKey, loading: Bool = false, secondary: Bool = false) -> some View {
        Text(title)
            .font(.headline)
            .opacity(loading ? 0 : 1)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(secondary ? Color.ink.opacity(0.06) : Color.ink, in: Capsule())
            .foregroundStyle(secondary ? Color.ink : .white)
            .overlay {
                if loading { ProgressView().tint(secondary ? Color.ink : .white) }
            }
            .accessibilityLabel(loading ? "Submitting report" : title)
    }
}
