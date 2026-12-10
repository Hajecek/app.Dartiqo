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

    init() { load() }

    func videoURL(_ moment: Moment) -> URL { Self.folder.appendingPathComponent(moment.videoFile) }
    func thumbnailURL(_ moment: Moment) -> URL? { moment.thumbnailFile.map { Self.folder.appendingPathComponent($0) } }
    func thumbnail(_ moment: Moment) -> UIImage? { thumbnailURL(moment).flatMap { UIImage(contentsOfFile: $0.path) } }

    func count(forMatch id: UUID) -> Int { moments.filter { $0.matchID == id }.count }

    func add(_ moment: Moment) {
        moments.insert(moment, at: 0)
        save()
        justSaved = moment
    }

    func updateComment(_ id: UUID, to comment: String) {
        guard let index = moments.firstIndex(where: { $0.id == id }), moments[index].comment != comment else { return }
        moments[index].comment = comment
        save()
    }

    func delete(_ moment: Moment) {
        moments.removeAll { $0.id == moment.id }
        try? FileManager.default.removeItem(at: videoURL(moment))
        if let thumb = thumbnailURL(moment) { try? FileManager.default.removeItem(at: thumb) }
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let list = try? JSONDecoder().decode([Moment].self, from: data) else { return }
        // Moment bez videa (smazaného nebo nedopsaného) v galerii nemá co dělat.
        moments = list.filter { FileManager.default.fileExists(atPath: videoURL($0).path) }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(moments) else { return }
        try? data.write(to: indexURL, options: .atomic)
    }
}
