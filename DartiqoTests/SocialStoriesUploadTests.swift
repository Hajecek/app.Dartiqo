import Foundation
import Testing
@testable import Dartiqo

@MainActor struct SocialStoriesUploadTests {
    private static func author(_ id: String) -> SocialAuthor {
        SocialAuthor(publicId: id, username: id, first: id, last: "", photo: nil)
    }

    private static func story(id: String, by who: String, mine: Bool) -> SocialStory {
        SocialStory(
            id: id, author: author(who), mine: mine, createdAt: ISO8601DateFormatter().string(from: .now),
            expiresAt: ISO8601DateFormatter().string(from: .now.addingTimeInterval(86_400)), audience: .friends,
            background: SocialStoryBackground(kind: .gradient, gradient: "ocean", width: nil, height: nil,
                                              durationMs: nil, hasPoster: false, mediaUrl: nil, posterUrl: nil),
            layers: [], seen: false, myReaction: nil, viewCount: nil)
    }

    private static let draft = SocialStoryDraft(background: .gradient("ocean"), layers: [], audience: .friends)

    /// Čeká, až podmínka platí (nahrávání běží v Tasku).
    private static func wait(_ condition: () -> Bool) async {
        for _ in 0..<200 where !condition() { try? await Task.sleep(for: .milliseconds(10)) }
    }

    private struct Failure: LocalizedError { var errorDescription: String? { "Najednou můžeš mít nejvýš 30 Stories." } }

    @Test func uploadSuccessAddsMyStory() async {
        let other = SocialStoryTrayAuthor(author: Self.author("B"), stories: [Self.story(id: "b1", by: "B", mine: false)],
                                          allSeen: false, latestAt: ISO8601DateFormatter().string(from: .now))
        let new = Self.story(id: "new", by: "A", mine: true)
        var release: CheckedContinuation<Void, Never>?
        let model = SocialStoriesModel(authors: [other]) { _, _, progress in
            progress(0.5)
            await withCheckedContinuation { release = $0 }
            return new
        }
        model.share(Self.draft)
        await Self.wait { model.upload == .sending(0.5) }
        #expect(model.upload == .sending(0.5))
        release?.resume()
        await Self.wait { model.upload == nil }
        #expect(model.upload == nil)
        #expect(model.myAuthor?.stories.last?.id == "new")
        #expect(model.authors.first?.stories.contains(where: \.mine) == true)
    }

    /// Server vrací moje Stories vždy jako viděné; nová Story má přesto kroužek rozsvítit.
    @Test func uploadedStoryMakesMyRingUnseen() async {
        var old = Self.story(id: "old", by: "A", mine: true)
        old.seen = true
        let me = SocialStoryTrayAuthor(author: Self.author("A"), stories: [old], allSeen: true,
                                       latestAt: old.createdAt)
        var new = Self.story(id: "new", by: "A", mine: true)
        new.seen = true
        let model = SocialStoriesModel(authors: [me]) { _, _, _ in new }
        model.share(Self.draft)
        await Self.wait { model.upload == nil }
        #expect(model.myAuthor?.stories.last?.id == "new")
        #expect(model.myAuthor?.stories.last?.seen == false)
        #expect(model.myAuthor?.allSeen == false)
    }

    @Test func uploadFailsAndRetriesWithSameID() async {
        var calls: [UUID] = []
        var drafts: [SocialStoryDraft] = []
        let model = SocialStoriesModel(authors: []) { id, draft, _ in
            calls.append(id)
            drafts.append(draft)
            if calls.count == 1 { throw Failure() }
            return Self.story(id: "new", by: "A", mine: true)
        }
        model.share(Self.draft)
        await Self.wait { model.upload == .failed("Najednou můžeš mít nejvýš 30 Stories.") }
        #expect(model.upload == .failed("Najednou můžeš mít nejvýš 30 Stories."))
        model.retryUpload()
        await Self.wait { model.upload == nil }
        #expect(calls.count == 2)
        #expect(calls[0] == calls[1])
        #expect(drafts[0] == drafts[1])
        #expect(model.myAuthor?.stories.last?.id == "new")
    }

    @Test func secondShareWhileSendingIgnored() async {
        var count = 0
        var release: CheckedContinuation<Void, Never>?
        let model = SocialStoriesModel(authors: []) { _, _, _ in
            count += 1
            await withCheckedContinuation { release = $0 }
            return Self.story(id: "new", by: "A", mine: true)
        }
        model.share(Self.draft)
        await Self.wait { release != nil }
        model.share(Self.draft)
        await Task.yield()
        #expect(count == 1)
        release?.resume()
        await Self.wait { model.upload == nil }
    }

    /// Skutečný dočasný soubor a video koncept k němu.
    private static func videoDraft() throws -> (SocialStoryDraft, URL) {
        let url = FileManager.default.temporaryDirectory.appending(path: "story-test-\(UUID().uuidString).mp4")
        try Data([0]).write(to: url)
        return (SocialStoryDraft(background: .video(url, durationMs: 1000, poster: Data()), layers: [], audience: .friends), url)
    }

    @Test func dismissFailedUploadClears() async throws {
        let (draft, url) = try Self.videoDraft()
        let model = SocialStoriesModel(authors: []) { _, _, _ in throw Failure() }
        model.share(draft)
        await Self.wait { if case .failed = model.upload { true } else { false } }
        #expect(FileManager.default.fileExists(atPath: url.path))
        model.dismissFailedUpload()
        #expect(model.upload == nil)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func successDeletesVideoFile() async throws {
        let (draft, url) = try Self.videoDraft()
        let model = SocialStoriesModel(authors: []) { _, _, _ in Self.story(id: "new", by: "A", mine: true) }
        model.share(draft)
        await Self.wait { model.myAuthor != nil }
        #expect(model.upload == nil)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func resetMidUploadDropsResult() async throws {
        let (draft, url) = try Self.videoDraft()
        var release: CheckedContinuation<Void, Never>?
        let model = SocialStoriesModel(authors: []) { _, _, _ in
            await withCheckedContinuation { release = $0 }
            return Self.story(id: "old", by: "A", mine: true)
        }
        model.share(draft)
        await Self.wait { release != nil }
        model.reset()
        #expect(model.upload == nil)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        release?.resume()
        for _ in 0..<10 { await Task.yield() }
        try? await Task.sleep(for: .milliseconds(50))
        #expect(model.authors.isEmpty)
        #expect(model.upload == nil)
    }

    @Test func staleProgressFromFirstAttemptIgnored() async {
        var attempt = 0
        var firstProgress: (@Sendable (Double) -> Void)?
        var release: CheckedContinuation<Void, Never>?
        let model = SocialStoriesModel(authors: []) { _, _, progress in
            attempt += 1
            if attempt == 1 { firstProgress = progress; throw Failure() }
            await withCheckedContinuation { release = $0 }
            return Self.story(id: "new", by: "A", mine: true)
        }
        model.share(Self.draft)
        await Self.wait { if case .failed = model.upload { true } else { false } }
        model.retryUpload()
        await Self.wait { release != nil }
        firstProgress?(0.9)
        try? await Task.sleep(for: .milliseconds(50))
        #expect(model.upload == .sending(0))
        release?.resume()
        await Self.wait { model.upload == nil }
    }

    /// Model s vlastním nahráváním a okamžitými automatickými pokusy.
    private static func model(retries: Int, _ uploader: @escaping StoryUploader) -> SocialStoriesModel {
        var backend = SocialStoriesBackend.live
        backend.uploader = uploader
        backend.retryDelays = Array(repeating: .milliseconds(1), count: retries)
        return SocialStoriesModel(authors: [], backend: backend)
    }

    @Test func transientFailureRetriesAutomaticallyWithSameID() async {
        var calls: [UUID] = []
        let model = Self.model(retries: 3) { id, _, _ in
            calls.append(id)
            if calls.count == 1 { throw APIError.network("Spojení přerušeno.") }
            if calls.count == 2 { throw SocialHTTPError(status: 503, message: "Server odpověděl chybou 503.") }
            return Self.story(id: "new", by: "A", mine: true)
        }
        model.share(Self.draft)
        await Self.wait { model.upload == nil }
        #expect(model.upload == nil)
        #expect(calls.count == 3)
        #expect(Set(calls).count == 1)
        #expect(model.myAuthor?.stories.last?.id == "new")
        #expect(model.uploadRetry == 0)
    }

    @Test func rejectionIsNotRetried() async {
        var calls = 0
        let model = Self.model(retries: 3) { _, _, _ in
            calls += 1
            throw SocialHTTPError(status: 422, message: "Neplatná Story.")
        }
        model.share(Self.draft)
        await Self.wait { if case .failed = model.upload { true } else { false } }
        #expect(model.upload == .failed("Neplatná Story."))
        #expect(calls == 1)
    }

    @Test func retriesRunOutThenFail() async {
        var calls = 0
        let model = Self.model(retries: 2) { _, _, _ in
            calls += 1
            throw APIError.network("Spojení přerušeno.")
        }
        model.share(Self.draft)
        await Self.wait { if case .failed = model.upload { true } else { false } }
        #expect(calls == 3)
        #expect(model.upload == .failed(APIError.network("Spojení přerušeno.").localizedDescription))
    }

    @Test func progressNeverGoesBackOnAutomaticRetry() async {
        var calls = 0
        var release: CheckedContinuation<Void, Never>?
        let model = Self.model(retries: 1) { _, _, progress in
            calls += 1
            if calls == 1 {
                progress(0.6)
                try? await Task.sleep(for: .milliseconds(30))
                throw APIError.network("Spojení přerušeno.")
            }
            progress(0.2)
            await withCheckedContinuation { release = $0 }
            return Self.story(id: "new", by: "A", mine: true)
        }
        model.share(Self.draft)
        await Self.wait { release != nil }
        try? await Task.sleep(for: .milliseconds(30))
        #expect(model.upload == .sending(0.6))
        #expect(model.uploadRetry == 1)
        release?.resume()
        await Self.wait { model.upload == nil }
    }

    @Test func transientClassification() {
        #expect(StoryUploadRetry.isTransient(APIError.network("x")))
        #expect(StoryUploadRetry.isTransient(URLError(.timedOut)))
        #expect(StoryUploadRetry.isTransient(SocialHTTPError(status: 500, message: "")))
        #expect(StoryUploadRetry.isTransient(SocialHTTPError(status: 429, message: "")))
        #expect(!StoryUploadRetry.isTransient(SocialHTTPError(status: 404, message: "")))
        #expect(!StoryUploadRetry.isTransient(SocialHTTPError(status: 413, message: "")))
        #expect(!StoryUploadRetry.isTransient(APIError.unauthorized("x")))
    }
}
