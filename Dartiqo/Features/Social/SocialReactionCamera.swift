import SwiftUI
@preconcurrency import AVFoundation

/// Selfie reakce: po podržení srdíčka se objeví zabarvená obrazovka se čtvercovým výřezem,
/// ve kterém je přední kamera. Vyfotíš se spouští dole a fotku pošleš jako reakci.
/// Co je ve výřezu, to se pošle (čtverec ze středu fotky).
struct SocialReactionCamera: View {
    var onCapture: (Data) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var camera = SocialSelfieCamera()
    @State private var shot: UIImage?
    @State private var flash = false
    @State private var appeared = false
    @State private var glow = false

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width - 76, 400)
            ZStack {
                VStack(spacing: 0) {
                    topBar
                    Spacer(minLength: 16)
                    VStack(spacing: 6) {
                        Text(shot == nil ? "Reaguj selfie" : "Poslat jako reakci?")
                            .font(.system(size: 26, weight: .black).width(.expanded))
                            .kerning(-0.6)
                            .contentTransition(.opacity)
                        Text(shot == nil ? "Vejdi se do čtverce a zmáčkni spoušť." : "Uvidí ji všichni u příspěvku.")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 22)
                    frame(side: side)
                        .scaleEffect(appeared || reduceMotion ? 1 : 0.9)
                    Spacer(minLength: 16)
                    controls
                        .padding(.bottom, 24)
                }
                .opacity(appeared ? 1 : 0)

                Color.white.opacity(flash ? 0.9 : 0).ignoresSafeArea().allowsHitTesting(false)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        // Pozadí nesmí ovlivnit rozvržení (kruh záře je širší než obrazovka).
        .background { backdrop }
        .preferredColorScheme(.dark)
        .statusBarHidden()
        .task { await camera.start() }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) { appeared = true }
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { glow = true }
        }
        .onDisappear { camera.stop() }
        .sensoryFeedback(.impact(weight: .medium), trigger: shot != nil)
    }

    /// Zabarvené pozadí: žlutá záře shora, dole tma.
    private var backdrop: some View {
        ZStack {
            Color.black
            LinearGradient(colors: [Theme.brand.opacity(0.55), Theme.brand.opacity(0.12), .black], startPoint: .top, endPoint: .bottom)
            Circle()
                .fill(Theme.brand.opacity(glow ? 0.32 : 0.18))
                .frame(width: 520, height: 520)
                .blur(radius: 130)
                .frame(width: 0, height: 0)
            // Jemné tečky, ať pozadí není plochá barva.
            Canvas { context, size in
                let step: CGFloat = 22
                for x in stride(from: step / 2, to: size.width, by: step) {
                    for y in stride(from: step / 2, to: size.height, by: step) {
                        context.fill(Path(ellipseIn: CGRect(x: x - 0.8, y: y - 0.8, width: 1.6, height: 1.6)), with: .color(.white.opacity(0.07)))
                    }
                }
            }
        }
        .ignoresSafeArea()
    }

    private var topBar: some View {
        HStack {
            Button("Zavřít", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .glassEffect(.regular.interactive(), in: .circle)
            Spacer()
            Label("Přední kamera", systemImage: "person.crop.square")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.black)
                .padding(.horizontal, 10)
                .frame(height: 28)
                .background(Theme.brand, in: Capsule())
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    /// Čtvercový výřez s kamerou nebo vyfocenou fotkou a žlutými rohy.
    private func frame(side: CGFloat) -> some View {
        ZStack {
            Color(white: 0.08)
            if let shot {
                Image(uiImage: shot)
                    .resizable()
                    .scaledToFill()
                    .transition(.opacity)
            } else if camera.available {
                SocialCameraPreview(session: camera.session)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: camera.denied ? "video.slash.fill" : "camera.fill")
                        .font(.system(size: 38, weight: .semibold))
                    Text(camera.denied ? "Povol kameru v Nastavení" : "Kamera tu není k dispozici")
                        .font(.system(size: 15, weight: .semibold))
                }
                .foregroundStyle(.white.opacity(0.55))
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .strokeBorder(.white.opacity(0.18), lineWidth: 1)
        }
        .overlay { corners(side: side) }
        .shadow(color: Theme.brand.opacity(glow ? 0.45 : 0.25), radius: 40)
        .animation(.snappy, value: shot != nil)
    }

    /// Žluté rohy hledáčku kolem výřezu.
    private func corners(side: CGFloat) -> some View {
        let length: CGFloat = 34
        let inset: CGFloat = -8
        return ZStack {
            ForEach(0..<4, id: \.self) { index in
                Path { path in
                    path.move(to: CGPoint(x: 0, y: length))
                    path.addLine(to: CGPoint(x: 0, y: 10))
                    path.addQuadCurve(to: CGPoint(x: 10, y: 0), control: .zero)
                    path.addLine(to: CGPoint(x: length, y: 0))
                }
                .stroke(Theme.brand, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                .frame(width: length, height: length)
                .rotationEffect(.degrees(Double(index) * 90))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: [.topLeading, .topTrailing, .bottomTrailing, .bottomLeading][index])
            }
        }
        .padding(inset)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private var controls: some View {
        if let shot {
            HStack(spacing: 14) {
                Button {
                    withAnimation(.snappy) { self.shot = nil }
                } label: {
                    Label("Znovu", systemImage: "arrow.counterclockwise")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .glassEffect(.regular.interactive(), in: .capsule)
                }
                Button {
                    if let data = Self.jpeg(shot) {
                        onCapture(data)
                        dismiss()
                    }
                } label: {
                    Label("Poslat", systemImage: "paperplane.fill")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(Theme.brand, in: Capsule())
                        .shadow(color: Theme.brand.opacity(0.4), radius: 14, y: 4)
                }
            }
            .buttonStyle(SocialTileStyle())
            .padding(.horizontal, 24)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else {
            Button {
                Task { await capture() }
            } label: {
                ZStack {
                    Circle().strokeBorder(.white, lineWidth: 5).frame(width: 88, height: 88)
                    Circle().fill(Theme.brand).frame(width: 70, height: 70)
                    Image(systemName: "camera.fill")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.black)
                }
            }
            .buttonStyle(SocialTileStyle())
            .disabled(!camera.available)
            .opacity(camera.available ? 1 : 0.35)
            .accessibilityLabel("Vyfotit")
            .transition(.scale.combined(with: .opacity))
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

    /// Čtverec ze středu, 720 px, JPEG. Výřez na obrazovce ukazuje stejný střed fotky.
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
