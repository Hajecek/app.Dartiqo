import AVFoundation
import XCTest
@testable import Dartiqo

/// Zapisovač Moments s umělým obrazem a zvukem: klip musí mít obě stopy a správnou délku.
final class MomentClipBufferTests: XCTestCase {
    private func videoSample(at time: CMTime) throws -> CMSampleBuffer {
        var pixel: CVPixelBuffer?
        CVPixelBufferCreate(nil, 64, 112, kCVPixelFormatType_32BGRA, nil, &pixel)
        let buffer = try XCTUnwrap(pixel)
        var format: CMVideoFormatDescription?
        CMVideoFormatDescriptionCreateForImageBuffer(allocator: nil, imageBuffer: buffer, formatDescriptionOut: &format)
        var timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 30), presentationTimeStamp: time, decodeTimeStamp: .invalid)
        var sample: CMSampleBuffer?
        CMSampleBufferCreateReadyWithImageBuffer(
            allocator: nil, imageBuffer: buffer, formatDescription: try XCTUnwrap(format), sampleTiming: &timing, sampleBufferOut: &sample
        )
        return try XCTUnwrap(sample)
    }

    private func audioSample(at time: CMTime, frames: Int) throws -> CMSampleBuffer {
        var stream = AudioStreamBasicDescription(
            mSampleRate: 44_100, mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked,
            mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2, mChannelsPerFrame: 1, mBitsPerChannel: 16, mReserved: 0
        )
        var format: CMAudioFormatDescription?
        CMAudioFormatDescriptionCreate(allocator: nil, asbd: &stream, layoutSize: 0, layout: nil, magicCookieSize: 0,
                                       magicCookie: nil, extensions: nil, formatDescriptionOut: &format)
        let bytes = frames * 2
        var block: CMBlockBuffer?
        CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: bytes, blockAllocator: nil,
                                           customBlockSource: nil, offsetToData: 0, dataLength: bytes, flags: 0, blockBufferOut: &block)
        let data = try XCTUnwrap(block)
        CMBlockBufferFillDataBytes(with: 0, blockBuffer: data, offsetIntoDestination: 0, dataLength: bytes)
        var sample: CMSampleBuffer?
        CMAudioSampleBufferCreateReadyWithPacketDescriptions(
            allocator: nil, dataBuffer: data, formatDescription: try XCTUnwrap(format), sampleCount: frames,
            presentationTimeStamp: time, packetDescriptions: nil, sampleBufferOut: &sample
        )
        return try XCTUnwrap(sample)
    }

    func testClipAroundAMomentHasPictureAndSound() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let buffer = MomentClipBuffer(folder: folder.appendingPathComponent("segments"))
        let base = CMTime(seconds: 1000, preferredTimescale: 600)
        let audioChunk = 1024
        var audioAt = 0
        final class Box: @unchecked Sendable { var value: ([MomentSegment], CMTime, CMTime, CMTime)? }
        let delivered = Box()
        let done = expectation(description: "clip")

        for frame in 0..<(30 * 7) {
            let time = base + CMTime(value: CMTimeValue(frame), timescale: 30)
            // Zvuk chodí po kouscích a o kousek pozadu, jako z mikrofonu.
            while Double(audioAt) / 44_100 < Double(frame) / 30 - 0.05 {
                buffer.append(try audioSample(at: base + CMTime(value: CMTimeValue(audioAt), timescale: 44_100), frames: audioChunk))
                audioAt += audioChunk
            }
            buffer.append(try videoSample(at: time))
            if frame == 30 * 4 {
                buffer.request(id: UUID(), before: 3, after: 1.5) { segments, start, end, focus in
                    delivered.value = (segments, start, end, focus)
                    done.fulfill()
                }
            }
            // Tempem kamery: rychleji by zapisovač snímky zahazoval, stejně jako u skutečné kamery.
            try await Task.sleep(for: .milliseconds(33))
        }
        await fulfillment(of: [done], timeout: 10)
        let (segments, start, end, focus) = try XCTUnwrap(delivered.value)
        XCTAssertFalse(segments.isEmpty)

        let video = folder.appendingPathComponent("clip.mp4")
        let thumb = folder.appendingPathComponent("clip.jpg")
        let result = try await MomentExporter.export(segments, start: start, end: end, focus: focus, video: video, thumbnail: thumb)
        XCTAssertEqual(result.duration, 4.5, accuracy: 0.2)

        let asset = AVURLAsset(url: video)
        let videoTracks = try await asset.loadTracks(withMediaType: .video)
        let audioTracks = try await asset.loadTracks(withMediaType: .audio)
        XCTAssertEqual(videoTracks.count, 1)
        XCTAssertEqual(audioTracks.count, 1)
        let audioDuration = try await XCTUnwrap(audioTracks.first).load(.timeRange).duration.seconds
        // První úsek vznikl dřív, než byl znám formát zvuku: zvuk začne až od druhého.
        XCTAssertGreaterThan(audioDuration, 3.0)
        XCTAssertTrue(FileManager.default.fileExists(atPath: thumb.path))
    }
}
