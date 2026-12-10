import Foundation
import Combine
import UIKit

/// Jeden uložený Moment: krátké video obrazovky ze zápasu přes kameru a popis, kdy vzniklo.
struct Moment: Codable, Identifiable, Equatable {
    var id = UUID()
    var createdAt = Date()
    var kind: MomentKind
    var comment: String
    var matchID: UUID
    /// Např. „501 · Michal vs Bot 5“.
    var matchTitle: String
    var matchStartedAt: Date
    var playerName: String
    var leg: Int
    var set: Int?
    var visitInLeg: Int
    var credited: Int
    var remaining: Int
    var darts: [String]
    /// Stav zápasu po kole, např. „2 : 1“.
    var score: String
    var duration: Double
    var videoFile: String
    var thumbnailFile: String?

    /// Kdy v zápase to bylo, lidsky.
    var whenInMatch: String {
        var parts: [String] = []
        if let set { parts.append("Set \(set)") }
        parts.append("Leg \(leg)")
        parts.append("\(visitInLeg). kolo")
        return parts.joined(separator: " · ")
    }
}

/// Galerie Moments. Videa leží v Application Support/Moments, seznam v moments.json vedle nich.
@MainActor
final class MomentStore: ObservableObject {
    static let shared = MomentStore()

    @Published private(set) var moments: [Moment] = []
    /// Poslední právě uložený Moment, pro krátké oznámení v zápase.
    @Published var justSaved: Moment?

    static let enabledKey = "momentsEnabled"
    static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    nonisolated static var folder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let url = base.appendingPathComponent("Moments", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
    private var indexURL: URL { Self.folder.appendingPathComponent("moments.json") }
    private var syncURL: URL { Self.folder.appendingPathComponent("sync.json") }

    /// Co ještě musí na web: Moments s upraveným komentářem a smazané Moments.
    private struct SyncState: Codable {
        var dirty: Set<UUID> = []
        var deletes: Set<UUID> = []
    }
    private var sync = SyncState()

    /// Zavolá se po každé změně galerie; aplikace podle toho pošle Moments na web.
    var onChange: (() -> Void)?

    var pendingDeletes: Set<UUID> { sync.deletes }
    func needsDetails(_ id: UUID) -> Bool { sync.dirty.contains(id) }

    init() { load() }

    func videoURL(_ moment: Moment) -> URL { Self.folder.appendingPathComponent(moment.videoFile) }
    func thumbnailURL(_ moment: Moment) -> URL? { moment.thumbnailFile.map { Self.folder.appendingPathComponent($0) } }
    func thumbnail(_ moment: Moment) -> UIImage? { thumbnailURL(moment).flatMap { UIImage(contentsOfFile: $0.path) } }

    func count(forMatch id: UUID) -> Int { moments.filter { $0.matchID == id }.count }

    func add(_ moment: Moment) {
        moments.insert(moment, at: 0)
        save()
        justSaved = moment
        onChange?()
    }

    func updateComment(_ id: UUID, to comment: String) {
        guard let index = moments.firstIndex(where: { $0.id == id }), moments[index].comment != comment else { return }
        moments[index].comment = comment
        sync.dirty.insert(id)
        save()
        onChange?()
    }

    func delete(_ moment: Moment) {
        moments.removeAll { $0.id == moment.id }
        try? FileManager.default.removeItem(at: videoURL(moment))
        if let thumb = thumbnailURL(moment) { try? FileManager.default.removeItem(at: thumb) }
        sync.dirty.remove(moment.id)
        sync.deletes.insert(moment.id)
        save()
        onChange?()
    }

    /// Server má údaje Momentu. Komentář změněný mezitím zůstane k odeslání.
    func detailsSynced(_ id: UUID, comment: String) {
        guard sync.dirty.contains(id), moments.first(where: { $0.id == id })?.comment == comment else { return }
        sync.dirty.remove(id)
        save()
    }

    func deleteSynced(_ id: UUID) {
        guard sync.deletes.remove(id) != nil else { return }
        save()
    }

    /// Moment stažený z webu (po přeinstalaci). Video už leží ve složce.
    func restore(_ moment: Moment) {
        guard !moments.contains(where: { $0.id == moment.id }), !sync.deletes.contains(moment.id),
              FileManager.default.fileExists(atPath: videoURL(moment).path) else { return }
        moments.append(moment)
        moments.sort { $0.createdAt > $1.createdAt }
        save()
    }

    private func load() {
        if let data = try? Data(contentsOf: syncURL), let state = try? JSONDecoder().decode(SyncState.self, from: data) {
            sync = state
        }
        guard let data = try? Data(contentsOf: indexURL),
              let list = try? JSONDecoder().decode([Moment].self, from: data) else { return }
        // Moment bez videa (smazaného nebo nedopsaného) v galerii nemá co dělat.
        moments = list.filter { FileManager.default.fileExists(atPath: videoURL($0).path) }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(moments) else { return }
        try? data.write(to: indexURL, options: .atomic)
        if let state = try? JSONEncoder().encode(sync) {
            try? state.write(to: syncURL, options: .atomic)
        }
    }
}
