import SwiftUI
import AVFoundation

/// UI testy a ukázka: `-socialDemo` otevře hned po startu Social s ukázkovými daty, bez účtu a bez sítě (jen DEBUG).
/// `DARTIQO_SOCIAL_DEMO`: `feed` (výchozí), `tag`, nebo karty, které jen zapisují, co klepnutí spustilo:
/// `cards` (druhy karet), `media` (fotky a Momenty), `detail` (totéž, karta už je v detailu),
/// `video` (hraje samo) a `broken` (video se napoprvé nenačte a čeká na tlačítko).
enum SocialDemo {
    @MainActor static var screen: AnyView? {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-socialDemo") else { return nil }
        switch ProcessInfo.processInfo.environment["DARTIQO_SOCIAL_DEMO"] {
        case "tag": return AnyView(wrap(NavigationStack { SocialTagFeedView(tag: "liga", preview: SocialFeedPreviewData.filledModel()) }))
        case "cards": return AnyView(wrap(SocialDemoCards(posts: SocialDemoCards.kinds)))
        case "media": return AnyView(wrap(SocialDemoCards(posts: SocialDemoCards.media)))
        case "detail": return AnyView(wrap(SocialDemoCards(posts: SocialDemoCards.media, opens: false)))
        case "video": return AnyView(wrap(SocialDemoCards(posts: SocialDemoCards.video)))
        case "broken": return AnyView(wrap(SocialDemoCards(posts: SocialDemoCards.video, breaks: true)))
        default: return AnyView(wrap(NavigationStack { SocialHomeView(preview: SocialFeedPreviewData.filledModel()) }))
        }
        #else
        return nil
        #endif
    }

    #if DEBUG
    private static func wrap(_ view: some View) -> some View {
        view.environment(SocialSwitch()).tint(Theme.brand).preferredColorScheme(.dark)
    }
    #endif
}

#if DEBUG
/// Karty bez feedu: každá akce se zapíše nahoru, ať test pozná, co klepnutí opravdu spustilo.
private struct SocialDemoCards: View {
    var posts: [SocialPost]
    /// V detailu karta klepnutím nic neotevírá.
    var opens = true
    var breaks = false
    @State private var log: [String] = []
    @State private var film: URL?

    private static let image = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 300)).jpegData(withCompressionQuality: 0.8) {
        UIColor.systemTeal.setFill()
        $0.fill(CGRect(x: 0, y: 0, width: 400, height: 300))
    }

    static var kinds: [SocialPost] {
        var poll = SocialFeedPreviewData.post(8, SocialMessagesPreviewData.petr, "Kdo vyhraje čtvrteční ligu?", ago: 60)
        poll.kind = .poll
        poll.poll = SocialPoll(
            options: [.init(id: 1, label: "Domácí", votes: 0), .init(id: 2, label: "Hosté", votes: 0)],
            voters: 0, myVotes: [], multiple: false, anonymous: false, changeable: true, closesAt: nil, closed: false
        )
        var rejected = SocialFeedPreviewData.post(7, SocialMessagesPreviewData.eva, "Tohle neprošlo kontrolou.", ago: 120, mine: true)
        rejected.moderation = SafetyModeration(state: .rejected)
        return [SocialFeedPreviewData.post(9, SocialMessagesPreviewData.anna, "Dnes padla první 180!", ago: 30), poll, rejected]
    }

    /// Dvě fotky v karuselu, Moment s videem, Moment bez videa a fotka, která se nenačetla.
    static var media: [SocialPost] {
        var photos = SocialFeedPreviewData.post(9, SocialMessagesPreviewData.jan, "Nové šipky", ago: 30)
        photos.kind = .post
        photos.media = [0, 1].map { SocialMedia(position: $0, type: .photo, width: 400, height: 300) }
        var played = SocialFeedPreviewData.post(8, SocialMessagesPreviewData.eva, "", ago: 60)
        played.kind = .moment
        played.moment = moment(hasVideo: true)
        var gone = SocialFeedPreviewData.post(7, SocialMessagesPreviewData.petr, "", ago: 120)
        gone.kind = .moment
        gone.moment = moment(hasVideo: false)
        var missing = SocialFeedPreviewData.post(6, SocialMessagesPreviewData.anna, "", ago: 180)
        missing.kind = .photo
        return [photos, played, gone, missing]
    }

    static var video: [SocialPost] {
        var post = SocialFeedPreviewData.post(9, SocialMessagesPreviewData.jan, "Trénink", ago: 30)
        post.kind = .post
        post.media = [SocialMedia(position: 0, type: .video, width: 400, height: 300, durationMs: 4000, url: "demo")]
        return [post]
    }

    private static func moment(hasVideo: Bool) -> SocialMoment {
        SocialMoment(
            id: "demo", kind: hasVideo ? .oneEighty : .legWin, matchTitle: "501", playerName: "Eva", leg: 1, visitInLeg: 3, credited: 180,
            remaining: 141, darts: ["T20", "T20", "T20"], score: "1:0", duration: 4, hasVideo: hasVideo, hasThumbnail: false
        )
    }

    /// Čtyři vteřiny blednoucího šedého obrazu.
    private static func makeFilm() async -> URL? {
        let url = FileManager.default.temporaryDirectory.appending(path: "social-demo-\(UUID().uuidString).mp4")
        guard let writer = try? AVAssetWriter(outputURL: url, fileType: .mp4) else { return nil }
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 320, AVVideoHeightKey: 240
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: 320, kCVPixelBufferHeightKey as String: 240
        ])
        writer.add(input)
        guard writer.startWriting() else { return nil }
        writer.startSession(atSourceTime: .zero)
        for frame in 0..<40 {
            while !input.isReadyForMoreMediaData { try? await Task.sleep(for: .milliseconds(5)) }
            var buffer: CVPixelBuffer?
            guard let pool = adaptor.pixelBufferPool else { return nil }
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
            guard let buffer else { return nil }
            CVPixelBufferLockBaseAddress(buffer, [])
            memset(CVPixelBufferGetBaseAddress(buffer), Int32(80 + frame * 3), CVPixelBufferGetDataSize(buffer))
            CVPixelBufferUnlockBaseAddress(buffer, [])
            adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: 10))
        }
        input.markAsFinished()
        await writer.finishWriting()
        return writer.status == .completed ? url : nil
    }

    private var hasVideo: Bool { posts.contains { $0.media?.contains { $0.type == .video } == true } }

    var body: some View {
        Group {
            if hasVideo, film == nil {
                ProgressView().frame(maxHeight: .infinity)
            } else {
                ScrollView { cards }
            }
        }
        .frame(maxWidth: .infinity)
        .task {
            guard hasVideo else { return }
            let made = await Self.makeFilm()
            if breaks {
                film = FileManager.default.temporaryDirectory.appending(path: "social-demo-missing.mp4")
                try? await Task.sleep(for: .seconds(2))
            }
            film = made
        }
        .safeAreaInset(edge: .top) {
            Text(log.isEmpty ? "nic" : log.joined(separator: ", "))
                .font(.footnote.monospaced())
                .frame(maxWidth: .infinity)
                .padding(8)
                .background(.black)
                .accessibilityIdentifier("log")
                .onTapGesture { log = [] }
        }
        .background { SocialProfileBackground().ignoresSafeArea() }
    }

    private var cards: some View {
        LazyVStack(spacing: 14) {
            ForEach(posts) { post in
                let name = post.author.username
                SocialPostCard(
                    post: post,
                    onLike: { _ in log.append("like \(name)") },
                    onUnlike: {}, onReact: { _ in }, onRepost: {}, onBookmark: {},
                    onVote: { log.append("vote \(name) \($0)") },
                    onComments: { log.append("comments \(name)") },
                    onReactions: {}, onDelete: {},
                    onAuthor: { log.append("author \(name)") },
                    onOpen: opens ? { log.append("open \(name)") } : nil
                )
            }
        }
        .padding(16)
        .readableWidth()
        .environment(\.socialLocalMedia, [0: Self.image, 1: Self.image].compactMapValues { $0 })
        .environment(\.socialLocalVideo, film)
    }
}
#endif
