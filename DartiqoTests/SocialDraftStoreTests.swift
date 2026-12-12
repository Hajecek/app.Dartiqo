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

    @Test func legacyPollDraftDecodes() throws {
        let json = #"{"options":["Ano","Ne",""],"hours":72,"multiple":true,"anonymous":false,"changeable":true}"#
        var draft = SocialDraft(kind: .poll, body: "Otázka")
        draft.restoreForm(Data(json.utf8))
        let poll = try #require(draft.poll)
        #expect(poll.options == ["Ano", "Ne", ""])
        #expect(poll.hours == 72)
        #expect(poll.multiple)
    }

    @Test func thisOrThatDraftRoundTrip() throws {
        let dir = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let photo = Data((0..<400).map { UInt8($0 % 251) })
        var tot = SocialThisOrThatDraft()
        tot.labels = ["Steel", "Tungsten"]
        tot.photos = [nil, photo]
        tot.hours = 24
        let draft = SocialDraft(kind: .thisOrThat, body: "Co hraješ?", thisOrThat: tot)
        let formData = try #require(draft.formData)
        // Fotky nejsou v JSONu formuláře.
        #expect(formData.count < photo.count)
        let record = SocialSavedDraft(
            id: UUID(), kind: .thisOrThat, body: draft.body, location: nil,
            audience: .everyone, comments: .everyone, media: [], formData: formData, updatedAt: .now
        )
        try SocialDraftStore(directory: dir).save(record, items: [], optionPhotos: tot.photos)

        let store = SocialDraftStore(directory: dir)
        let saved = try #require(store.drafts.first)
        #expect(saved.kind == .thisOrThat)
        var restored = SocialDraft(kind: saved.kind, body: saved.body)
        restored.restoreForm(saved.formData)
        restored.thisOrThat?.photos = store.optionPhotos(for: saved)
        #expect(restored.thisOrThat == tot)
        #expect(restored.thisOrThat?.photos[1] == photo)

        // Nové uložení bez fotek starou fotku smaže.
        try store.save(saved, items: [], optionPhotos: [nil, nil])
        #expect(store.optionPhotos(for: saved) == [nil, nil])
    }

    @Test func quizDraftRoundTrip() throws {
        var quiz = SocialQuizDraft()
        quiz.options = ["A", "B", "C"]
        quiz.correct = 2
        quiz.explanation = "Proto."
        let draft = SocialDraft(kind: .quiz, body: "?", quiz: quiz)
        var restored = SocialDraft(kind: .quiz, body: "?")
        restored.restoreForm(draft.formData)
        #expect(restored.quiz == quiz)
    }

    /// Po přepnutí druhu v composeru se odešle a uloží jen aktivní druh.
    @Test func activeOnlyKeepsOnlyActiveKind() throws {
        var draft = SocialDraft(kind: .post, body: "Otázka")
        draft.media = [.photo(Data([1, 2, 3]))]
        draft.poll = SocialPollDraft()
        draft.thisOrThat = SocialThisOrThatDraft()
        draft.location = SocialLocation(name: "Praha", lat: 50, lng: 14)
        draft.kind = .quiz
        draft.quiz = SocialQuizDraft()

        let quiz = draft.activeOnly
        #expect(quiz.quiz != nil)
        #expect(quiz.poll == nil && quiz.thisOrThat == nil && quiz.match == nil && quiz.achievement == nil)
        #expect(quiz.media.isEmpty)
        #expect(quiz.body == "Otázka" && quiz.location != nil)
        #expect(draft.hasOtherKindData)
        // Koncept nese jen formulář kvízu.
        var restored = SocialDraft(kind: .quiz, body: "")
        restored.restoreForm(quiz.formData)
        #expect(restored.quiz != nil)

        draft.kind = .post
        let post = draft.activeOnly
        #expect(post.media.count == 1)
        #expect(post.poll == nil && post.quiz == nil && post.thisOrThat == nil)
        #expect(SocialAPI.createFields(post)["quiz"] == nil)
        #expect(SocialAPI.createFields(post)["poll"] == nil)

        // Zápas, úspěch a média se k jinému druhu nepřibalí.
        var mixed = SocialDraft(kind: .post, body: "")
        mixed.photo = Data([9])
        mixed.momentID = UUID()
        mixed.achievement = SocialAchievement(source: .record, key: "best-visit", title: "Nejlepší nához", detail: nil, value: "140", date: nil, careerId: nil)
        mixed.kind = .match
        mixed.match = SocialMatchCard(id: nil, title: "501", mode: "x01", playedAt: nil, scoreLabel: "3 : 1", players: [], highestCheckout: nil, oneEighties: 0)
        let match = mixed.activeOnly
        #expect(match.match != nil && match.achievement == nil)
        #expect(match.photo == nil && match.momentID == nil && match.media.isEmpty)
        mixed.kind = .achievement
        let achievement = mixed.activeOnly
        #expect(achievement.achievement != nil && achievement.match == nil && achievement.photo == nil)
        mixed.kind = .post
        let withMedia = mixed.activeOnly
        #expect(withMedia.photo != nil && withMedia.momentID != nil)
        #expect(withMedia.match == nil && withMedia.achievement == nil)

        var clean = SocialDraft(kind: .post, body: "Ahoj")
        clean.media = [.photo(Data([1]))]
        #expect(!clean.hasOtherKindData)
    }

    /// Koncept stejného druhu dostane nový formulář (jinak by zůstaly náhledy fotek starého obsahu).
    @Test func sameKindDraftLoadRecreatesForm() {
        let before = SocialComposerFormID(kind: .thisOrThat, load: 0)
        #expect(before != SocialComposerFormID(kind: .thisOrThat, load: 1))
        #expect(before != SocialComposerFormID(kind: .quiz, load: 0))
        #expect(before == SocialComposerFormID(kind: .thisOrThat, load: 0))
    }

    // MARK: Výzva a hledání soupeře

    @Test func challengeDraftDefaults() {
        var draft = SocialChallengeDraft()
        #expect(draft.discipline == .average && draft.days == 7 && draft.startsAt == nil && draft.description.isEmpty)
        #expect(draft.effectiveFormat == .leaderboard && draft.isValid)
        let expected: [(SocialChallenge.Discipline, SocialChallenge.Format)] = [
            (.average, .leaderboard), (.checkout, .leaderboard), (.legDarts, .leaderboard), (.oneEighties, .goal), (.wins, .goal)
        ]
        for (discipline, format) in expected {
            draft.discipline = discipline
            #expect(draft.effectiveFormat == format)
        }
        // Cíl bez hodnoty a mimo rozsah neprojde.
        draft.discipline = .oneEighties
        #expect(!draft.isValid)
        draft.goal = 501
        #expect(!draft.isValid)
        draft.goal = 25
        #expect(draft.isValid)
        draft.discipline = .legDarts
        draft.format = .goal
        draft.goal = 8
        #expect(!draft.isValid)
        draft.goal = 9
        #expect(draft.isValid)
        draft.discipline = .average
        draft.goal = 19.96
        #expect(draft.isValid)
        draft.goal = 19.9
        #expect(!draft.isValid)
        // Délka, začátek a popis.
        draft.format = nil
        draft.days = 5
        #expect(!draft.isValid)
        draft.days = 30
        draft.startsAt = Date.now.addingTimeInterval(31 * 86_400)
        #expect(!draft.isValid)
        draft.startsAt = Date.now.addingTimeInterval(29 * 86_400)
        #expect(draft.isValid)
        draft.description = String(repeating: "a", count: 501)
        #expect(!draft.isValid)
    }

    @Test func opponentDraftOnlineNeedsX01() {
        var draft = SocialOpponentDraft()
        #expect(draft.mode == .x01 && draft.startingScore == 501 && draft.outRule == .double)
        #expect(draft.legsToWin == 3 && draft.setsToWin == 1 && draft.format == .firstTo && !draft.online)
        #expect(draft.isValid)
        draft.online = true
        #expect(draft.isValid)
        draft.mode = .cricket
        #expect(!draft.isValid)
        draft.online = false
        #expect(draft.isValid)
        draft.mode = .x01
        draft.startingScore = 401
        #expect(!draft.isValid)
        draft.startingScore = 701
        draft.levelMin = 80
        draft.levelMax = 60
        #expect(!draft.isValid)
        draft.levelMax = 181
        #expect(!draft.isValid)
        draft.levelMax = 100
        #expect(draft.isValid)
        draft.legsToWin = 16
        #expect(!draft.isValid)
        draft.legsToWin = 3
        draft.at = Date.now.addingTimeInterval(-10 * 60)
        #expect(!draft.isValid)
        draft.at = Date.now.addingTimeInterval(-2 * 60)
        #expect(draft.isValid)
        draft.at = Date.now.addingTimeInterval(61 * 86_400)
        #expect(!draft.isValid)
    }

    @Test func opponentDraftDefaultTime() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague")!
        let morning = calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 9))!
        let evening = calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 20))!
        #expect(calendar.dateComponents([.day, .hour, .minute], from: SocialOpponentDraft.defaultAt(now: morning, calendar: calendar)) == DateComponents(day: 11, hour: 19, minute: 0))
        #expect(calendar.dateComponents([.day, .hour, .minute], from: SocialOpponentDraft.defaultAt(now: evening, calendar: calendar)) == DateComponents(day: 12, hour: 19, minute: 0))
    }

    @Test func challengeDraftRoundTrip() throws {
        var challenge = SocialChallengeDraft()
        challenge.discipline = .wins
        challenge.format = .goal
        challenge.goal = 10
        challenge.startsAt = Date(timeIntervalSinceReferenceDate: 800_000_000)
        challenge.days = 14
        challenge.description = "Popis"
        let draft = SocialDraft(kind: .challenge, body: "Deset výher", challenge: challenge)
        var restored = SocialDraft(kind: .challenge, body: "")
        restored.restoreForm(draft.formData)
        #expect(restored.challenge == challenge)
        #expect(restored.opponent == nil)
    }

    @Test func opponentDraftRoundTrip() throws {
        let dir = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        var opponent = SocialOpponentDraft()
        opponent.mode = .x01
        opponent.startingScore = 301
        opponent.outRule = .master
        opponent.legsToWin = 5
        opponent.setsToWin = 2
        opponent.format = .bestOf
        opponent.online = true
        opponent.levelMin = 20
        opponent.levelMax = 90
        opponent.at = Date(timeIntervalSinceReferenceDate: 800_000_000)
        let draft = SocialDraft(kind: .findOpponent, body: "Kdo si zahraje?", opponent: opponent)
        let record = SocialSavedDraft(
            id: UUID(), kind: .findOpponent, body: draft.body, location: nil,
            audience: .everyone, comments: .everyone, media: [], formData: draft.formData, updatedAt: .now
        )
        try SocialDraftStore(directory: dir).save(record, items: [])
        let saved = try #require(SocialDraftStore(directory: dir).drafts.first)
        var restored = SocialDraft(kind: saved.kind, body: saved.body)
        restored.restoreForm(saved.formData)
        #expect(restored.opponent == opponent)
    }

    @Test func activeOnlyDropsChallengeAndOpponent() {
        var draft = SocialDraft(kind: .challenge, body: "Výzva")
        draft.challenge = SocialChallengeDraft()
        draft.opponent = SocialOpponentDraft()
        let challenge = draft.activeOnly
        #expect(challenge.challenge != nil && challenge.opponent == nil)
        #expect(draft.hasOtherKindData)
        draft.kind = .findOpponent
        let opponent = draft.activeOnly
        #expect(opponent.opponent != nil && opponent.challenge == nil)
        #expect(SocialAPI.createFields(opponent)["challenge"] == nil)
        #expect(SocialAPI.createFields(opponent)["opponent"] != nil)
        draft.kind = .text
        let text = draft.activeOnly
        #expect(text.challenge == nil && text.opponent == nil)
        #expect(SocialAPI.createFields(text)["challenge"] == nil && SocialAPI.createFields(text)["opponent"] == nil)
    }
}
