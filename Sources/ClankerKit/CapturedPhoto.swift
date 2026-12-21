import ImageIO
import QuickLook
import SwiftUI
import UniformTypeIdentifiers

final class CapturedPhoto: NSObject, QLPreviewItem, Sendable {
    private let url: URL
    let image: UIImage

    var previewItemURL: URL? { url }
    var previewItemTitle: String? { "Quick Capture" }

    @concurrent static func prepare(_ jpeg: Data) async throws -> CapturedPhoto {
        try CapturedPhoto(jpeg: jpeg)
    }

    private static let directory: URL = {
        let folder = FileManager.default.temporaryDirectory.appending(path: "clanker-kit.capture", directoryHint: .isDirectory)
        // A terminated app may have left a preview behind.
        try? FileManager.default.removeItem(at: folder)
        return folder
    }()

    private init(jpeg: Data) throws {
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1600,
            kCGImageSourceShouldCacheImmediately: true
        ] as CFDictionary
        guard let source = CGImageSourceCreateWithData(jpeg as CFData, nil),
              CGImageSourceGetType(source) as String? == UTType.jpeg.identifier,
              let frame = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        image = UIImage(cgImage: frame)
        try FileManager.default.createDirectory(at: Self.directory, withIntermediateDirectories: true)
        url = Self.directory.appending(path: UUID().uuidString + ".jpg")
        try jpeg.write(to: url, options: [.atomic, .completeFileProtection])
        super.init()
    }

    deinit { try? FileManager.default.removeItem(at: url) }
}

struct PhotoPreviewButton: UIViewControllerRepresentable {
    let photo: CapturedPhoto
    let reduceMotion: Bool

    func makeUIViewController(context: Context) -> Controller { Controller(photo: photo) }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.photo = photo
        controller.reduceMotion = reduceMotion
    }

    final class Controller: UIViewController, QLPreviewControllerDataSource, QLPreviewControllerDelegate {
        var photo: CapturedPhoto
        var reduceMotion = false

        init(photo: CapturedPhoto) {
            self.photo = photo
            super.init(nibName: nil, bundle: nil)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { nil }

        override func loadView() {
            let button = UIButton(type: .custom)
            button.accessibilityLabel = "View last photo"
            button.addAction(UIAction { [weak self] _ in self?.open() }, for: .touchUpInside)
            view = button
        }

        private func open() {
            guard presentedViewController == nil else { return }
            let viewer = QLPreviewController()
            viewer.modalPresentationStyle = .fullScreen
            viewer.dataSource = self
            viewer.delegate = self

            // Keep the shot visible while Quick Look loads its remote preview.
            let still = UIImageView(image: photo.image)
            still.frame = viewer.view.bounds
            still.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            still.contentMode = .scaleAspectFit
            still.backgroundColor = .black
            viewer.view.addSubview(still)
            present(viewer, animated: !reduceMotion) {
                UIView.animate(withDuration: 0.22, delay: 0.16) {
                    still.alpha = 0
                } completion: { _ in
                    still.removeFromSuperview()
                }
            }
        }

        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }

        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            photo
        }

        func previewController(_ controller: QLPreviewController, frameFor item: QLPreviewItem,
                               inSourceView source: AutoreleasingUnsafeMutablePointer<UIView?>) -> CGRect {
            source.pointee = view.window
            return reduceMotion ? .zero : view.convert(view.bounds, to: view.window)
        }

        func previewController(_ controller: QLPreviewController, transitionImageFor item: QLPreviewItem,
                               contentRect: UnsafeMutablePointer<CGRect>) -> UIImage? {
            let bounds = view.bounds
            guard !reduceMotion, !bounds.isEmpty else { return nil }
            contentRect.pointee = bounds
            return UIGraphicsImageRenderer(bounds: bounds).image { _ in
                let image = photo.image
                let ratio = max(bounds.width / image.size.width, bounds.height / image.size.height)
                image.draw(in: bounds.insetBy(dx: (bounds.width - image.size.width * ratio) / 2,
                                              dy: (bounds.height - image.size.height * ratio) / 2))
            }
        }
    }
}
