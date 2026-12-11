import Combine
import Foundation
import Testing
@testable import Dartiqo

@MainActor struct SocialDraftStoreTests {
    private static func tempDir() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "draft-tests-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    private static func draft(_ id: UUID = UUID(), body: String = "Ahoj", at date: Date = .now) -> SocialSavedDraft {
        SocialSavedDraft(
            id: id, kind: .post, body: body, location: SocialLocation(name: "Praha", lat: 50, lng: 14),
            audience: .friends, comments: .off, media: [], formData: nil, updatedAt: date
        )
    }

    @Test func saveAndReload() throws {
        let dir = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let first = Data((0..<500).map { UInt8($0 % 256) })
        let second = Data((0..<300).map { UInt8(255 - $0 % 256) })
        let draft = Self.draft()
        try SocialDraftStore(directory: dir).save(draft, items: [.photo(first), .photo(second)])

        let reloaded = SocialDraftStore(directory: dir)
        #expect(reloaded.drafts.count == 1)
        let saved = try #require(reloaded.drafts.first)
        #expect(saved.id == draft.id)
        #expect(saved.body == "Ahoj")
        #expect(saved.location?.name == "Praha")
        #expect(saved.audience == .friends)
        #expect(saved.comments == .off)
        #expect(reloaded.items(for: saved) == [.photo(first), .photo(second)])
        #expect(reloaded.media(for: saved) == [first, second])
    }

    @Test func savesVideoCopyAndMoment() throws {
        let dir = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let source = FileManager.default.temporaryDirectory.appending(path: "draft-test-video-\(UUID().uuidString).mp4")
        let bytes = Data("video bytes".utf8)
        try bytes.write(to: source)
        let poster = Data("poster".utf8)
        let moment = UUID()
        let store = SocialDraftStore(directory: dir)
        let draft = Self.draft()
        try store.save(draft, items: [.video(source, durationMs: 4200, poster: poster), .moment(moment)])
        // Složka konceptu má vlastní kopii: smazání dočasného souboru jí nevadí.
        try FileManager.default.removeItem(at: source)

        let items = SocialDraftStore(directory: dir).items(for: try #require(store.drafts.first))
        #expect(items.count == 2)
        guard case .video(let url, let duration, let savedPoster) = items[0] else {
            Issue.record("čekám video")
            return
        }
        #expect(url.path.hasPrefix(dir.path))
        #expect(try Data(contentsOf: url) == bytes)
        #expect(duration == 4200)
        #expect(savedPoster == poster)
        #expect(items[1] == .moment(moment))
    }

    @Test func resaveReplacesFiles() throws {
        let dir = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = SocialDraftStore(directory: dir)
        let draft = Self.draft()
        try store.save(draft, items: [.photo(Data([1])), .photo(Data([2]))])
        var changed = draft
        changed.body = "Znovu"
        try store.save(changed, items: [.photo(Data([3]))])

        #expect(store.drafts.count == 1)
        #expect(store.drafts.first?.body == "Znovu")
        #expect(store.items(for: try #require(store.drafts.first)) == [.photo(Data([3]))])
        let files = try FileManager.default.contentsOfDirectory(atPath: dir.appending(path: draft.id.uuidString).path)
        #expect(files.sorted() == ["draft.json", try #require(store.drafts.first?.media.first?.file)].sorted())
    }

    @Test func deleteRemovesFiles() throws {
        let dir = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = SocialDraftStore(directory: dir)
        let draft = Self.draft()
        try store.save(draft, items: [.photo(Data([1, 2, 3]))])
        let folder = dir.appending(path: draft.id.uuidString)
        #expect(FileManager.default.fileExists(atPath: folder.path))

        store.delete(draft.id)
        #expect(store.drafts.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: folder.path))
        #expect(SocialDraftStore(directory: dir).drafts.isEmpty)
    }

    @Test func keepsTwentyNewest() throws {
        let dir = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = SocialDraftStore(directory: dir)
        let start = Date(timeIntervalSince1970: 1_000_000)
        var ids: [UUID] = []
        for index in 0..<21 {
            let draft = Self.draft(body: "Koncept \(index)", at: start.addingTimeInterval(Double(index)))
            ids.append(draft.id)
            try store.save(draft, items: [.photo(Data([UInt8(index)]))])
        }
        #expect(store.drafts.count == 20)
        #expect(!store.drafts.contains { $0.id == ids[0] })
        #expect(store.drafts.first?.id == ids[20])
        #expect(!FileManager.default.fileExists(atPath: dir.appending(path: ids[0].uuidString).path))
        #expect(SocialDraftStore(directory: dir).drafts.count == 20)
    }

    @Test func draftsBelongToAccount() throws {
        let root = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: root) }
        let account = CurrentValueSubject<Int?, Never>(1)
        let store = SocialDraftStore(root: root, accounts: account.eraseToAnyPublisher())
        let first = Self.draft(body: "Účet 1")
        try store.save(first, items: [.photo(Data([1, 2, 3]))])
        #expect(store.directory == SocialDraftStore.directory(forAccount: 1, in: root))
        #expect(FileManager.default.fileExists(atPath: root.appending(path: "1/\(first.id.uuidString)/draft.json").path))

        // Jiný účet koncepty prvního nevidí.
        account.send(2)
        #expect(store.drafts.isEmpty)
        let second = Self.draft(body: "Účet 2")
        try store.save(second, items: [])
        #expect(store.drafts.map(\.id) == [second.id])

        account.send(1)
        #expect(store.drafts.map(\.id) == [first.id])
        let savedFirst = try #require(store.drafts.first)
        #expect(store.items(for: savedFirst) == [.photo(Data([1, 2, 3]))])

        // Odhlášený: žádné koncepty a uložit nejde.
        account.send(nil)
        #expect(store.drafts.isEmpty)
        #expect(store.items(for: savedFirst).isEmpty)
        #expect(throws: SocialDraftStore.NoAccount.self) { try store.save(Self.draft(), items: []) }
        #expect(SocialDraftStore(root: root, accounts: Just<Int?>(2).eraseToAnyPublisher()).drafts.map(\.id) == [second.id])
    }

    @Test func formDataRoundTrip() throws {
        var poll = SocialPollDraft()
        poll.options = ["Ano", "Ne"]
        poll.hours = 72
        let data = try JSONEncoder().encode(poll)
        #expect(try JSONDecoder().decode(SocialPollDraft.self, from: data) == poll)
    }

    @Test func achievementDraftRoundTrip() throws {
        let dir = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let achievement = SocialAchievement(
            source: .career, key: "title:42", title: "První titul", detail: "Prague Open",
            value: nil, date: "2026-12-03", careerId: "0123456789abcdef01234567"
        )
        var draft = SocialDraft(kind: .achievement, body: "Konečně!")
        draft.achievement = achievement
        let record = SocialSavedDraft(
            id: UUID(), kind: .achievement, body: draft.body, location: nil,
            audience: .everyone, comments: .everyone, media: [], formData: draft.formData, updatedAt: .now
        )
        try SocialDraftStore(directory: dir).save(record, items: [])

        let saved = try #require(SocialDraftStore(directory: dir).drafts.first)
        #expect(saved.kind == .achievement)
        var restored = SocialDraft(kind: saved.kind, body: saved.body)
        restored.restoreForm(saved.formData)
        #expect(restored.achievement == achievement)

        // Rekord bez data (starší data) projde také.
        var record2 = draft
        record2.achievement = SocialAchievement(source: .record, key: "best-visit", title: "Nejlepší nához", detail: nil, value: "140", date: nil, careerId: nil)
        var restored2 = SocialDraft(kind: .achievement, body: "")
        restored2.restoreForm(record2.formData)
        #expect(restored2.achievement == record2.achievement)
    }
}
