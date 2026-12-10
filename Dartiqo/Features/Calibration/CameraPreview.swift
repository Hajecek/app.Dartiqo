import SwiftUI
import AVFoundation
import Combine

@MainActor
final class CameraSession: NSObject, ObservableObject {
    enum Status: Equatable {
        case idle, requesting, ready, denied, unavailable
    }

    @Published private(set) var status: Status = .idle
    #if DEBUG
    /// Vykreslený terč místo kamery (simulátor s `-calibrationDemo`).
    @Published private(set) var demoImage: CGImage?
    private var demoTimer: Timer?
    private var demoPreview = CGSize.zero
    #endif
    let session = AVCaptureSession()
    private(set) var device: AVCaptureDevice?
    var onPacket: ((VisionPacket) -> Void)?

    private let relay = FrameRelay()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let audioOutput = AVCaptureAudioDataOutput()
    private let audioRelay = AudioRelay()
    private var audioAdded = false
    private let sessionQueue = DispatchQueue(label: "dartiqo.camera.session")
    private var configured = false
    private var captureAngle: CGFloat = 90
    /// Čekání na doostření, než se kamera zamkne.
    private var holding: Task<Void, Never>?

    func prepare() async {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-calibrationDemo") {
            startDemo()
            return
        }
        #endif
        // Sítě se načtou předem na pozadí, ať první snímek ani první šipka nečekají.
        Task.detached(priority: .userInitiated) {
            DartTipModel.shared.prepare()
            BoardPointModel.shared.prepare()
        }
        relay.deliver = { [weak self] packet, done in
            Task { @MainActor in
                self?.onPacket?(packet)
                done()
            }
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureIfNeeded()
            start()
        case .notDetermined:
            status = .requesting
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            if granted { configureIfNeeded(); start() } else { status = .denied }
        case .denied, .restricted:
            status = .denied
        @unknown default:
            status = .unavailable
        }
    }

    func stop() {
        #if DEBUG
        demoTimer?.invalidate()
        demoTimer = nil
        #endif
        holdExposure(false)
        let capture = session
        sessionQueue.async {
            if capture.isRunning { capture.stopRunning() }
        }
    }

    var maxZoom: Double {
        guard let device else { return 3 }
        return min(4, max(1, Double(device.maxAvailableVideoZoomFactor)))
    }

    func setZoom(_ factor: Double) {
        guard let device else { return }
        nonisolated(unsafe) let camera = device
        let value = CGFloat(min(max(1, factor), maxZoom))
        sessionQueue.async {
            guard (try? camera.lockForConfiguration()) != nil else { return }
            camera.videoZoomFactor = value
            camera.unlockForConfiguration()
        }
    }

    /// Při hlídání šipek zamkne expozici, vyvážení bílé a ostření. Jinak by se jas měnil sám od sebe.
    func holdExposure(_ hold: Bool) {
        holding?.cancel()
        holding = nil
        guard let device else { return }
        guard hold else {
            apply(hold: false, to: device)
            return
        }
        // Kamera po spuštění ještě ostří a hledá expozici. Zámek v půli by ji nechal rozostřenou nebo tmavou
        // na celý zápas, proto se počká, až je hotová (nejdéle vteřinu a půl).
        holding = Task { [weak self] in
            var waited = 0
            while waited < 15, device.isAdjustingExposure || device.isAdjustingFocus {
                try? await Task.sleep(for: .milliseconds(100))
                if Task.isCancelled { return }
                waited += 1
            }
            self?.apply(hold: true, to: device)
        }
    }

    private func apply(hold: Bool, to device: AVCaptureDevice) {
        nonisolated(unsafe) let camera = device
        sessionQueue.async {
            guard (try? camera.lockForConfiguration()) != nil else { return }
            defer { camera.unlockForConfiguration() }
            if hold {
                if camera.isExposureModeSupported(.locked) { camera.exposureMode = .locked }
                if camera.isWhiteBalanceModeSupported(.locked) { camera.whiteBalanceMode = .locked }
                if camera.isFocusModeSupported(.locked) { camera.focusMode = .locked }
            } else {
                if camera.isExposureModeSupported(.continuousAutoExposure) { camera.exposureMode = .continuousAutoExposure }
                if camera.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) { camera.whiteBalanceMode = .continuousAutoWhiteBalance }
                if camera.isFocusModeSupported(.continuousAutoFocus) { camera.focusMode = .continuousAutoFocus }
            }
        }
    }

    /// Výřez obrazu kamery (0…1) s terčem. Šipky se pak hledají v jemnější mřížce.
    func setScoringWindow(_ window: CGRect?) { relay.setWindow(window) }

    /// Uložená mapa deska → obraz kamery (0…1) při přiblížení `zoom`. Od ní se v zápase terč sleduje
    /// a podle ní zůstávají čísla polí. Jiné přiblížení kamery si zpracování snímků přepočítá samo.
    func setBoardAnchor(_ camera: [Double]?, zoom: Double = 1) { relay.setAnchor(camera, zoom: zoom) }

    /// Jeden snímek z kamery, otočený stejně jako obraz pro výpočet.
    func snapshot() async -> SnapshotBox {
        #if DEBUG
        if let demoImage { return SnapshotBox(image: demoImage) }
        #endif
        guard status == .ready else { return SnapshotBox(image: nil) }
        return await withCheckedContinuation { continuation in
            relay.requestSnapshot { box in continuation.resume(returning: box) }
        }
    }

    func notePreviewSize(_ size: CGSize) {
        #if DEBUG
        demoPreview = size
        #endif
        relay.setPreview(size)
    }

    #if DEBUG
    private func startDemo() {
        guard let frame = CalibrationDemo.frame else { status = .unavailable; return }
        demoImage = frame.image
        status = .ready
        let detection = BoardDetector.detect(frame.chroma)
        demoTimer?.invalidate()
        demoTimer = Timer.scheduledTimer(withTimeInterval: 0.15, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                let size = self.demoPreview.width > 1 ? self.demoPreview : CGSize(width: 400, height: 400)
                self.onPacket?(VisionPacket(
                    bufferWidth: Double(CalibrationDemo.width), bufferHeight: Double(CalibrationDemo.height),
                    previewWidth: Double(size.width), previewHeight: Double(size.height),
                    detection: detection, luma: [], lumaWidth: 0, lumaHeight: 0
                ))
            }
        }
    }
    #endif
    func noteMode(_ mode: VisionMode) { relay.setMode(mode) }
    /// Snímky z kamery se navíc posílají sem, ať se z nich dají vystřihnout Moments.
    func setMomentTap(_ buffer: MomentClipBuffer?) {
        relay.setTap(buffer)
        audioRelay.setTap(buffer)
    }

    /// Zvuk do Moments: mikrofon se přidá ke kameře. Sdílí zvukovou relaci aplikace, ať se nepere
    /// s hlasovým zápisem ani s komentářem. Bez povolení mikrofonu zůstanou klipy němé.
    func enableMomentAudio() async {
        guard configured, !audioAdded else { return }
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: break
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .audio) else { return }
        default: return
        }
        guard configured, !audioAdded,
              let mic = AVCaptureDevice.default(for: .audio),
              let input = try? AVCaptureDeviceInput(device: mic) else { return }
        audioAdded = true
        let audio = AVAudioSession.sharedInstance()
        if audio.category != .playAndRecord {
            try? audio.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .mixWithOthers, .allowBluetoothHFP])
        }
        try? audio.setActive(true)
        let capture = session
        let output = audioOutput
        let relay = audioRelay
        sessionQueue.async {
            capture.beginConfiguration()
            defer { capture.commitConfiguration() }
            capture.usesApplicationAudioSession = true
            capture.automaticallyConfiguresApplicationAudioSession = false
            guard capture.canAddInput(input) else { return }
            capture.addInput(input)
            output.setSampleBufferDelegate(relay, queue: relay.queue)
            if capture.canAddOutput(output) { capture.addOutput(output) } else { capture.removeInput(input) }
        }
    }
    func resetVision() { relay.reset() }

    func setCaptureRotation(_ angle: CGFloat) {
        captureAngle = angle
        applyCaptureRotation()
    }

    private func start() {
        guard configured else { status = .unavailable; return }
        let capture = session
        sessionQueue.async {
            if !capture.isRunning { capture.startRunning() }
            Task { @MainActor in
                self.status = .ready
                self.applyCaptureRotation()
            }
        }
    }

    private func configureIfNeeded() {
        guard !configured else { return }
        session.beginConfiguration()
        session.sessionPreset = .high
        defer { session.commitConfiguration() }
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            status = .unavailable
            return
        }
        try? device.lockForConfiguration()
        if device.isFocusModeSupported(.continuousAutoFocus) { device.focusMode = .continuousAutoFocus }
        if device.isExposureModeSupported(.continuousAutoExposure) { device.exposureMode = .continuousAutoExposure }
        device.unlockForConfiguration()
        session.addInput(input)
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
        videoOutput.setSampleBufferDelegate(relay, queue: relay.queue)
        guard session.canAddOutput(videoOutput) else {
            status = .unavailable
            return
        }
        session.addOutput(videoOutput)
        self.device = device
        relay.device = device
        configured = true
    }

    private func applyCaptureRotation() {
        let angle = captureAngle
        let output = videoOutput
        sessionQueue.async {
            guard let connection = output.connection(with: .video),
                  connection.isVideoRotationAngleSupported(angle) else { return }
            connection.videoRotationAngle = angle
        }
    }
}

nonisolated struct SnapshotBox: @unchecked Sendable {
    var image: CGImage?
}

/// Zvuk z mikrofonu jde jen do Moments, rozpoznávání šipek ho nepotřebuje.
nonisolated private final class AudioRelay: NSObject, AVCaptureAudioDataOutputSampleBufferDelegate, @unchecked Sendable {
    let queue = DispatchQueue(label: "dartiqo.camera.audio", qos: .userInitiated)
    private let lock = NSLock()
    private var tap: MomentClipBuffer?

    func setTap(_ buffer: MomentClipBuffer?) {
        lock.lock(); tap = buffer; lock.unlock()
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        lock.lock()
        let tap = tap
        lock.unlock()
        tap?.append(sampleBuffer)
    }
}

nonisolated private final class FrameRelay: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    let queue = DispatchQueue(label: "dartiqo.camera.frames", qos: .userInitiated)
    let analyzer = BoardFrameAnalyzer()
    /// Předá snímek obrazovce. `done` zavolá, až ho obrazovka zpracuje: do té doby se další snímek nebere,
    /// takže se snímky nehromadí, ani když zpracování nestíhá.
    var deliver: ((VisionPacket, @escaping @Sendable () -> Void) -> Void)?
    private let lock = NSLock()
    private var preview = CGSize.zero
    private var mode = VisionMode.calibrate
    private var window: CGRect?
    private var anchor: [Double]?
    private var anchorZoom = 1.0
    private var anchorVersion = 0
    /// Kamera, ze které jdou snímky. Z ní se čte skutečné přiblížení každého snímku.
    nonisolated(unsafe) weak var device: AVCaptureDevice?
    private var snapshotWaiters: [(SnapshotBox) -> Void] = []
    private var tap: MomentClipBuffer?
    private var busy = false
    private var last = CFAbsoluteTime(0)

    /// Nejkratší odstup zpracovaných snímků. Při hlídání šipek se bere každý snímek kamery (30 za vteřinu):
    /// čím víc jich je, tím dřív je vidět, že šipka dopadla a drží, a tím přesněji se pozná, kdy se letka dohoupala.
    /// Když zpracování nestíhá, snímky se samy vynechávají (`busy`).
    static func gap(for mode: VisionMode) -> CFAbsoluteTime { mode == .score ? 0.03 : 0.12 }

    func setWindow(_ window: CGRect?) {
        lock.lock(); self.window = window; lock.unlock()
    }

    func setAnchor(_ matrix: [Double]?, zoom: Double) {
        lock.lock(); anchor = matrix; anchorZoom = zoom; anchorVersion += 1; lock.unlock()
    }

    func requestSnapshot(_ completion: @escaping (SnapshotBox) -> Void) {
        lock.lock(); snapshotWaiters.append(completion); lock.unlock()
    }

    func setPreview(_ size: CGSize) {
        lock.lock(); preview = size; lock.unlock()
    }

    func setMode(_ mode: VisionMode) {
        lock.lock(); self.mode = mode; lock.unlock()
    }

    func setTap(_ buffer: MomentClipBuffer?) {
        lock.lock(); tap = buffer; lock.unlock()
    }

    func reset() { analyzer.reset() }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        lock.lock()
        let waiters = snapshotWaiters
        snapshotWaiters = []
        let tap = tap
        lock.unlock()
        tap?.append(sampleBuffer)
        if !waiters.isEmpty {
            let box = SnapshotBox(image: CMSampleBufferGetImageBuffer(sampleBuffer).flatMap(FrameSnapshot.image))
            for waiter in waiters { waiter(box) }
        }
        let now = CFAbsoluteTimeGetCurrent()
        lock.lock()
        if busy || now - last < Self.gap(for: mode) { lock.unlock(); return }
        busy = true
        last = now
        let preview = preview
        let mode = mode
        let window = window
        let anchor = anchor
        let anchorZoom = anchorZoom
        let anchorVersion = anchorVersion
        lock.unlock()
        guard preview.width > 1, let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            lock.lock(); busy = false; lock.unlock(); return
        }
        analyzer.useAnchor(anchor, zoom: anchorZoom, version: anchorVersion)
        let zoom = device.map { Double($0.videoZoomFactor) } ?? 1
        // Čas, kdy kamera snímek pořídila: podle něj se měří, jak dlouho šipka drží na místě.
        let stamp = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sampleBuffer))
        let packet = analyzer.makePacket(
            buffer, preview: preview, mode: mode, window: window, zoom: zoom, time: stamp.isFinite ? stamp : now
        )
        guard let deliver else {
            lock.lock(); busy = false; lock.unlock(); return
        }
        deliver(packet) { [weak self] in
            guard let self else { return }
            self.lock.lock(); self.busy = false; self.lock.unlock()
        }
    }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    var device: AVCaptureDevice?
    var onLayout: (CGSize) -> Void
    var onCaptureAngle: (CGFloat) -> Void

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        view.onLayout = onLayout
        view.onCaptureAngle = onCaptureAngle
        view.attach(session: session, device: device)
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.onLayout = onLayout
        uiView.onCaptureAngle = onCaptureAngle
        uiView.attach(session: session, device: device)
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var videoPreviewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
        var onLayout: ((CGSize) -> Void)?
        var onCaptureAngle: ((CGFloat) -> Void)?
        private var coordinator: AVCaptureDevice.RotationCoordinator?
        private var observations: [NSKeyValueObservation] = []
        private weak var attachedDevice: AVCaptureDevice?

        func attach(session: AVCaptureSession, device: AVCaptureDevice?) {
            if videoPreviewLayer.session !== session { videoPreviewLayer.session = session }
            guard let device, attachedDevice !== device else { return }
            attachedDevice = device
            let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: videoPreviewLayer)
            self.coordinator = coordinator
            observations = [
                coordinator.observe(\.videoRotationAngleForHorizonLevelPreview, options: [.initial, .new]) { [weak self] coordinator, _ in
                    let angle = coordinator.videoRotationAngleForHorizonLevelPreview
                    DispatchQueue.main.async { self?.applyPreview(angle) }
                },
                coordinator.observe(\.videoRotationAngleForHorizonLevelCapture, options: [.initial, .new]) { [weak self] coordinator, _ in
                    let angle = coordinator.videoRotationAngleForHorizonLevelCapture
                    DispatchQueue.main.async { self?.onCaptureAngle?(angle) }
                }
            ]
            applyPreview(coordinator.videoRotationAngleForHorizonLevelPreview)
            onCaptureAngle?(coordinator.videoRotationAngleForHorizonLevelCapture)
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            onLayout?(bounds.size)
            if let coordinator { applyPreview(coordinator.videoRotationAngleForHorizonLevelPreview) }
        }

        private func applyPreview(_ angle: CGFloat) {
            guard let connection = videoPreviewLayer.connection, connection.isVideoRotationAngleSupported(angle) else { return }
            connection.videoRotationAngle = angle
        }
    }
}
