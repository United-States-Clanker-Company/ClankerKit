import Foundation
import SwiftUI
import Testing
@testable import ClankerKit

@Test func cancellationInvalidatesTheOldSheet() throws {
    var surface = SurfacePresentation.button
    surface.open()
    guard case let .sheet(first) = surface else { throw Failure.didNotOpen }
    surface.close(first, handingOff: false)
    #expect(surface == .button)

    surface.open()
    guard case let .sheet(second) = surface else { throw Failure.didNotOpen }
    let stale = surface.close(first, handingOff: true)
    #expect(!stale)
    #expect(surface == .sheet(second))
    let accepted = surface.close(second, handingOff: true)
    #expect(accepted)
    let duplicate = surface.close(second, handingOff: true)
    #expect(!duplicate)
    surface.close(second, handingOff: false)
    surface.open()
    #expect(surface == .handoff)
}

private enum Failure: Error { case didNotOpen }

@Test func disappearingKeepsTheReceiptsFrameWhileHandoffCoversTheScreen() {
    let layout = SurfaceLayout(size: CGSize(width: 390, height: 763),
                               insets: EdgeInsets(top: 47, leading: 0, bottom: 34, trailing: 0),
                               button: CGSize(width: 180, height: 60), contentHeight: 256)
    let receipt = layout.frame(for: .sheet(UUID()), collapse: 0)
    #expect(layout.frame(for: .disappearing, collapse: 0) == receipt)
    #expect(layout.frame(for: .handoff, collapse: 0) == layout.cover)
    #expect(layout.cover.height > receipt.height)
}

@Test func contentResizesFromTheBottomAndCanBeDraggedBackToItsButton() {
    func layout(height: CGFloat) -> SurfaceLayout {
        SurfaceLayout(size: CGSize(width: 390, height: 460),
                      insets: EdgeInsets(top: 59, leading: 0, bottom: 325, trailing: 0),
                      button: CGSize(width: 160, height: 56), contentHeight: height)
    }
    let phone = layout(height: 200)
    let code = layout(height: 320)
    #expect(phone.sheet.maxY == code.sheet.maxY)
    #expect(code.sheet.height == 320)
    #expect(code.sheet.minY == phone.sheet.minY - 120)
    let id = UUID()
    let partial = code.frame(for: .sheet(id), collapse: code.collapse(for: 80))
    #expect(code.button.width < partial.width && partial.width < code.sheet.width)
    #expect(code.frame(for: .sheet(id), collapse: code.collapse(for: 500)) == code.button)
    #expect(layout(height: 750).sheet.minY > 0)
    #expect(code.cover.contains(CGRect(x: 0, y: -59, width: 390, height: 844)))
}
