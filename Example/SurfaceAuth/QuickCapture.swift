import Photos
import SwiftUI
import ClankerKit

struct QuickCapture: View {
    #if targetEnvironment(simulator)
    @State private var camera = SampleCamera()
    #else
    @State private var camera = BackCamera()
    #endif

    @State private var saveFailed = false

    var body: some View {
        CaptureSurface(camera: camera) { jpeg in
            Task {
                do {
                    try await save(jpeg)
                } catch {
                    saveFailed = true
                }
            }
        }
        .background {
            Artwork()
                .hueRotation(.degrees(213))
                .ignoresSafeArea()
        }
        .preferredColorScheme(.dark)
        .alert("Photo wasn’t saved", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("You can still open and share this shot from the thumbnail. Check Photos access and available storage before your next shot.")
        }
    }

    private func save(_ jpeg: Data) async throws {
        guard await PHPhotoLibrary.requestAuthorization(for: .addOnly) == .authorized else {
            throw CocoaError(.fileWriteNoPermission)
        }
        try await PHPhotoLibrary.shared().performChanges {
            let photo = PHAssetCreationRequest.forAsset()
            photo.addResource(with: .photo, data: jpeg, options: nil)
        }
    }
}

#if targetEnvironment(simulator)
@MainActor @Observable
private final class SampleCamera: CaptureSource {
    private var dusk = false

    var viewfinder: some View {
        SampleLandscape(dusk: dusk)
            .aspectRatio(3 / 4, contentMode: .fill)
    }

    func start() async throws { dusk.toggle() }
    func stop() async {}

    func capture() async throws -> Data {
        let renderer = ImageRenderer(content: viewfinder.frame(width: 900, height: 1200))
        guard let jpeg = renderer.uiImage?.jpegData(compressionQuality: 0.95) else {
            throw CocoaError(.fileWriteUnknown)
        }
        return jpeg
    }
}

private struct SampleLandscape: View {
    let dusk: Bool

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let palette: [Color] = dusk
                ? [Color(red: 0.17, green: 0.22, blue: 0.47), .pink, .orange, .yellow]
                : [.indigo, .cyan, .mint, .white]
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                Gradient(colors: palette), startPoint: .zero, endPoint: CGPoint(x: 0, y: h * 0.66)
            ))
            let sun = CGRect(x: w * (dusk ? 0.51 : 0.21), y: h * 0.32, width: w * 0.27, height: w * 0.27)
            context.fill(Path(ellipseIn: sun), with: .color(.white.opacity(0.92)))

            for row in 0..<8 {
                let depth = CGFloat(row) / 7
                var ridge = Path()
                ridge.move(to: CGPoint(x: 0, y: h))
                for x in 0...400 {
                    let u = CGFloat(x) / 400
                    let t = u * 6 + CGFloat(row) * 3.55
                    let peaks = sin(t) * 0.068 + sin(t * 2.4) * 0.014 + cos(t * 7.2) * 0.005
                    let y = 0.47 + depth * 0.41 + peaks + 0.002 * sin(t * 71)
                    ridge.addLine(to: CGPoint(x: u * w, y: y * h))
                }
                ridge.addLine(to: CGPoint(x: w, y: h))
                ridge.closeSubpath()
                let tint = Color(hue: (dusk ? 0.99 : 0.51) - (dusk ? 0.31 : -0.095) * depth,
                                 saturation: 0.52 + 0.24 * depth, brightness: 0.94 - depth * 0.79)
                context.fill(ridge, with: .linearGradient(
                    Gradient(colors: [tint, tint.opacity(0.28)]),
                    startPoint: CGPoint(x: 0, y: (0.46 + depth * 0.41) * h),
                    endPoint: CGPoint(x: 0, y: (0.65 + depth * 0.47) * h)
                ))
            }
        }
    }
}
#endif

#Preview("Quick Capture") {
    QuickCapture()
}
