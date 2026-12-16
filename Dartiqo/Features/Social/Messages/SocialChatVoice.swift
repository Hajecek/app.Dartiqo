import AVFoundation
import SwiftUI

// MARK: - Nahrávání

/// Nahrávání hlasové zprávy (AAC v M4A, mono). Za nahrávání sbírá hlasitost: `level` pro živou animaci
/// tlačítka, `recent` pro běžící vlnu v liště a celý průběh pro vlnu v odeslané bublině.
@MainActor
@Observable
final class SocialVoiceRecorder {
    static let maxDuration: TimeInterval = 300
    static let minDuration: TimeInterval = 0.5
    /// Kolik sloupců má vlna v bublině.
    static let bars = 48
    /// Kolik posledních vzorků ukazuje lišta při nahrávání.
    static let recentCount = 40

    private(set) var recording = false
    private(set) var elapsed: TimeInterval = 0
    /// Vyhlazená hlasitost 0–1.
    private(set) var level: CGFloat = 0
    private(set) var recent: [CGFloat] = Array(repeating: 0, count: recentCount)
    /// Nahrávka došla na limit (5 min): pohled ji pošle.
    private(set) var reachedLimit = 0

    private var samples: [CGFloat] = []
    private var recorder: AVAudioRecorder?
    private var timer: Timer?
    private var url: URL?
    private var deactivateTask: Task<Void, Never>?

    enum Permission { case granted, undetermined, denied }

    static var permission: Permission {
        switch AVAudioApplication.shared.recordPermission {
        case .granted: .granted
        case .denied: .denied
        default: .undetermined
        }
    }

    static func requestPermission() async -> Bool {
        await AVAudioApplication.requestRecordPermission()
    }

    /// Začne nahrávat (oprávnění musí být povolené). `false`, když se mikrofon nepodařilo spustit.
    func start() -> Bool {
        guard !recording, Self.permission == .granted else { return false }
        // Mikrofon se po předchozí nahrávce nebo přehrávání někdy hned nechytí: jeden pokus navíc.
        return begin() || begin()
    }

    private func begin() -> Bool {
        deactivateTask?.cancel()
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP])
            try session.setActive(true)
        } catch {
            return false
        }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("voice-\(UUID().uuidString).m4a")
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 22_050,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: 32_000,
            AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue,
        ]
        guard let next = try? AVAudioRecorder(url: file, settings: settings) else { return false }
        next.isMeteringEnabled = true
        guard next.prepareToRecord(), next.record(forDuration: Self.maxDuration) else {
            try? FileManager.default.removeItem(at: file)
            return false
        }
        recorder = next
        url = file
        samples = []
        recent = Array(repeating: 0, count: Self.recentCount)
        elapsed = 0
        level = 0
        recording = true
        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        return true
    }

    private func tick() {
        guard let recorder else { return }
        recorder.updateMeters()
        // -50 dB a tišší je ticho; křivka zvedne běžnou řeč, ať vlna není placatá.
        let db = CGFloat(recorder.averagePower(forChannel: 0))
        let raw = pow(max(0, min(1, (db + 50) / 50)), 1.7)
        level += (raw - level) * (raw > level ? 0.55 : 0.2)
        samples.append(raw)
        recent.removeFirst()
        recent.append(level)
        elapsed = recorder.currentTime
        if !recorder.isRecording || elapsed >= Self.maxDuration - 0.05 {
            elapsed = Self.maxDuration
            reachedLimit += 1
        }
    }

    /// Ukončí nahrávání a vrátí soubor, délku a vlnu; příliš krátkou nahrávku zahodí (`nil`).
    func finish() -> (url: URL, durationMs: Int, waveform: [Int])? {
        guard recording, let recorder, let url else { return nil }
        let duration = min(recorder.currentTime > 0 ? recorder.currentTime : elapsed, Self.maxDuration)
        stopRecorder()
        guard duration >= Self.minDuration else {
            try? FileManager.default.removeItem(at: url)
            return nil
        }
        return (url, Int(duration * 1000), Self.waveform(samples))
    }

    /// Zahodí rozdělanou nahrávku.
    func cancel() {
        guard recording else { return }
        let file = url
        stopRecorder()
        if let file { try? FileManager.default.removeItem(at: file) }
    }

    private func stopRecorder() {
        timer?.invalidate()
        timer = nil
        recorder?.stop()
        recorder = nil
        url = nil
        recording = false
        level = 0
        // Zvuk se vypne až za chvíli (a jen když se mezitím nenahrává znovu): okamžité vypnutí hned
        // po zastavení nahrávání umí zablokovat další start mikrofonu.
        deactivateTask?.cancel()
        deactivateTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            // Mezitím puštěnou hlasovku nesmí umlčet.
            let player = SocialVoicePlayer.shared
            guard !Task.isCancelled, self?.recording == false, player.currentId == nil else { return }
            try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        }
    }

    /// Průběh hlasitosti zhuštěný na `bars` sloupců (maximum z úseku), nejhlasitější = 100.
    static func waveform(_ samples: [CGFloat]) -> [Int] {
        guard !samples.isEmpty else { return [] }
        let count = min(bars, samples.count)
        var out: [CGFloat] = []
        for i in 0..<count {
            let from = i * samples.count / count
            let to = max(from + 1, (i + 1) * samples.count / count)
            out.append(samples[from..<to].max() ?? 0)
        }
        let peak = max(out.max() ?? 0, 0.05)
        return out.map { Int(($0 / peak * 100).rounded()) }
    }
}

// MARK: - Přehrávání

/// Přehrávač hlasových zpráv: hraje vždy jen jedna. Pamatuje si rychlost a které příchozí hlasovky už
/// zazněly (tečka „nepřehráno“ v bublině).
@MainActor
@Observable
final class SocialVoicePlayer: NSObject, AVAudioPlayerDelegate {
    static let shared = SocialVoicePlayer()

    private(set) var currentId: String?
    private(set) var playing = false
    /// Průběh přehrávané zprávy 0–1.
    private(set) var progress: Double = 0
    private(set) var loadingId: String?
    private(set) var failedId: String?
    private(set) var rate: Float = UserDefaults.standard.object(forKey: "socialVoiceRate") as? Float ?? 1
    private(set) var played: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "socialVoicePlayed") ?? [])

    private var player: AVAudioPlayer?
    private var timer: Timer?

    func progress(for id: String) -> Double { currentId == id ? progress : 0 }
    func isPlaying(_ id: String) -> Bool { currentId == id && playing }

    /// Přehrát / pozastavit. Jiná zpráva se zastaví.
    func toggle(id: String, voice: SocialMessageVoice) {
        if currentId == id, let player {
            if playing { pause() } else { resume(player) }
            return
        }
        start(id: id, voice: voice, at: 0)
    }

    /// Posun na `fraction` (0–1). U jiné než přehrávané zprávy ji rovnou pustí odtamtud.
    func seek(id: String, voice: SocialMessageVoice, fraction: Double) {
        let fraction = max(0, min(1, fraction))
        if currentId == id, let player {
            player.currentTime = player.duration * fraction
            progress = fraction
            return
        }
        start(id: id, voice: voice, at: fraction)
    }

    /// 1× → 1,5× → 2× → 1×.
    func cycleRate() {
        rate = rate < 1.25 ? 1.5 : (rate < 1.75 ? 2 : 1)
        UserDefaults.standard.set(rate, forKey: "socialVoiceRate")
        player?.rate = rate
    }

    func stop() {
        player?.stop()
        player = nil
        stopTimer()
        playing = false
        progress = 0
        currentId = nil
        loadingId = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    private func start(id: String, voice: SocialMessageVoice, at fraction: Double) {
        stop()
        currentId = id
        progress = fraction
        failedId = nil
        loadingId = id
        Task {
            let file: URL? = voice.url.hasPrefix("file://")
                ? URL(string: voice.url)
                : await SocialMediaCache.shared.messageAudio(path: voice.url)
            // Mezitím se mohlo pustit něco jiného.
            guard currentId == id else { return }
            loadingId = nil
            guard let file, let next = try? AVAudioPlayer(contentsOf: file) else {
                failedId = id
                currentId = nil
                progress = 0
                return
            }
            do {
                try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
                try AVAudioSession.sharedInstance().setActive(true)
            } catch {}
            next.delegate = self
            next.enableRate = true
            next.rate = rate
            next.prepareToPlay()
            next.currentTime = next.duration * fraction
            player = next
            markPlayed(id)
            resume(next)
        }
    }

    private func resume(_ player: AVAudioPlayer) {
        guard player.play() else { return }
        playing = true
        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let player = self.player, player.duration > 0 else { return }
                self.progress = player.currentTime / player.duration
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func pause() {
        player?.pause()
        playing = false
        stopTimer()
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func markPlayed(_ id: String) {
        guard !played.contains(id) else { return }
        played.insert(id)
        // Jen posledních pár set, ať seznam neroste donekonečna.
        UserDefaults.standard.set(Array(played.suffix(500)), forKey: "socialVoicePlayed")
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            guard self.player === player else { return }
            self.stop()
        }
    }
}

// MARK: - Bublina

/// Hlasová zpráva v chatu: přehrát/pozastavit, vlna, po které jde prstem posouvat, čas a rychlost.
/// Příchozí nepřehraná hlasovka má u času tečku.
struct SocialChatVoiceBubble: View {
    let id: String
    let voice: SocialMessageVoice
    let mine: Bool
    /// Průběh nahrávání (jen odesílaná zpráva).
    var uploading: Double?

    @State private var scrub: Double?
    private var player: SocialVoicePlayer { .shared }

    private static let waveWidth: CGFloat = 150

    var body: some View {
        let current = player.currentId == id
        let progress = scrub ?? player.progress(for: id)
        HStack(spacing: 10) {
            playButton
            VStack(alignment: .leading, spacing: 5) {
                SocialVoiceWaveform(bars: voice.waveform, progress: progress, mine: mine, active: current && player.playing)
                    .frame(width: Self.waveWidth, height: 28)
                    .contentShape(Rectangle())
                    // Posouvat prstem jde jen u puštěné (nebo pozastavené) hlasovky; jinak tah
                    // patří zprávě (stav, odpověď) a klepnutí pustí nahrávku od toho místa.
                    .gesture(scrubGesture, isEnabled: current)
                    .simultaneousGesture(SpatialTapGesture().onEnded { tap in
                        guard !current else { return }
                        player.seek(id: id, voice: voice, fraction: tap.location.x / Self.waveWidth)
                    }, isEnabled: !current)
                    .sensoryFeedback(.selection, trigger: scrub.map { Int($0 * 24) })
                HStack(spacing: 6) {
                    Text(Self.time(current || scrub != nil ? progress * Double(voice.durationMs) : Double(voice.durationMs)))
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(mine ? .black.opacity(0.65) : .white.opacity(0.6))
                        .contentTransition(.numericText())
                    if !mine, !player.played.contains(id) {
                        Circle()
                            .fill(Theme.brand)
                            .frame(width: 6, height: 6)
                            .transition(.scale.combined(with: .opacity))
                            .accessibilityHidden(true)
                    }
                    if player.failedId == id {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(mine ? .black.opacity(0.6) : .red)
                    }
                    Spacer(minLength: 0)
                    if current {
                        rateButton
                            .transition(.scale(scale: 0.6).combined(with: .opacity))
                    }
                }
                // Pevná výška: přepínač rychlosti bublinu při přehrávání nezvětší.
                .frame(width: Self.waveWidth, height: 18)
            }
        }
        .padding(.leading, 8)
        .padding(.trailing, 14)
        .padding(.vertical, 8)
        .background(mine ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(Color(white: 0.16)),
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .animation(.snappy, value: current)
        .animation(.snappy, value: player.played.contains(id))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Hlasová zpráva, \(Self.spoken(voice.durationMs))")
        .accessibilityValue(current ? "Přehráno \(Int(progress * 100)) %" : "")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { player.toggle(id: id, voice: voice) }
        .accessibilityAction(named: "Změnit rychlost") { player.cycleRate() }
        .accessibilityAdjustableAction { direction in
            let step = 5000 / Double(max(voice.durationMs, 1))
            let now = player.progress(for: id)
            player.seek(id: id, voice: voice, fraction: direction == .increment ? now + step : now - step)
        }
    }

    private var playButton: some View {
        let playing = player.isPlaying(id)
        return Button {
            player.toggle(id: id, voice: voice)
        } label: {
            ZStack {
                Circle().fill(mine ? Color.black : Theme.brand)
                if player.loadingId == id {
                    ProgressView()
                        .tint(mine ? Theme.brand : .black)
                } else {
                    Image(systemName: playing ? "pause.fill" : "play.fill")
                        .font(.system(size: 16, weight: .black))
                        .foregroundStyle(mine ? Theme.brand : .black)
                        .offset(x: playing ? 0 : 1.5)
                        .contentTransition(.symbolEffect(.replace))
                }
                if let uploading {
                    Circle()
                        .trim(from: 0, to: max(0.03, uploading))
                        .stroke(mine ? Color.black.opacity(0.5) : Theme.brand, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .padding(-4)
                        .animation(.linear(duration: 0.2), value: uploading)
                }
            }
            .frame(width: 40, height: 40)
            .contentShape(Circle())
        }
        .buttonStyle(SocialTileStyle())
        .sensoryFeedback(.impact(weight: .light), trigger: playing)
    }

    private var rateButton: some View {
        Button {
            player.cycleRate()
        } label: {
            Text(Self.rateText(player.rate))
                .font(.system(size: 11, weight: .heavy).monospacedDigit())
                .foregroundStyle(mine ? .black : .white)
                .padding(.horizontal, 7)
                .frame(height: 18)
                .background(mine ? .black.opacity(0.12) : .white.opacity(0.14), in: Capsule())
                .contentTransition(.numericText())
                .animation(.snappy, value: player.rate)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: player.rate)
    }

    /// Klepnutí nebo tah po vlně posune přehrávání; puštěním se přehraje odtamtud.
    private var scrubGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                scrub = max(0, min(1, value.location.x / Self.waveWidth))
            }
            .onEnded { value in
                let fraction = max(0, min(1, value.location.x / Self.waveWidth))
                scrub = nil
                player.seek(id: id, voice: voice, fraction: fraction)
            }
    }

    static func time(_ ms: Double) -> String {
        let seconds = Int((ms / 1000).rounded(.down))
        return "\(seconds / 60):" + String(format: "%02d", seconds % 60)
    }

    static func spoken(_ ms: Int) -> String {
        let seconds = max(1, ms / 1000)
        return seconds < 60 ? "\(seconds) s" : "\(seconds / 60) min \(seconds % 60) s"
    }

    static func rateText(_ rate: Float) -> String {
        rate >= 1.75 ? "2×" : (rate >= 1.25 ? "1,5×" : "1×")
    }
}

/// Vlna hlasové zprávy: přehraná část plnou barvou, zbytek ztlumeně. Sloupec u přehrávací hlavy
/// za přehrávání lehce poskakuje.
struct SocialVoiceWaveform: View {
    let bars: [Int]
    let progress: Double
    let mine: Bool
    var active = false

    var body: some View {
        TimelineView(.animation(paused: !active)) { context in
            Canvas { canvas, size in
                let values = bars.isEmpty ? Array(repeating: 12, count: 40) : bars
                let count = values.count
                let gap: CGFloat = 2
                let width = max(1.5, (size.width - gap * CGFloat(count - 1)) / CGFloat(count))
                let head = progress * Double(count)
                let time = context.date.timeIntervalSinceReferenceDate
                let filled = mine ? Color.black : Theme.brand
                let empty = mine ? Color.black.opacity(0.25) : Color.white.opacity(0.28)
                for (i, value) in values.enumerated() {
                    var height = max(3, CGFloat(value) / 100 * size.height)
                    // Pár sloupců u hlavy „dýchá“ (jen při přehrávání).
                    let distance = abs(Double(i) + 0.5 - head)
                    if active, distance < 2.5 {
                        height = min(size.height, height * (1 + 0.25 * CGFloat(1 - distance / 2.5) * CGFloat(abs(sin(time * 9 + Double(i))))))
                    }
                    let x = CGFloat(i) * (width + gap)
                    let rect = CGRect(x: x, y: (size.height - height) / 2, width: width, height: height)
                    canvas.fill(Path(roundedRect: rect, cornerRadius: width / 2), with: .color(Double(i) < head ? filled : empty))
                }
            }
        }
        .animation(.linear(duration: 0.1), value: progress)
        .accessibilityHidden(true)
    }
}

// MARK: - Lišta při nahrávání

/// Místo pole zprávy při nahrávání: blikající tečka a čas, a buď „‹ Posuň pro zrušení“ (jede s prstem),
/// nebo po zamčení koš a živá vlna.
struct SocialChatRecordingBar: View {
    let recorder: SocialVoiceRecorder
    /// Posun prstu doleva (záporný).
    var dragX: CGFloat
    var locked: Bool
    var onCancel: () -> Void

    @State private var blink = false

    var body: some View {
        HStack(spacing: 10) {
            if locked {
                Button(action: onCancel) {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.red)
                        .frame(width: 36, height: 36)
                        .contentShape(Circle())
                }
                .buttonStyle(SocialTileStyle())
                .accessibilityLabel("Zahodit nahrávku")
                .transition(.scale.combined(with: .opacity))
            }
            Circle()
                .fill(.red)
                .frame(width: 9, height: 9)
                .opacity(blink ? 0.25 : 1)
                .animation(.easeInOut(duration: 0.6).repeatForever(), value: blink)
                .onAppear { blink = true }
                .accessibilityHidden(true)
            Text(Self.timer(recorder.elapsed))
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(.white)
                .fixedSize()
            if locked {
                live
                    .transition(.opacity)
            } else {
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.caption.weight(.bold))
                    Text("Posuň pro zrušení")
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                }
                .foregroundStyle(.white.opacity(0.6))
                .offset(x: dragX * 0.6)
                .opacity(Double(1 + dragX / 110))
                .phaseAnimator([0, 1]) { view, phase in
                    // Šipka jemně „táhne“ doleva, ať je jasné, co dělat.
                    view.offset(x: dragX == 0 ? CGFloat(phase) * -5 : 0)
                } animation: { _ in .easeInOut(duration: 0.8) }
                Spacer(minLength: 4)
            }
        }
        .padding(.leading, locked ? 4 : 16)
        .padding(.trailing, 12)
        .frame(minHeight: 44)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .animation(.snappy, value: locked)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Nahrávání, \(Self.timer(recorder.elapsed))")
    }

    /// Běžící vlna posledních vzorků (nejnovější vpravo).
    private var live: some View {
        Canvas { canvas, size in
            let values = recorder.recent
            let gap: CGFloat = 2
            let width: CGFloat = 2.5
            let count = min(values.count, Int((size.width + gap) / (width + gap)))
            for (i, value) in values.suffix(count).enumerated() {
                let height = max(3, value * size.height)
                let x = size.width - CGFloat(count - i) * (width + gap) + gap
                let rect = CGRect(x: x, y: (size.height - height) / 2, width: width, height: height)
                canvas.fill(Path(roundedRect: rect, cornerRadius: 1.25), with: .color(Theme.brand))
            }
        }
        .frame(height: 26)
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }

    static func timer(_ seconds: TimeInterval) -> String {
        let whole = Int(seconds)
        return "\(whole / 60):" + String(format: "%02d", whole % 60)
    }
}

/// Velký žlutý mikrofon nad tlačítkem při nahrávání: dýchá s hlasitostí, jede za prstem; nad ním zámek,
/// ke kterému se dá prstem dojet (nahrává se dál bez držení).
struct SocialChatRecordingMic: View {
    let level: CGFloat
    var drag: CGSize
    var locked: Bool

    var body: some View {
        ZStack {
            if !locked {
                lockHint
                    .offset(y: -96 + max(-40, drag.height) * 0.5)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            Circle()
                .fill(Theme.brand.opacity(0.22))
                .frame(width: 96, height: 96)
                .scaleEffect(1 + level * 0.7)
                .animation(.spring(response: 0.18, dampingFraction: 0.6), value: level)
            Circle()
                .fill(Theme.brand)
                .frame(width: 80, height: 80)
                .scaleEffect(1 + level * 0.12)
                .shadow(color: Theme.brand.opacity(0.5), radius: 16)
                .overlay {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.black)
                }
                .animation(.spring(response: 0.18, dampingFraction: 0.6), value: level)
        }
        .offset(x: drag.width, y: drag.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Zámek s šipkou nahoru; čím blíž prst, tím víc se zavírá.
    private var lockHint: some View {
        let closing = min(1, max(0, -drag.height / 80))
        return VStack(spacing: 6) {
            Image(systemName: closing > 0.7 ? "lock.fill" : "lock.open.fill")
                .font(.system(size: 15, weight: .bold))
                .contentTransition(.symbolEffect(.replace))
            Image(systemName: "chevron.up")
                .font(.system(size: 11, weight: .black))
                .opacity(1 - closing)
                .phaseAnimator([0, 1]) { view, phase in
                    view.offset(y: CGFloat(phase) * -3)
                } animation: { _ in .easeInOut(duration: 0.7) }
        }
        .foregroundStyle(.white)
        .frame(width: 40, height: 72)
        .glassEffect(.regular, in: Capsule())
        .scaleEffect(1 + closing * 0.1)
    }
}
