import AVFoundation
import CoreVideo
import Testing
@testable import Dartiqo

/// Čekání přehrávače Story na `.readyToPlay`: změna stavu se nesmí ztratit,
/// jinak video zůstane neviditelné a Story se po časovém limitu přeskočí.
@MainActor
struct StoryVideoReadinessTests {
    /// Krátké mp4 (H.264, 1 s, 64 × 64) v dočasné složce.
    private static func makeVideo() async throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "readiness-\(UUID().uuidString).mp4")
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: 64,
            AVVideoHeightKey: 64
        ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: 64,
            kCVPixelBufferHeightKey as String: 64
        ])
        writer.add(input)
        #expect(writer.startWriting())
        writer.startSession(atSourceTime: .zero)
        for frame in 0..<10 {
            while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(5)) }
            var buffer: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, try #require(adaptor.pixelBufferPool), &buffer)
            let pixels = try #require(buffer)
            CVPixelBufferLockBaseAddress(pixels, [])
            memset(CVPixelBufferGetBaseAddress(pixels), Int32(frame * 25), CVPixelBufferGetDataSize(pixels))
            CVPixelBufferUnlockBaseAddress(pixels, [])
            adaptor.append(pixels, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: 10))
        }
        input.markAsFinished()
        await writer.finishWriting()
        #expect(writer.status == .completed)
        return url
    }

    /// Čeká na výsledek, nejvýš `limit`; po limitu vrátí "timeout".
    private static func result(for item: AVPlayerItem, limit: Duration = .seconds(5)) async -> String {
        await withTaskGroup(of: String.self) { group in
            group.addTask { @MainActor in
                switch await StoryVideoReadiness.wait(for: item) {
                case true?: "ready"
                case false?: "failed"
                case nil: "cancelled"
                }
            }
            group.addTask {
                try? await Task.sleep(for: limit)
                return "timeout"
            }
            let first = await group.next() ?? "timeout"
            group.cancelAll()
            return first
        }
    }

    /// Stav se změní až po začátku čekání (jako u videa ze sítě): čekání ho musí zachytit.
    @Test func readyAfterWaitingStartedIsSeen() async throws {
        let url = try await Self.makeVideo()
        defer { try? FileManager.default.removeItem(at: url) }
        let item = AVPlayerItem(url: url)
        #expect(item.status == .unknown)
        let player = AVPlayer(playerItem: item)
        player.isMuted = true
        let outcome = await Self.result(for: item)
        #expect(item.status == .readyToPlay)
        #expect(outcome == "ready")
        player.pause()
    }

    /// Už připravená položka: hned true.
    @Test func alreadyReadyItemIsSeen() async throws {
        let url = try await Self.makeVideo()
        defer { try? FileManager.default.removeItem(at: url) }
        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        player.isMuted = true
        for _ in 0..<100 where item.status == .unknown { try await Task.sleep(for: .milliseconds(50)) }
        #expect(item.status == .readyToPlay)
        #expect(await Self.result(for: item) == "ready")
        player.pause()
    }

    /// Rozbitý soubor: false, ne čekání do limitu.
    @Test func brokenFileFails() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "broken-\(UUID().uuidString).mp4")
        try Data("tohle není video".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        #expect(await Self.result(for: item) == "failed")
        player.pause()
    }

    /// Zrušená úloha čekání skončí s nil.
    @Test func cancelledWaitReturnsNil() async throws {
        let item = AVPlayerItem(url: URL(string: "http://127.0.0.1:9/never.mp4")!)
        let waiting = Task { @MainActor in await StoryVideoReadiness.wait(for: item) }
        try await Task.sleep(for: .milliseconds(100))
        waiting.cancel()
        #expect(await waiting.value == nil)
    }

    /// Smyčka builderu: čeká se na první položku looperu a její stav (lokální video v builderu).
    @Test func looperFirstItemBecomesReady() async throws {
        let url = try await Self.makeVideo()
        defer { try? FileManager.default.removeItem(at: url) }
        let queue = AVQueuePlayer()
        queue.isMuted = true
        let looper = AVPlayerLooper(player: queue, templateItem: AVPlayerItem(url: url))
        let outcome = await KVOStream.first(within: .seconds(5), timeout: false) {
            await StoryVideoReadiness.wait(forFirstItemOf: queue)
        }
        #expect(outcome == true)
        looper.disableLooping()
        queue.pause()
    }

    /// Looper, který nikdy nic nezařadí: limit dá false místo věčného čekání.
    @Test func emptyQueueTimesOut() async {
        let queue = AVQueuePlayer()
        let outcome = await KVOStream.first(within: .milliseconds(200), timeout: false) {
            await StoryVideoReadiness.wait(forFirstItemOf: queue)
        }
        #expect(outcome == false)
    }

    /// Rozbitý soubor v looperu (karusel příspěvku): hlídání selhání to pozná.
    @Test func looperFailureIsSeen() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "broken-\(UUID().uuidString).mp4")
        try Data("tohle není video".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let queue = AVQueuePlayer()
        let looper = AVPlayerLooper(player: queue, templateItem: AVPlayerItem(url: url))
        queue.play()
        let failed = await KVOStream.first(within: .seconds(5), timeout: false) {
            await StoryVideoReadiness.failure(of: looper, queue: queue)
        }
        #expect(failed == true)
        queue.pause()
    }
}
