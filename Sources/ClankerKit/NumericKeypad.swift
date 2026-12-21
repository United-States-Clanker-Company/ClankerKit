import SwiftUI
import UIKit

public struct NumericKeypad: View {
    public struct Action {
        let title: LocalizedStringKey
        let perform: () -> Void

        public init(_ title: LocalizedStringKey, perform: @escaping () -> Void) {
            self.title = title
            self.perform = perform
        }
    }

    @Binding private var digits: String
    private let limit: Int
    private let bottomLeading: Action?
    @State private var feedback = UIImpactFeedbackGenerator(style: .light)

    public init(digits: Binding<String>, limit: Int, bottomLeading: Action? = nil) {
        self._digits = digits
        self.limit = limit
        self.bottomLeading = bottomLeading
    }

    public var body: some View {
        Grid(horizontalSpacing: 10, verticalSpacing: 10) {
            ForEach(0..<3) { row in
                GridRow {
                    ForEach(1...3, id: \.self) { column in
                        digit(row * 3 + column)
                    }
                }
            }
            GridRow {
                Color.clear
                    .gridCellUnsizedAxes([.horizontal, .vertical])
                    .overlay {
                        if let bottomLeading {
                            Button {
                                feedback.impactOccurred(intensity: 0.55)
                                bottomLeading.perform()
                            } label: {
                                Text(bottomLeading.title)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.4)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .contentShape(Rectangle())
                            }
                        }
                    }
                digit(0)
                Button {
                    guard !digits.isEmpty else { return }
                    feedback.impactOccurred(intensity: 0.55)
                    digits.removeLast()
                } label: {
                    Image(systemName: "delete.left")
                        .font(.title2)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Delete")
                .disabled(digits.isEmpty)
            }
        }
        .buttonStyle(KeyStyle())
    }

    private func digit(_ number: Int) -> some View {
        Button {
            guard digits.count < limit else { return }
            feedback.impactOccurred(intensity: 0.55)
            digits.append(String(number))
        } label: {
            Text(verbatim: String(number))
                .font(.system(.title, design: .rounded, weight: .medium))
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(.primary.opacity(0.055), in: .rect(cornerRadius: 18))
                .contentShape(Rectangle())
        }
        .disabled(digits.count >= limit)
    }
}

private struct KeyStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.55 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.95 : 1)
            .animation(.snappy(duration: 0.16), value: configuration.isPressed)
    }
}
