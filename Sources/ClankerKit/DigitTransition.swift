import SwiftUI

public struct DigitTransition: Transition {
    public init() {}

    public func body(content: Content, phase: TransitionPhase) -> some View {
        let position = phase.value
        content.visualEffect { digit, geometry in
            let height = geometry.size.height
            return digit
                .scaleEffect(1 - 0.1 * abs(position))
                .blur(radius: height * 0.18 * abs(position))
                .opacity(1 - abs(position))
                .offset(y: height * 0.45 * position)
        }
    }
}
