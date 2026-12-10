import SwiftUI
@preconcurrency import AVFoundation
import PhotosUI

/// Selfie reakce: po podržení srdíčka se objeví kulatý náhled přední kamery a spoušť.
/// Fotka se uloží jako reakce u příspěvku. Bez kamery (simulátor) jde vybrat fotku z galerie.
struct SocialReactionCamera: View {
    var onCapture: (Data) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var camera = SocialSelfieCamera()
    @State private var shot: UIImage?
    @State private var flash = false
    @State private var appeared = false
    @State private var libraryItem: PhotosPickerItem?

    var body: some View {
        ZStack {
            Color.black.opacity(0.92).ignoresSafeArea()
            Circle()
                .fill(Theme.brand.opacity(0.18))
                .frame(width: 420, height: 420)
                .blur(radius: 120)

            VStack(spacing: 28) {
                Text(shot == nil ? "Reaguj selfie" : "Poslat jako reakci?")
                    .font(.system(size: 24, weight: .black).width(.expanded))
                    .kerning(-0.6)
                    .foregroundStyle(.white)
                lens
                controls
            }
            .scaleEffect(appeared ? 1 : 0.85)
            .opacity(appeared ? 1 : 0)

            VStack {
                HStack {
                    Button("Zavřít", systemImage: "xmark") { dismiss() }
                        .labelStyle(.iconOnly)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .glassEffect(.regular.interactive(), in: .circle)
                    Spacer()
                }
                Spacer()
            }
            .padding(20)

            Color.white.opacity(flash ? 0.85 : 0).ignoresSafeArea().allowsHitTesting(false)
        }
        .preferredColorScheme(.dark)
        .task { await camera.start() }
        .onAppear { withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { appeared = true } }
        .onDisappear { camera.stop() }
        .onChange(of: libraryItem) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    withAnimation(.snappy) { shot = image }
                }
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: shot != nil)
    }

    /// Kulatý náhled kamery, po vyfocení zamrzne na fotce.
    private var lens: some View {
        ZStack {
            if let shot {
                Image(uiImage: shot)
                    .resizable()
                    .scaledToFill()
                    .transition(.opacity)
            } else if camera.available {
                SocialCameraPreview(session: camera.session)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: camera.denied ? "video.slash.fill" : "camera.fill")
                        .font(.system(size: 34, weight: .semibold))
                    Text(camera.denied ? "Povol kameru v Nastavení" : "Kamera tu není k dispozici")
                        .font(.system(size: 14, weight: .semibold))
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(.white.opacity(0.6))
                .padding(30)
            }
        }
        .frame(width: 280, height: 280)
        .background(Color(white: 0.1))
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Theme.brand, lineWidth: 4))
        .shadow(color: Theme.brand.opacity(0.35), radius: 30)
    }

    @ViewBuilder
    private var controls: some View {
        if let shot {
            HStack(spacing: 16) {
                Button {
                    withAnimation(.snappy) { self.shot = nil }
                } label: {
                    Label("Znovu", systemImage: "arrow.counterclockwise")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 22)
                        .frame(height: 52)
                        .glassEffect(.regular.interactive(), in: .capsule)
                }
                Button {
                    if let data = Self.jpeg(shot) {
                        onCapture(data)
                        dismiss()
                    }
                } label: {
                    Label("Poslat", systemImage: "heart.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 26)
                        .frame(height: 52)
                        .background(Theme.brand, in: Capsule())
                }
            }
            .buttonStyle(SocialTileStyle())
        } else {
            HStack(spacing: 34) {
                PhotosPicker(selection: $libraryItem, matching: .images) {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 50, height: 50)
                        .glassEffect(.regular.interactive(), in: .circle)
                }
                .accessibilityLabel("Vybrat fotku z galerie")
                Button {
                    Task { await capture() }
                } label: {
                    ZStack {
                        Circle().strokeBorder(.white, lineWidth: 5).frame(width: 84, height: 84)
                        Circle().fill(Theme.brand).frame(width: 66, height: 66)
                    }
                }
                .buttonStyle(SocialTileStyle())
                .disabled(!camera.available)
                .opacity(camera.available ? 1 : 0.35)
                .accessibilityLabel("Vyfotit")
                Color.clear.frame(width: 50, height: 50)
            }
        }
    }

    private func capture() async {
        withAnimation(.easeOut(duration: 0.08)) { flash = true }
        let image = await camera.capture()
        withAnimation(.easeIn(duration: 0.3)) { flash = false }
        if let image {
            withAnimation(.snappy) { shot = image }
        }
    }

    /// Čtverec ze středu, 720 px, JPEG. Server si ho ještě zmenší.
    static func jpeg(_ image: UIImage) -> Data? {
        let side = min(image.size.width, image.size.height)
        let target = CGSize(width: 720, height: 720)
        let scale = target.width / side
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let square = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            image.draw(in: CGRect(x: (target.width - size.width) / 2, y: (target.height - size.height) / 2, width: size.width, height: size.height))
        }
        return square.jpegData(compressionQuality: 0.85)
    }
}

/// Přední kamera pro selfie reakce.
@MainActor
@Observable
final class SocialSelfieCamera: NSObject {
    let session = AVCaptureSession()
    private(set) var available = false
    private(set) var denied = false
    private let output = AVCapturePhotoOutput()
    private var continuation: CheckedContinuation<UIImage?, Never>?
    private let queue = DispatchQueue(label: "dartiqo.social.camera")

    func start() async {
        var granted = AVCaptureDevice.authorizationStatus(for: .video) == .authorized
        if AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
            granted = await AVCaptureDevice.requestAccess(for: .video)
        }
        guard granted else { denied = AVCaptureDevice.authorizationStatus(for: .video) == .denied; return }
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
              let input = try? AVCaptureDeviceInput(device: device) else { return }
        session.beginConfiguration()
        session.sessionPreset = .photo
        if session.canAddInput(input) { session.addInput(input) }
        if session.canAddOutput(output) { session.addOutput(output) }
        session.commitConfiguration()
        let session = self.session
        queue.async { session.startRunning() }
        available = true
    }

    func stop() {
        let session = self.session
        queue.async { if session.isRunning { session.stopRunning() } }
    }

    func capture() async -> UIImage? {
        guard available else { return nil }
        return await withCheckedContinuation { continuation in
            self.continuation = continuation
            let settings = AVCapturePhotoSettings()
            if let connection = output.connection(with: .video), connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = true
            }
            output.capturePhoto(with: settings, delegate: self)
        }
    }
}

extension SocialSelfieCamera: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let image = photo.fileDataRepresentation().flatMap(UIImage.init(data:))
        Task { @MainActor in
            self.continuation?.resume(returning: image)
            self.continuation = nil
        }
    }
}

/// Náhled AVCaptureSession pro SwiftUI.
struct SocialCameraPreview: UIViewRepresentable {
    var session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
