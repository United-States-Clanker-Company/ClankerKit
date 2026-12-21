import SwiftUI

public struct RollingLabel: View {
    private let title: String
    private let introduction: [String]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var index = 0

    public init(_ title: String, through introduction: [String]) {
        self.title = title
        self.introduction = introduction
    }

    public var body: some View {
        let lines = introduction + [title]
        let animate = !reduceMotion && !voiceOver
        let current = animate ? min(index, introduction.count) : introduction.count
        ZStack {
            ForEach(lines.indices, id: \.self) { row in
                let direction = CGFloat((row - current).signum())
                Text(lines[row])
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .visualEffect { label, geometry in
                        label
                            .blur(radius: abs(direction) * 4)
                            .opacity(direction == 0 ? 1 : 0)
                            .offset(y: direction * geometry.size.height)
                    }
            }
        }
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .task(id: animate ? lines : []) {
            index = 0
            guard animate else { return }
            for next in introduction.indices {
                do { try await Task.sleep(for: .milliseconds(1800)) }
                catch { return }
                withAnimation(.spring(duration: 0.48, bounce: 0.14)) {
                    index = next + 1
                }
            }
        }
    }
}
