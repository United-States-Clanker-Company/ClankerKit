import Foundation
import SwiftUI
import Testing
@testable import ClankerKit

@Test(arguments: [CGSize(width: 320, height: 480), CGSize(width: 393, height: 795),
                  CGSize(width: 1024, height: 720), CGSize(width: 820, height: 1130)])
func cameraControlsStayOutsideThePicture(size: CGSize) {
    let layout = CaptureLayout(size: size)
    let screen = CGRect(origin: .zero, size: size)
    #expect(screen.contains(layout.viewfinder))
    #expect(screen.contains(layout.shutter))
    #expect(screen.contains(layout.thumbnail))
    #expect(layout.viewfinder.maxY < layout.shutter.minY)
    #expect(layout.viewfinder.maxY < layout.thumbnail.minY)
    #expect(layout.thumbnail.minX > layout.shutter.maxX)
    #expect(layout.shutter.midX == screen.midX)
    #expect(layout.thumbnail.midY == layout.shutter.midY)
}

@Test func portraitCameraUsesTheSpaceAboveALowShutter() {
    let size = CGSize(width: 390, height: 763)
    let layout = CaptureLayout(size: size)
    #expect(layout.shutter.midY > size.height * 0.9)
    #expect(layout.viewfinder.height > size.height * 0.75)
    #expect(layout.viewfinder.width > size.width * 0.9)
}

@MainActor
@Test func eachThumbnailOwnsItsOriginalEvenAfterAnotherShot() async throws {
    func jpeg(_ color: UIColor) throws -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 30, height: 40))
        return try #require(renderer.image { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 30, height: 40))
        }.jpegData(compressionQuality: 0.95))
    }
    let blue = try jpeg(.blue)
    let orange = try jpeg(.orange)
    let first = try await CapturedPhoto.prepare(blue)
    let second = try await CapturedPhoto.prepare(orange)
    let firstPreview = try #require(first.previewItemURL)
    let secondPreview = try #require(second.previewItemURL)
    #expect(try Data(contentsOf: firstPreview) == blue)
    #expect(try Data(contentsOf: secondPreview) == orange)
    await #expect(throws: CocoaError.self) {
        try await CapturedPhoto.prepare(Data())
    }
    #expect(try Data(contentsOf: secondPreview) == orange)
}
