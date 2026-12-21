import SwiftUI

/// Replace the surface in `onHandoff`. For a seamless expansion, match the destination's background to `fill`.
public struct Surface<Value, Label: View, Content: View>: View {
    private let fill: Color
    private let buttonFill: Color
    private let dragToDismiss: Bool
    private let dismissalDisabled: Bool
    private let exitStyle: SurfaceExitStyle
    private let onHandoff: (Value) -> Void
    private let label: Label
    private let content: (SurfaceActions<Value>) -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var presentation = SurfacePresentation.button
    @State private var buttonSize = CGSize.zero
    @State private var sheetHeight: CGFloat = 0
    @GestureState(resetTransaction: Transaction(animation: .snappy)) private var drag: CGFloat = 0

    public init(
        fill: Color,
        buttonFill: Color? = nil,
        dragToDismiss: Bool = true,
        dismissalDisabled: Bool = false,
        exitStyle: SurfaceExitStyle = .morph,
        onHandoff: @escaping (Value) -> Void,
        @ViewBuilder label: () -> Label,
        @ViewBuilder content: @escaping (SurfaceActions<Value>) -> Content
    ) {
        self.fill = fill
        self.buttonFill = buttonFill ?? fill
        self.dragToDismiss = dragToDismiss
        self.dismissalDisabled = dismissalDisabled
        self.exitStyle = exitStyle
        self.onHandoff = onHandoff
        self.label = label()
        self.content = content
    }

    public var body: some View {
        GeometryReader { proxy in
            let layout = SurfaceLayout(size: proxy.size, insets: proxy.safeAreaInsets,
                                       button: buttonSize, contentHeight: sheetHeight)
            let progress = reduceMotion ? 0 : layout.collapse(for: drag)
            let frame = layout.frame(for: presentation, collapse: progress)
            let disappearing = presentation == .disappearing
            let radius = presentation == .handoff ? layout.coverRadius
                : presentation == .button ? frame.height / 2 : 34
            let shape = RoundedRectangle(cornerRadius: radius, style: .circular)

            Color.black.opacity(presentation == .button || disappearing ? 0 : 0.24 * (1 - progress))
                .ignoresSafeArea()
                .allowsHitTesting(false)

            (presentation == .button ? buttonFill : fill)
                .frame(width: frame.width, height: frame.height)
                .overlay {
                    if presentation == .button {
                        Button {
                            withAnimation(motion) { presentation.open() }
                        } label: {
                            label
                                .fixedSize()
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .onGeometryChange(for: CGSize.self, of: \.size) { buttonSize = $0 }
                        .transition(.opacity.animation(fade))
                    }
                }
                .overlay {
                    if case let .sheet(id) = presentation {
                        sheet(id: id, layout: layout)
                            .id(id)
                            .opacity(max(0, 1 - progress * 2))
                            .animation(reduceMotion ? nil : .easeOut(duration: 0.16).delay(0.11)) {
                                $0.opacity(sheetHeight == 0 ? 0 : 1)
                            }
                            .transition(.asymmetric(insertion: .identity, removal: .opacity.animation(fade)))
                    }
                }
                .clipShape(shape)
                .contentShape(shape)
                .scaleEffect(disappearing && !reduceMotion ? 0.90 : 1)
                .opacity(disappearing ? 0 : 1)
                .position(x: frame.midX, y: frame.midY)
        }
    }

    private var motion: Animation? {
        reduceMotion ? nil : .spring(duration: 0.46, bounce: 0.22)
    }

    private var fade: Animation? {
        reduceMotion ? nil : .easeOut(duration: 0.12)
    }

    private func sheet(id: UUID, layout: SurfaceLayout) -> some View {
        let actions = SurfaceActions<Value>(
            dismiss: { dismiss(id) },
            handoff: { handoff($0, from: id) }
        )

        let handleHeight: CGFloat = dragToDismiss ? 25 : 0
        let scrolls = sheetHeight > layout.sheet.height
        let pull = DragGesture(coordinateSpace: .global)
            .updating($drag) { value, distance, _ in
                distance = max(0, value.translation.height)
            }
            .onEnded { value in
                if layout.collapse(for: value.predictedEndTranslation.height) > 0.5 {
                    dismiss(id)
                }
            }

        return VStack(spacing: 0) {
            if dragToDismiss {
                Capsule()
                    .fill(.primary.opacity(0.18))
                    .frame(width: 36, height: 5)
                    .frame(maxWidth: .infinity, minHeight: handleHeight)
                    .contentShape(Rectangle())
                    .gesture(pull, isEnabled: scrolls && !dismissalDisabled)
                    .accessibilityHidden(true)
            }
            ScrollView {
                content(actions)
                    .frame(maxWidth: .infinity)
                    .onGeometryChange(for: CGFloat.self, of: { $0.size.height.rounded(.up) }) { height in
                        guard presentation == .sheet(id) else { return }
                        withAnimation(motion) { sheetHeight = height + handleHeight }
                    }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(width: layout.sheet.width, height: layout.sheet.height, alignment: .top)
        .contentShape(Rectangle())
        .simultaneousGesture(pull, isEnabled: dragToDismiss && !scrolls && !dismissalDisabled)
        .accessibilityAction(.escape, actions.dismiss)
    }

    private func dismiss(_ id: UUID) {
        guard !dismissalDisabled else { return }
        if exitStyle == .disappear {
            disappear(id) {
                presentation = .button
                sheetHeight = 0
            }
            return
        }
        withAnimation(motion) {
            if presentation.close(id, handingOff: false) { sheetHeight = 0 }
        }
    }

    private func handoff(_ value: Value, from id: UUID) {
        if exitStyle == .disappear {
            disappear(id) { onHandoff(value) }
            return
        }
        guard presentation == .sheet(id) else { return }
        let expansion: Animation? = reduceMotion ? nil : .timingCurve(0.32, -0.07, 0.66, 0.32, duration: 0.46)
        withAnimation(expansion, completionCriteria: .removed) {
            _ = presentation.close(id, handingOff: true)
        } completion: {
            onHandoff(value)
        }
    }

    private func disappear(_ id: UUID, then completion: @escaping () -> Void) {
        guard presentation == .sheet(id) else { return }
        withAnimation(.easeOut(duration: 0.16), completionCriteria: .removed) {
            presentation = .disappearing
        } completion: {
            completion()
        }
    }
}

struct SurfaceLayout {
    let button: CGRect
    let sheet: CGRect
    let cover: CGRect
    let coverRadius: CGFloat

    init(size: CGSize, insets: EdgeInsets, button: CGSize, contentHeight: CGFloat) {
        self.button = CGRect(
            x: (size.width - button.width) / 2,
            y: size.height * 0.87 - button.height / 2,
            width: button.width, height: button.height
        )
        let width = max(0, min(size.width - 24, 480))
        let height = min(contentHeight, max(0, size.height - 24))
        sheet = CGRect(x: (size.width - width) / 2, y: size.height - height - 12,
                       width: width, height: height)
        let screen = CGRect(x: -insets.leading, y: -insets.top,
                            width: size.width + insets.leading + insets.trailing,
                            height: size.height + insets.top + insets.bottom)
        // Keep the expanding corners visible in flight, then carry them past the screen.
        coverRadius = min(screen.width, screen.height) * 0.7
        cover = screen.insetBy(dx: -coverRadius / 2, dy: -coverRadius)
    }

    func collapse(for distance: CGFloat) -> CGFloat {
        min(1, max(0, distance / max(sheet.height * 0.75, 1)))
    }

    func frame(for presentation: SurfacePresentation, collapse: CGFloat) -> CGRect {
        switch presentation {
        case .button: return button
        case .disappearing: return sheet
        case .handoff: return cover
        case .sheet:
            guard sheet.height > 0 else { return button }
            return CGRect(
                x: sheet.minX + (button.minX - sheet.minX) * collapse,
                y: sheet.minY + (button.minY - sheet.minY) * collapse,
                width: sheet.width + (button.width - sheet.width) * collapse,
                height: sheet.height + (button.height - sheet.height) * collapse
            )
        }
    }
}
