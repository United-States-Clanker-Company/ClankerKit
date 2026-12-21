import Foundation

public enum SurfaceExitStyle: Sendable {
    case morph
    case disappear
}

@MainActor
public struct SurfaceActions<Value> {
    public let dismiss: () -> Void
    public let handoff: (Value) -> Void
}

enum SurfacePresentation: Equatable {
    case button
    case sheet(UUID)
    case disappearing
    case handoff

    mutating func open() {
        guard self == .button else { return }
        self = .sheet(UUID())
    }

    @discardableResult
    mutating func close(_ id: UUID, handingOff: Bool) -> Bool {
        guard self == .sheet(id) else { return false }
        self = handingOff ? .handoff : .button
        return true
    }
}
