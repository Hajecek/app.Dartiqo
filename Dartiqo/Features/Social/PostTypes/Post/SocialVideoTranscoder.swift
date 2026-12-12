import AVFoundation

/// Překódování videa s pevným datovým tokem (H.264 ~3 Mb/s, AAC 128 kb/s, delší strana nejvýš 1280 px).
/// Preset `AVAssetExportPreset1280x720` tok neomezuje: minuta 1080p záběru z něj vyšla 56 MB,
/// tímhle 24 MB (i velmi zrnitý záběr 28 MB). Orientace zůstane (transformace stopy se přenese).
nonisolated enum SocialVideoTranscoder {
    enum Failure: Error { case noVideo, failed }

    static let videoBitrate = 3_000_000
    static let audioBitrate = 128_000
    static let maxSide: CGFloat = 1280

    static func transcode(_ asset: AVURLAsset, to output: URL, timeRange: CMTimeRange? = nil) async throws {
        guard let videoTrack = try await asset.loadTracks(withMediaType: .video).first else { throw Failure.noVideo }
        let (natural, transform, frameRate) = try await videoTrack.load(.naturalSize, .preferredTransform, .nominalFrameRate)
        let audioTrack = try await asset.loadTracks(withMediaType: .audio).first

        // Rozměry v orientaci stopy (otočení řeší `transform`), sudé kvůli H.264.
        let scale = min(1, maxSide / max(natural.width, natural.height, 1))
        let width = max(2, Int((natural.width * scale / 2).rounded()) * 2)
        let height = max(2, Int((natural.height * scale / 2).rounded()) * 2)

        let reader = try AVAssetReader(asset: asset)
        if let timeRange { reader.timeRange = timeRange }
        let videoOutput = AVAssetReaderTrackOutput(track: videoTrack, outputSettings: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
        ])

        let writer = try AVAssetWriter(outputURL: output, fileType: .mp4)
        writer.shouldOptimizeForNetworkUse = true
        let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
            AVVideoScalingModeKey: AVVideoScalingModeResizeAspectFill,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: videoBitrate,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                AVVideoMaxKeyFrameIntervalDurationKey: 2,
                AVVideoExpectedSourceFrameRateKey: frameRate > 0 ? Int(frameRate.rounded()) : 30
            ] as [String: Any]
        ])
        videoInput.transform = transform

        let videoProvider = reader.outputProvider(for: videoOutput)
        let videoReceiver = writer.inputReceiver(for: videoInput)
        var audio: Pipe?
        if let audioTrack {
            // Čtečka převede zvuk na stereo PCM 44,1 kHz, zapisovač z něj udělá AAC.
            let audioOutput = AVAssetReaderTrackOutput(track: audioTrack, outputSettings: [
                AVFormatIDKey: kAudioFormatLinearPCM,
                AVSampleRateKey: 44_100,
                AVNumberOfChannelsKey: 2
            ])
            let audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 44_100,
                AVNumberOfChannelsKey: 2,
                AVEncoderBitRateKey: audioBitrate
            ])
            audio = Pipe(provider: reader.outputProvider(for: audioOutput), receiver: writer.inputReceiver(for: audioInput))
        }
        let video = Pipe(provider: videoProvider, receiver: videoReceiver)

        try reader.start()
        try writer.start()
        writer.startSession(atSourceTime: timeRange?.start ?? .zero)
        do {
            // Video a zvuk běží souběžně, zapisovač je prokládá.
            try await withThrowingTaskGroup(of: Void.self) { group in
                group.addTask { try await video.run() }
                if let audio { group.addTask { try await audio.run() } }
                try await group.waitForAll()
            }
        } catch {
            reader.cancelReading()
            writer.cancelWriting()
            throw error
        }
        await writer.finishWriting()
        guard writer.status == .completed, reader.status != .failed else { throw Failure.failed }
    }

    /// Jedna stopa: vzorky ze čtečky do zapisovače. Obě strany patří jen téhle úloze.
    private final class Pipe: @unchecked Sendable {
        let provider: AVAssetReaderOutput.Provider<CMReadySampleBuffer<CMSampleBuffer.DynamicContent>>
        let receiver: AVAssetWriterInput.SampleBufferReceiver

        init(provider: AVAssetReaderOutput.Provider<CMReadySampleBuffer<CMSampleBuffer.DynamicContent>>, receiver: AVAssetWriterInput.SampleBufferReceiver) {
            self.provider = provider
            self.receiver = receiver
        }

        func run() async throws {
            while let sample = try await provider.next() {
                try Task.checkCancellation()
                try await receiver.append(sample)
            }
            receiver.finish()
        }
    }
}
