import Foundation
import Combine

/// Jedno médium uloženého konceptu: fotka a video jako soubor ve složce konceptu, Moment jen jako id.
struct SocialSavedMedia: Codable, Equatable {
    enum Kind: String, Codable { case photo, video, moment }

    var kind: Kind
    /// Název souboru ve složce konceptu (fotka JPEG, video mp4).
    var file: String?
    /// Název souboru s JPEG náhledem videa.
    var poster: String?
    var durationMs: Int?
    var momentId: UUID?
}

/// Rozepsaný příspěvek uložený v telefonu.
struct SocialSavedDraft: Codable, Identifiable, Equatable {
    var id: UUID
    var kind: SocialPostKind
    var body: String
    var location: SocialLocation?
    var audience: SocialAudience
    var comments: SocialCommentPolicy
    /// Média v pořadí z pásu. Vyplní je `SocialDraftStore.save`.
    var media: [SocialSavedMedia]
    /// JSON formuláře druhu (`SocialPollDraft`, `SocialQuizDraft`, `SocialThisOrThatDraft`, `SocialMatchCard`, `SocialAchievement`).
    /// Fotky This or That v něm nejsou, leží vedle jako `option-0.jpg` / `option-1.jpg`.
    var formData: Data?
    var updatedAt: Date
}

extension SocialDraft {
    /// Druhy, které nesou média (fotky, videa, Moment). Ostatní je neposílají ani neukládají.
    private static let mediaKinds: Set<SocialPostKind> = [.post, .photo, .moment, .text]

    /// Jen data aktivního druhu (`kind`): to se odešle a uloží do konceptu.
    /// Composer při přepnutí druhu nechá formuláře ostatních druhů v draftu, ale ty nikam nejdou.
    var activeOnly: SocialDraft {
        var out = self
        if kind != .poll { out.poll = nil }
        if kind != .quiz { out.quiz = nil }
        if kind != .thisOrThat { out.thisOrThat = nil }
        if kind != .challenge { out.challenge = nil }
        if kind != .findOpponent { out.opponent = nil }
        if kind != .match { out.match = nil }
        if kind != .achievement { out.achievement = nil }
        if !Self.mediaKinds.contains(kind) {
            out.media = []
            out.photo = nil
            out.momentID = nil
        }
        return out
    }

    /// V draftu zůstala data jiného druhu, než je aktivní (po přepnutí druhu v composeru).
    var hasOtherKindData: Bool {
        let active = activeOnly
        return (poll != nil && active.poll == nil) || (quiz != nil && active.quiz == nil)
            || (thisOrThat != nil && active.thisOrThat == nil) || (challenge != nil && active.challenge == nil)
            || (opponent != nil && active.opponent == nil) || (match != nil && active.match == nil)
            || (achievement != nil && active.achievement == nil) || (!media.isEmpty && active.media.isEmpty)
            || (photo != nil && active.photo == nil) || (momentID != nil && active.momentID == nil)
    }

    /// JSON formuláře druhu pro uložený koncept (anketa, kvíz, This or That, zápas, úspěch), jinak nil.
    var formData: Data? {
        switch kind {
        case .poll: poll.flatMap { try? JSONEncoder().encode($0) }
        case .quiz: quiz.flatMap { try? JSONEncoder().encode($0) }
        case .thisOrThat: thisOrThat.flatMap { try? JSONEncoder().encode($0) }
        case .challenge: challenge.flatMap { try? JSONEncoder().encode($0) }
        case .findOpponent: opponent.flatMap { try? JSONEncoder().encode($0) }
        case .match: match.flatMap { try? JSONEncoder().encode($0) }
        case .achievement: achievement.flatMap { try? JSONEncoder().encode($0) }
        default: nil
        }
    }

    /// Obnoví formulář druhu z uloženého konceptu. Neznámý nebo poškozený formulář nechá prázdný.
    /// Fotky This or That doplní volající z `SocialDraftStore.optionPhotos(for:)`.
    mutating func restoreForm(_ data: Data?) {
        guard let data else { return }
        switch kind {
        case .poll: poll = try? JSONDecoder().decode(SocialPollDraft.self, from: data)
        case .quiz: quiz = try? JSONDecoder().decode(SocialQuizDraft.self, from: data)
        case .thisOrThat: thisOrThat = try? JSONDecoder().decode(SocialThisOrThatDraft.self, from: data)
        case .challenge: challenge = try? JSONDecoder().decode(SocialChallengeDraft.self, from: data)
        case .findOpponent: opponent = try? JSONDecoder().decode(SocialOpponentDraft.self, from: data)
        case .match: match = try? JSONDecoder().decode(SocialMatchCard.self, from: data)
        case .achievement: achievement = try? JSONDecoder().decode(SocialAchievement.self, from: data)
        default: break
        }
    }
}

/// Koncepty v `Application Support/SocialDrafts/{účet}/{id}/draft.json` a média vedle.
/// Každý účet má svou složku (podle id účtu); při přepnutí účtu se načtou jeho koncepty,
/// bez přihlášení žádné nejsou. Nejvýš 20 konceptů, při překročení se nejstarší smaže. Složka se nezálohuje.
@MainActor final class SocialDraftStore: ObservableObject {
    static let root = URL.applicationSupportDirectory.appending(path: "SocialDrafts", directoryHint: .isDirectory)

    static let shared = SocialDraftStore(root: root, accounts: DartiqoAccount.shared.$user.map { $0?.id }.eraseToAnyPublisher())

    /// Uložit koncept bez přihlášeného účtu nejde.
    struct NoAccount: Error {}

    static let limit = 20
    private static let manifest = "draft.json"

    /// Nejnovější první.
    @Published private(set) var drafts: [SocialSavedDraft] = []

    /// Složka konceptů aktuálního účtu (nil = nikdo nepřihlášený).
    private(set) var directory: URL?
    private let files = FileManager.default
    private var accountWatch: AnyCancellable?

    /// Pevná složka (testy).
    init(directory: URL) {
        self.directory = directory
        drafts = loadAll()
    }

    /// Složka podle přihlášeného účtu: `root/{id účtu}`. Při každé změně účtu se přepne.
    init(root: URL, accounts: AnyPublisher<Int?, Never>) {
        accountWatch = accounts
            .removeDuplicates()
            .sink { [weak self] account in
                self?.switchTo(account.map { Self.directory(forAccount: $0, in: root) })
            }
    }

    static func directory(forAccount id: Int, in root: URL) -> URL {
        root.appending(path: "\(id)", directoryHint: .isDirectory)
    }

    private func switchTo(_ directory: URL?) {
        self.directory = directory
        drafts = loadAll()
    }

    // MARK: Ukládání

    /// Uloží koncept i s médii. Stejné id přepíše dřívější verzi: nejdřív se zapíšou nové soubory
    /// a `draft.json`, pak se smažou soubory, na které už nic neukazuje.
    /// Videa se do složky konceptu kopírují, takže úklid dočasných souborů composeru koncept nerozbije.
    /// `optionPhotos` jsou fotky možností This or That (JPEG), ukládají se jako `option-{i}.jpg`.
    func save(_ draft: SocialSavedDraft, items: [SocialDraftMedia], optionPhotos: [Data?] = []) throws {
        guard let directory, let folder = folder(draft.id) else { throw NoAccount() }
        try ensureDirectory(directory)
        try files.createDirectory(at: folder, withIntermediateDirectories: true)

        var written: [URL] = []
        do {
            var saved = draft
            saved.media = try items.map { item in
                switch item {
                case .photo(let data):
                    let name = "photo-\(UUID().uuidString).jpg"
                    try data.write(to: folder.appending(path: name), options: .atomic)
                    written.append(folder.appending(path: name))
                    return SocialSavedMedia(kind: .photo, file: name)
                case .video(let url, let durationMs, let poster):
                    let name = "video-\(UUID().uuidString).mp4"
                    try files.copyItem(at: url, to: folder.appending(path: name))
                    written.append(folder.appending(path: name))
                    let posterName = "poster-\(UUID().uuidString).jpg"
                    try poster.write(to: folder.appending(path: posterName), options: .atomic)
                    written.append(folder.appending(path: posterName))
                    return SocialSavedMedia(kind: .video, file: name, poster: posterName, durationMs: durationMs)
                case .moment(let id):
                    return SocialSavedMedia(kind: .moment, momentId: id)
                }
            }
            var optionFiles: [String] = []
            for (index, photo) in optionPhotos.enumerated() {
                guard let photo else { continue }
                let name = Self.optionFile(index)
                try photo.write(to: folder.appending(path: name), options: .atomic)
                written.append(folder.appending(path: name))
                optionFiles.append(name)
            }
            let encoder = JSONEncoder()
            try encoder.encode(saved).write(to: folder.appending(path: Self.manifest), options: .atomic)

            // Staré soubory z předchozího uložení stejného konceptu.
            let keep = Set(saved.media.flatMap { [$0.file, $0.poster].compactMap { $0 } } + optionFiles + [Self.manifest])
            for name in (try? files.contentsOfDirectory(atPath: folder.path)) ?? [] where !keep.contains(name) {
                try? files.removeItem(at: folder.appending(path: name))
            }

            drafts.removeAll { $0.id == saved.id }
            drafts.append(saved)
            drafts.sort { $0.updatedAt > $1.updatedAt }
            while drafts.count > Self.limit, let oldest = drafts.last {
                delete(oldest.id)
            }
        } catch {
            for url in written { try? files.removeItem(at: url) }
            throw error
        }
    }

    /// Média konceptu: fotky jako data, videa jako soubory ve složce konceptu. Chybějící soubory vynechá.
    func items(for draft: SocialSavedDraft) -> [SocialDraftMedia] {
        guard let folder = folder(draft.id) else { return [] }
        return draft.media.compactMap { media in
            switch media.kind {
            case .photo:
                guard let file = media.file, let data = try? Data(contentsOf: folder.appending(path: file)) else { return nil }
                return .photo(data)
            case .video:
                guard let file = media.file, let posterFile = media.poster,
                      files.fileExists(atPath: folder.appending(path: file).path),
                      let poster = try? Data(contentsOf: folder.appending(path: posterFile)) else { return nil }
                return .video(folder.appending(path: file), durationMs: media.durationMs ?? 0, poster: poster)
            case .moment:
                return media.momentId.map { .moment($0) }
            }
        }
    }

    /// Jen data fotek konceptu (v pořadí).
    func media(for draft: SocialSavedDraft) -> [Data] {
        items(for: draft).compactMap { if case .photo(let data) = $0 { data } else { nil } }
    }

    /// Média pro composer: videa se zkopírují do dočasné složky. Composer je po zavření
    /// i při odebrání z pásu maže a uložený koncept tak o své soubory nepřijde.
    func composerItems(for draft: SocialSavedDraft) -> [SocialDraftMedia] {
        items(for: draft).compactMap { item in
            guard case .video(let url, let durationMs, let poster) = item else { return item }
            let copy = files.temporaryDirectory.appending(path: "social-video-\(UUID().uuidString).mp4")
            guard (try? files.copyItem(at: url, to: copy)) != nil else { return nil }
            return .video(copy, durationMs: durationMs, poster: poster)
        }
    }

    /// Fotky možností This or That (vždy dvě položky, chybějící = nil).
    func optionPhotos(for draft: SocialSavedDraft) -> [Data?] {
        (0..<2).map { index in folder(draft.id).flatMap { try? Data(contentsOf: $0.appending(path: Self.optionFile(index))) } }
    }

    private static func optionFile(_ index: Int) -> String { "option-\(index).jpg" }

    func delete(_ id: UUID) {
        if let folder = folder(id) { try? files.removeItem(at: folder) }
        drafts.removeAll { $0.id == id }
    }

    // MARK: Soubory

    private func folder(_ id: UUID) -> URL? {
        directory?.appending(path: id.uuidString, directoryHint: .isDirectory)
    }

    /// Složka se vytvoří až při prvním uložení a nezálohuje se do iCloudu.
    private func ensureDirectory(_ directory: URL) throws {
        guard !files.fileExists(atPath: directory.path) else { return }
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var url = directory
        try? url.setResourceValues(values)
    }

    private func loadAll() -> [SocialSavedDraft] {
        guard let directory else { return [] }
        let decoder = JSONDecoder()
        let folders = (try? files.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        return folders
            .compactMap { folder in
                guard let data = try? Data(contentsOf: folder.appending(path: Self.manifest)) else { return nil }
                return try? decoder.decode(SocialSavedDraft.self, from: data)
            }
            .sorted { $0.updatedAt > $1.updatedAt }
    }
}
