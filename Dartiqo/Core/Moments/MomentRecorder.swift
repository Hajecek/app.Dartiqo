import Foundation
import AVFoundation
import UIKit

/// Úsek videa z kamery na disku. Čas je hodinami kamery (časové značky snímků).
nonisolated struct MomentSegment: Sendable {
    var url: URL
    var start: CMTime
    var end: CMTime
}

/// Průběžně zapisuje obraz z kamery do krátkých úseků a drží jen posledních pár desítek vteřin.
/// Když přijde Moment, počká ještě chvíli po něm a vrátí úseky, které pokrývají čas před ním i po něm.
nonisolated final class MomentClipBuffer: @unchecked Sendable {
    typealias Delivery = @Sendable (_ segments: [MomentSegment], _ start: CMTime, _ end: CMTime, _ focus: CMTime) -> Void

    private struct Request {
        var id: UUID
        var start: CMTime
        var end: CMTime
        var focus: CMTime
        var done: Delivery
    }

    static let segmentLength = 3.0
    static let keepSeconds = 30.0
    static let longestClip = 16.0

    private let queue = DispatchQueue(label: "dartiqo.moments.writer", qos: .utility)
    let folder: URL
    private var writer: AVAssetWriter?
    private var input: AVAssetWriterInput?
    private var currentURL: URL?
    private var currentStart = CMTime.invalid
    private var lastPTS = CMTime.invalid
    private var finished: [MomentSegment] = []
    private var finishing = 0
    private var requests: [Request] = []
    private var ready: [Request] = []
    private var stopped = false

    init(folder: URL) {
        self.folder = folder
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    /// Volá se z fronty kamery pro každý snímek.
    func append(_ sample: CMSampleBuffer) {
        queue.async { self.write(sample) }
    }

    /// Moment právě teď: klip začne `before` vteřin před ním a skončí `after` vteřin po něm.
    func request(id: UUID, before: Double, after: Double, done: @escaping Delivery) {
        queue.async {
            guard !self.stopped, self.lastPTS.isValid else {
                done([], .invalid, .invalid, .invalid)
                return
            }
            let now = self.lastPTS
            self.requests.append(Request(
                id: id,
                start: now - CMTime(seconds: before, preferredTimescale: 600),
                end: now + CMTime(seconds: after, preferredTimescale: 600),
                focus: now,
                done: done
            ))
        }
    }

    /// Další událost během čekání na konec klipu: klip se prodlouží, ale nejvýš na `longestClip`.
    func extend(id: UUID, after: Double) {
        queue.async {
            guard let index = self.requests.firstIndex(where: { $0.id == id }), self.lastPTS.isValid else { return }
            let wanted = self.lastPTS + CMTime(seconds: after, preferredTimescale: 600)
            let cap = self.requests[index].start + CMTime(seconds: Self.longestClip, preferredTimescale: 600)
            self.requests[index].end = CMTimeMinimum(max(wanted, self.requests[index].end), cap)
        }
    }

    /// Kamera končí: rozpracované Moments dostanou, co je nahrané.
    func stop() {
        queue.async {
            guard !self.stopped else { return }
            self.stopped = true
            self.ready.append(contentsOf: self.requests)
            self.requests = []
            if self.writer != nil { self.finishSegment() }
            self.flushReady()
        }
    }

    // MARK: - Zápis

    private func write(_ sample: CMSampleBuffer) {
        guard !stopped else { return }
        let pts = CMSampleBufferGetPresentationTimeStamp(sample)
        guard pts.isValid, !lastPTS.isValid || pts > lastPTS else { return }
        if writer != nil, (pts - currentStart).seconds >= Self.segmentLength {
            finishSegment()
        }
        if writer == nil { startSegment(sample, at: pts) }
        if let input, input.isReadyForMoreMediaData {
            input.append(sample)
        }
        lastPTS = pts
        checkRequests()
    }

    private func startSegment(_ sample: CMSampleBuffer, at pts: CMTime) {
        guard let image = CMSampleBufferGetImageBuffer(sample) else { return }
        let width = Double(CVPixelBufferGetWidth(image))
        let height = Double(CVPixelBufferGetHeight(image))
        let scale = min(1, 1280 / max(width, height))
        func even(_ value: Double) -> Int { max(2, Int((value * scale / 2).rounded()) * 2) }
        let url = folder.appendingPathComponent("\(UUID().uuidString).mp4")
        guard let writer = try? AVAssetWriter(outputURL: url, fileType: .mp4) else { return }
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: even(width),
            AVVideoHeightKey: even(height),
            AVVideoScalingModeKey: AVVideoScalingModeResizeAspectFill,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 4_000_000,
                AVVideoMaxKeyFrameIntervalKey: 30,
            ],
        ])
        input.expectsMediaDataInRealTime = true
        guard writer.canAdd(input) else { return }
        writer.add(input)
        guard writer.startWriting() else { return }
        writer.startSession(atSourceTime: pts)
        self.writer = writer
        self.input = input
        currentURL = url
        currentStart = pts
    }

    private func finishSegment() {
        guard let writer, let input, let url = currentURL else { return }
        let segment = MomentSegment(url: url, start: currentStart, end: lastPTS.isValid ? lastPTS : currentStart)
        self.writer = nil
        self.input = nil
        currentURL = nil
        currentStart = .invalid
        guard writer.status == .writing else {
            writer.cancelWriting()
            try? FileManager.default.removeItem(at: url)
            return
        }
        input.markAsFinished()
        finishing += 1
        writer.finishWriting { [self] in
            queue.async {
                self.finishing -= 1
                if writer.status == .completed, segment.end > segment.start {
                    self.finished.append(segment)
                } else {
                    try? FileManager.default.removeItem(at: url)
                }
                self.prune()
                self.flushReady()
            }
        }
    }

    private func checkRequests() {
        guard !requests.isEmpty else { return }
        let due = requests.filter { lastPTS >= $0.end }
        guard !due.isEmpty else { return }
        requests.removeAll { lastPTS >= $0.end }
        ready.append(contentsOf: due)
        // Rozepsaný úsek se uzavře, ať je v klipu i poslední vteřina.
        if writer != nil { finishSegment() }
        flushReady()
    }

    private func flushReady() {
        guard finishing == 0, !ready.isEmpty else { return }
        let deliver = ready
        ready = []
        for request in deliver {
            let segments = finished.filter { $0.end > request.start && $0.start < request.end }
            request.done(segments, request.start, request.end, request.focus)
        }
    }

    private func prune() {
        guard lastPTS.isValid else { return }
        let horizon = lastPTS - CMTime(seconds: Self.keepSeconds, preferredTimescale: 600)
        let needed = (requests + ready).map(\.start).min()
        finished.removeAll { segment in
            guard segment.end < horizon, needed.map({ segment.end < $0 }) ?? true else { return false }
            try? FileManager.default.removeItem(at: segment.url)
            return true
        }
    }
}

/// Složí úseky do jednoho videa a vytáhne z něj náhled.
nonisolated enum MomentExporter {
    struct Result: Sendable {
        var duration: Double
    }

    static func export(
        _ segments: [MomentSegment], start: CMTime, end: CMTime, focus: CMTime,
        video: URL, thumbnail: URL
    ) async throws -> Result {
        let composition = AVMutableComposition()
        guard let track = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else {
            throw CocoaError(.fileWriteUnknown)
        }
        var cursor = CMTime.zero
        var focusAt = CMTime.zero
        for segment in segments.sorted(by: { $0.start < $1.start }) {
            let asset = AVURLAsset(url: segment.url)
            guard let source = try await asset.loadTracks(withMediaType: .video).first else { continue }
            let range = try await source.load(.timeRange)
            let lower = max(start, segment.start) - segment.start
            let upper = CMTimeMinimum(min(end, segment.end) - segment.start, range.duration)
            guard upper > lower else { continue }
            if cursor == .zero { track.preferredTransform = try await source.load(.preferredTransform) }
            try track.insertTimeRange(
                CMTimeRange(start: range.start + lower, end: range.start + upper), of: source, at: cursor
            )
            if focus >= segment.start + lower, focus <= segment.start + upper {
                focusAt = cursor + (focus - segment.start - lower)
            }
            cursor = cursor + (upper - lower)
        }
        guard cursor.seconds > 0.3 else { throw CocoaError(.fileWriteUnknown) }
        guard let session = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else {
            throw CocoaError(.fileWriteUnknown)
        }
        try? FileManager.default.removeItem(at: video)
        try await session.export(to: video, as: .mp4)

        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: video))
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 640, height: 640)
        generator.requestedTimeToleranceBefore = CMTime(seconds: 0.5, preferredTimescale: 600)
        generator.requestedTimeToleranceAfter = CMTime(seconds: 0.5, preferredTimescale: 600)
        if let (image, _) = try? await generator.image(at: CMTimeMinimum(focusAt, cursor)),
           let data = UIImage(cgImage: image).jpegData(compressionQuality: 0.8) {
            try? data.write(to: thumbnail, options: .atomic)
        }
        return Result(duration: cursor.seconds)
    }
}

/// Údaje o zápase, které patří k Momentu.
struct MomentContext {
    var matchID: UUID
    var matchTitle: String
    var matchStartedAt: Date
    var score: String
    var facts: MomentVisitFacts
}

/// Řídí nahrávání Moments v zápase přes kameru: drží zapisovač, hlídá limity a ukládá hotové klipy.
@MainActor
final class MomentRecorder {
    static let shared = MomentRecorder()

    private static let before = 7.0
    private static let randomPerMatch = 3

    private(set) var buffer: MomentClipBuffer?
    private var open: (id: UUID, decision: MomentDecision, context: MomentContext)?
    private var started: [UUID: Int] = [:]
    private var randomStarted: [UUID: Int] = [:]

    private nonisolated static var scratch: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("MomentSegments", isDirectory: true)
    }

    /// Kamera v zápase začala běžet. Vrátí zapisovač, kterému má kamera posílat snímky.
    func begin() -> MomentClipBuffer? {
        guard MomentStore.isEnabled else { return nil }
        if let buffer { return buffer }
        // Úseky z minula už nikdo nepotřebuje.
        if let old = try? FileManager.default.contentsOfDirectory(at: Self.scratch, includingPropertiesForKeys: nil) {
            for folder in old { try? FileManager.default.removeItem(at: folder) }
        }
        let buffer = MomentClipBuffer(folder: Self.scratch.appendingPathComponent(UUID().uuidString, isDirectory: true))
        self.buffer = buffer
        return buffer
    }

    func end() {
        buffer?.stop()
        buffer = nil
    }

    /// Kolo z kamery skončilo. Když je to Moment, uloží se klip kolem něj.
    func note(_ context: MomentContext) {
        guard let buffer else { return }
        let match = context.matchID
        let limitHit = (started[match] ?? 0) >= MomentTrigger.perMatchLimit
        let randomLeft = (randomStarted[match] ?? 0) < Self.randomPerMatch
        guard let decision = MomentTrigger.decide(context.facts, roll: randomLeft ? Double.random(in: 0..<1) : 1) else { return }

        let after = decision.kind == .matchWin || decision.kind == .legWin ? 3.5 : 2.5
        // Klip na předchozí událost se ještě dotáčí: tahle se do něj přidá.
        if let current = open {
            if decision.kind.rank > current.decision.kind.rank {
                open = (current.id, decision, context)
            }
            buffer.extend(id: current.id, after: after)
            return
        }
        guard !limitHit else { return }
        started[match, default: 0] += 1
        if decision.kind == .random { randomStarted[match, default: 0] += 1 }
        let id = UUID()
        open = (id, decision, context)
        buffer.request(id: id, before: Self.before, after: after) { segments, start, end, focus in
            Task { @MainActor in
                MomentRecorder.shared.finish(id: id, segments: segments, start: start, end: end, focus: focus)
            }
        }
    }

    private func finish(id: UUID, segments: [MomentSegment], start: CMTime, end: CMTime, focus: CMTime) {
        guard let current = open, current.id == id else { return }
        open = nil
        guard !segments.isEmpty else { return }
        let decision = current.decision
        let context = current.context
        let name = "\(id.uuidString).mp4"
        let thumb = "\(id.uuidString).jpg"
        let video = MomentStore.folder.appendingPathComponent(name)
        let thumbnail = MomentStore.folder.appendingPathComponent(thumb)
        Task.detached(priority: .utility) {
            guard let result = try? await MomentExporter.export(
                segments, start: start, end: end, focus: focus, video: video, thumbnail: thumbnail
            ) else { return }
            let hasThumb = FileManager.default.fileExists(atPath: thumbnail.path)
            await MainActor.run {
                let facts = context.facts
                MomentStore.shared.add(Moment(
                    id: id,
                    kind: decision.kind,
                    comment: decision.comment,
                    matchID: context.matchID,
                    matchTitle: context.matchTitle,
                    matchStartedAt: context.matchStartedAt,
                    playerName: facts.playerName,
                    leg: facts.leg,
                    set: facts.set,
                    visitInLeg: facts.visitInLeg,
                    credited: facts.credited,
                    remaining: facts.remaining,
                    darts: facts.darts,
                    score: context.score,
                    duration: result.duration,
                    videoFile: name,
                    thumbnailFile: hasThumb ? thumb : nil
                ))
            }
        }
    }
}
