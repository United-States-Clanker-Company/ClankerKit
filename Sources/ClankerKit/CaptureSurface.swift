import SwiftUI

/// Fill the viewfinder and center the preview and JPEG on the same subject.
@MainActor
public protocol CaptureSource: AnyObject {
    associatedtype Viewfinder: View
    var viewfinder: Viewfinder { get }
    func start() async throws
    func capture() async throws -> Data
    func stop() async
}

enum CaptureStage: Equatable {
    case idle
    case starting
    case live
    case capturing
    case landing(CapturedPhoto)

    var canClose: Bool { self == .starting || self == .live }

    var isOpen: Bool {
        switch self {
        case .starting, .live, .capturing: true
        case .idle, .landing: false
        }
    }
}

struct CaptureLayout {
    let shutter: CGRect
    let viewfinder: CGRect
    let thumbnail: CGRect

    init(size: CGSize) {
        let diameter = min(80, size.width / 3, size.height / 4)
        let center = CGPoint(x: size.width / 2, y: size.height - max(diameter / 2, size.height * 0.09))
        shutter = CGRect(x: center.x - diameter / 2, y: center.y - diameter / 2,
                         width: diameter, height: diameter)
        let available = CGSize(width: max(0, size.width - 24), height: max(0, shutter.minY - 32))
        let widestAspect: CGFloat = size.width > size.height ? 4 / 3 : 3 / 4
        let width = min(available.width, available.height * widestAspect)
        let height = min(available.height, width * 16 / 9)
        viewfinder = CGRect(x: center.x - width / 2, y: 12 + (available.height - height) / 2,
                            width: width, height: height)
        let side = diameter * 0.8
        thumbnail = CGRect(x: center.x + diameter - side / 2, y: center.y - side / 2,
                           width: side, height: side)
    }
}

/// Keep the camera alive across view updates. Use `onCapture` to save the original JPEG.
public struct CaptureSurface<Camera: CaptureSource>: View {
    private let camera: Camera
    private let onCapture: (Data) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var stage = CaptureStage.idle
    @State private var previous: CapturedPhoto?
    @State private var failure: String?

    public init(camera: Camera, onCapture: @escaping (Data) -> Void) {
        self.camera = camera
        self.onCapture = onCapture
    }

    public var body: some View {
        GeometryReader { proxy in
            let layout = CaptureLayout(size: proxy.size)

            Color.black.opacity(stage.isOpen ? 0.94 : 0)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            shutter
                .frame(width: layout.shutter.width, height: layout.shutter.height)
                .position(x: layout.shutter.midX, y: layout.shutter.midY)
                .background {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture(perform: close)
                        .padding(.top, layout.viewfinder.maxY)
                        .ignoresSafeArea(.container, edges: [.horizontal, .bottom])
                        .allowsHitTesting(stage.canClose)
                        .accessibilityHidden(true)
                }

            Color.black
                .overlay { camera.viewfinder }
                .overlay {
                    if stage == .starting {
                        ProgressView()
                            .tint(.white)
                            .accessibilityLabel("Starting camera")
                    }
                }
                .modifier(PictureFrame(rect: stage.isOpen ? layout.viewfinder : layout.shutter, radius: 38))
                .opacity(stage.isOpen ? 1 : 0)
                .allowsHitTesting(false)

            Color.clear
                .overlay {
                    if let picture {
                        Image(uiImage: picture.image)
                            .resizable()
                            .scaledToFill()
                            .accessibilityHidden(true)
                            .transition(.identity)
                    }
                }
                .overlay {
                    if stage == .idle, let previous {
                        PhotoPreviewButton(photo: previous, reduceMotion: reduceMotion)
                    }
                }
                .modifier(PictureFrame(rect: pictureFrame(in: layout), radius: stage == .capturing ? 38 : 18))
                .allowsHitTesting(stage == .idle && previous != nil)

            if stage.canClose {
                Button(action: close) {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(.white.opacity(0.14), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close camera")
                .position(x: layout.thumbnail.midX, y: layout.shutter.midY)
                .accessibilityAction(.escape, close)
            }
        }
        .task(id: stage) { [stage] in await perform(stage) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { close() }
        }
        .onDisappear {
            if stage.isOpen { stage = .idle }
            Task { await camera.stop() }
        }
        .alert("Camera unavailable", isPresented: Binding(
            get: { failure != nil }, set: { if !$0 { failure = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(failure ?? "")
        }
    }

    private var motion: Animation? {
        reduceMotion ? nil : .spring(duration: 0.44, bounce: 0.16)
    }

    private var picture: CapturedPhoto? {
        switch stage {
        case .landing(let photo): photo
        case .idle: previous
        default: nil
        }
    }

    private func pictureFrame(in layout: CaptureLayout) -> CGRect {
        switch stage {
        case .capturing: layout.viewfinder
        case .landing: layout.shutter
        case .idle, .starting, .live: layout.thumbnail
        }
    }

    private var shutter: some View {
        Button {
            switch stage {
            case .idle: withAnimation(motion) { stage = .starting }
            case .live: stage = .capturing
            default: break
            }
        } label: {
            Circle()
                .fill(.white)
                .padding(stage.isOpen ? 8 : 0)
                .scaleEffect(stage == .capturing && !reduceMotion ? 0.88 : 1)
                .overlay {
                    Circle().strokeBorder(.white, lineWidth: 4)
                    Image(systemName: "camera.fill")
                        .font(.system(size: 34, weight: .medium))
                        .foregroundStyle(.black)
                        .opacity(stage == .idle ? 1 : 0)
                        .scaleEffect(stage != .idle && !reduceMotion ? 0.5 : 1)
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(stage != .idle && stage != .live)
        .accessibilityLabel(stage.isOpen ? "Take photo" : "Open camera")
        .sensoryFeedback(.impact(weight: .light), trigger: stage == .capturing) { _, capturing in capturing }
    }

    private func close() {
        guard stage.canClose else { return }
        withAnimation(motion) { stage = .idle }
    }

    private func perform(_ step: CaptureStage) async {
        guard !Task.isCancelled, stage == step else { return }
        do {
            switch step {
            case .starting:
                try await camera.start()
                guard !Task.isCancelled else { return }
                stage = .live
            case .capturing:
                let data = try await camera.capture()
                let photo = try await CapturedPhoto.prepare(data)
                guard !Task.isCancelled else { return }
                withAnimation(motion, completionCriteria: .logicallyComplete) {
                    stage = .landing(photo)
                } completion: {
                    guard stage == .landing(photo) else { return }
                    withAnimation(motion) {
                        previous = photo
                        stage = .idle
                    }
                    onCapture(data)
                }
            case .idle, .landing:
                await camera.stop()
            case .live:
                break
            }
        } catch {
            guard !Task.isCancelled else { return }
            withAnimation(motion) { stage = .idle }
            failure = error.localizedDescription
        }
    }
}

@Animatable
private struct PictureFrame: ViewModifier {
    var rect: CGRect
    var radius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .frame(width: rect.width, height: rect.height)
            .clipShape(shape)
            .contentShape(shape)
            .position(x: rect.midX, y: rect.midY)
    }
}
