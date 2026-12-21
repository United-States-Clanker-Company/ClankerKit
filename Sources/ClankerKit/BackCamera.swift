import AVFoundation
import SwiftUI

/// Set `NSCameraUsageDescription` in the host app before starting the camera.
@MainActor
public final class BackCamera: CaptureSource {
    private let preview = PreviewView()
    private let service: CameraService

    public init() {
        // Bind the layer once before transferring exclusive session control to the camera actor.
        nonisolated(unsafe) let session = AVCaptureSession()
        preview.video.session = session
        preview.video.videoGravity = .resizeAspectFill
        service = CameraService(session)
    }

    public var viewfinder: some View { CameraPreview(preview: preview) }

    public func start() async throws {
        guard await AVCaptureDevice.requestAccess(for: .video) else {
            throw CameraError.permission
        }
        try await service.start()
        preview.updateRotation()
        preview.video.connection?.isEnabled = true
    }

    public func stop() async {
        await service.stop()
    }

    public func capture() async throws -> Data {
        guard let connection = preview.video.connection else { throw CameraError.unavailable }
        connection.isEnabled = false
        return try await service.takePhoto(angle: connection.videoRotationAngle)
    }
}

private enum CameraError: LocalizedError {
    case permission, unavailable, captureFailed

    var errorDescription: String? {
        switch self {
        case .permission: "Allow camera access in Settings to take photos."
        case .unavailable: "The rear camera is unavailable. Try again in a moment."
        case .captureFailed: "Couldn’t capture the photo. Please try again."
        }
    }
}

private struct CameraPreview: UIViewRepresentable {
    let preview: PreviewView
    func makeUIView(context: Context) -> PreviewView { preview }
    func updateUIView(_ uiView: PreviewView, context: Context) {}
}

private final class PreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    var video: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateRotation()
    }

    func updateRotation() {
        guard let connection = video.connection else { return }
        let angle: CGFloat = switch window?.windowScene?.effectiveGeometry.interfaceOrientation {
        case .landscapeLeft: 180
        case .landscapeRight: 0
        case .portraitUpsideDown: 270
        default: 90
        }
        if connection.videoRotationAngle != angle && connection.isVideoRotationAngleSupported(angle) {
            connection.videoRotationAngle = angle
        }
    }
}

private actor CameraService {
    private let session: AVCaptureSession
    private let output = AVCapturePhotoOutput()
    private var pending: PhotoDelegate?

    init(_ session: sending AVCaptureSession) { self.session = session }

    func start() throws {
        try Task.checkCancellation()
        if session.inputs.isEmpty {
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
            else { throw CameraError.unavailable }
            let input = try AVCaptureDeviceInput(device: device)
            session.beginConfiguration()
            defer { session.commitConfiguration() }
            session.sessionPreset = .photo
            guard session.canAddInput(input), session.canAddOutput(output) else {
                throw CameraError.unavailable
            }
            session.addInput(input)
            session.addOutput(output)
        }
        try Task.checkCancellation()
        if !session.isRunning { session.startRunning() }
        guard session.isRunning else { throw CameraError.unavailable }
    }

    func stop() {
        if session.isRunning { session.stopRunning() }
    }

    func takePhoto(angle: CGFloat) async throws -> Data {
        guard pending == nil, session.isRunning, let connection = output.connection(with: .video),
              connection.isActive, connection.isVideoRotationAngleSupported(angle) else {
            throw CameraError.unavailable
        }
        connection.videoRotationAngle = angle
        let settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
        settings.photoQualityPrioritization = .speed
        defer { pending = nil }
        return try await withCheckedThrowingContinuation { continuation in
            let delegate = PhotoDelegate(continuation)
            pending = delegate
            output.capturePhoto(with: settings, delegate: delegate)
        }
    }
}

private final class PhotoDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let continuation: CheckedContinuation<Data, Error>
    private var result: Result<Data, Error> = .failure(CameraError.captureFailed)

    init(_ continuation: CheckedContinuation<Data, Error>) {
        self.continuation = continuation
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        if let error {
            result = .failure(error)
        } else if let data = photo.fileDataRepresentation() {
            result = .success(data)
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings,
                     error: Error?) {
        continuation.resume(with: error.map(Result.failure) ?? result)
    }
}
