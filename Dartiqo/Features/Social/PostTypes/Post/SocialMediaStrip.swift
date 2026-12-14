import SwiftUI
import AVFoundation
import CoreTransferable
import UniformTypeIdentifiers

/// Položka pásu: médium a jeho stálé id (pro pořadí, přetahování a animace).
struct SocialStripItem: Identifiable, Equatable {
    let id: UUID
    let media: SocialDraftMedia
}

/// Vodorovný pás náhledů médií (84 pt dlaždice). ✕ odebere, přetažením se mění pořadí,
/// video má odznak s délkou. Na konci je dlaždice + (dokud není plno).
struct SocialMediaStrip: View {
    let items: [SocialStripItem]
    /// Kolik médií se ještě načítá (ukážou se jako prázdné dlaždice).
    let loading: Int
    let canAdd: Bool
    let onAdd: () -> Void
    let onRemove: (UUID) -> Void
    /// Přesun položky `id` na místo položky `before`.
    let onMove: (_ id: UUID, _ before: UUID) -> Void
    /// Klepnutí na fotku otevře její úpravu (výřez, přiblížení, otočení).
    var onEdit: ((UUID) -> Void)? = nil

    @ObservedObject private var moments = MomentStore.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var target: UUID?

    static let tile: CGFloat = 84

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(items) { item in
                    tile(item)
                        .draggable(item.id.uuidString) {
                            thumbnail(item.media)
                                .frame(width: Self.tile, height: Self.tile)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .dropDestination(for: String.self) { dropped, _ in
                            guard let raw = dropped.first, let id = UUID(uuidString: raw), id != item.id else { return false }
                            onMove(id, item.id)
                            return true
                        } isTargeted: { inside in
                            target = inside ? item.id : (target == item.id ? nil : target)
                        }
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.8).combined(with: .opacity))
                }
                ForEach(0..<loading, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(.white.opacity(0.06))
                        .frame(width: Self.tile, height: Self.tile)
                        .overlay { ProgressView().tint(.white) }
                        .accessibilityLabel("Načítám médium")
                }
                if canAdd {
                    Button(action: onAdd) {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(.white.opacity(0.18), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                            .frame(width: Self.tile, height: Self.tile)
                            .overlay {
                                Image(systemName: "plus")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(Theme.brand)
                            }
                    }
                    .buttonStyle(SocialTileStyle())
                    .accessibilityLabel("Přidat fotky nebo videa")
                }
            }
            .padding(.vertical, 2)
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.35, dampingFraction: 0.82), value: items.map(\.id))
    }

    private func tile(_ item: SocialStripItem) -> some View {
        thumbnail(item.media)
            .frame(width: Self.tile, height: Self.tile)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Theme.brand, lineWidth: target == item.id ? 2.5 : 0)
            }
            .overlay(alignment: .bottomLeading) { badge(item.media) }
            .overlay(alignment: .bottomTrailing) {
                if case .photo = item.media, onEdit != nil {
                    Image(systemName: "crop.rotate")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(.black.opacity(0.7), in: Circle())
                        .padding(5)
                        .allowsHitTesting(false)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .onTapGesture {
                if case .photo = item.media { onEdit?(item.id) }
            }
            .accessibilityAction(named: "Upravit fotku") {
                if case .photo = item.media { onEdit?(item.id) }
            }
            .overlay(alignment: .topTrailing) {
                Button { onRemove(item.id) } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(.black.opacity(0.7), in: Circle())
                        .overlay(Circle().strokeBorder(.white.opacity(0.2)))
                        .padding(5)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Odebrat")
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(label(item.media))
    }

    @ViewBuilder
    private func thumbnail(_ media: SocialDraftMedia) -> some View {
        switch media {
        case .photo(let data):
            SocialStripImage(data: data)
        case .video(_, _, let poster):
            SocialStripImage(data: poster)
        case .moment(let id):
            Color.white.opacity(0.06).overlay {
                if let moment = moments.moments.first(where: { $0.id == id }), let image = moments.thumbnail(moment) {
                    Image(uiImage: image).resizable().scaledToFill()
                }
            }
        }
    }

    @ViewBuilder
    private func badge(_ media: SocialDraftMedia) -> some View {
        switch media {
        case .video(_, let durationMs, _):
            Text(Self.duration(durationMs))
                .font(.system(size: 11, weight: .bold).monospacedDigit())
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(.black.opacity(0.65), in: Capsule())
                .padding(5)
        case .moment(let id):
            if let moment = moments.moments.first(where: { $0.id == id }) {
                MomentBadge(kind: moment.kind).padding(5)
            }
        case .photo:
            EmptyView()
        }
    }

    private func label(_ media: SocialDraftMedia) -> String {
        switch media {
        case .photo: "Fotka"
        case .video(_, let durationMs, _): "Video, \(Self.duration(durationMs))"
        case .moment: "Moment"
        }
    }

    /// „0:42“.
    static func duration(_ ms: Int) -> String {
        let seconds = Int((Double(ms) / 1000).rounded())
        return "\(seconds / 60):" + String(format: "%02d", seconds % 60)
    }
}

/// Náhled z JPEG dat, dekódovaný jen jednou.
private struct SocialStripImage: View {
    let data: Data
    @State private var image: UIImage?

    var body: some View {
        Color.white.opacity(0.06)
            .overlay {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                }
            }
            .task(id: data.count) {
                image = await Self.decode(data)
            }
    }

    @concurrent nonisolated private static func decode(_ data: Data) async -> UIImage? {
        UIImage(data: data)?.preparingThumbnail(of: CGSize(width: 200, height: 200))
    }
}

// MARK: - Načtení médií z galerie

/// Video z galerie jako soubor (kopie v dočasné složce appky).
nonisolated struct SocialPickedMovie: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let ext = received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension
            let copy = FileManager.default.temporaryDirectory.appending(path: "social-pick-\(UUID().uuidString).\(ext)")
            try FileManager.default.copyItem(at: received.file, to: copy)
            return Self(url: copy)
        }
    }
}

/// Příprava médií mimo hlavní vlákno: zmenšení fotek, kontrola a komprese videa, náhled videa.
nonisolated enum SocialMediaPrep {
    /// Server bere video nejvýš 60 s a 30 MB.
    static let maxVideoSeconds: Double = 60
    static let maxVideoBytes = 30 * 1024 * 1024

    enum Failure: Error {
        case tooLong, tooBig, failed
    }

    /// Fotka zmenšená na nejvýše 2048 px a jako JPEG (stejně jako dřív u jedné fotky).
    @concurrent static func photo(_ data: Data) async -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, 2048 / max(longest, 1))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return resized.jpegData(compressionQuality: 0.85)
    }

    /// Video: zkontroluje délku, převede do mp4 1280×720 a vytáhne náhled.
    /// Zdrojový soubor smaže; výsledek zůstane v dočasné složce, dokud ho composer nesmaže.
    @concurrent static func video(_ source: URL) async throws(Failure) -> SocialDraftMedia {
        defer { try? FileManager.default.removeItem(at: source) }
        let asset = AVURLAsset(url: source)
        guard let duration = try? await asset.load(.duration) else { throw .failed }
        let seconds = duration.seconds
        guard seconds.isFinite, seconds > 0 else { throw .failed }
        // Malá rezerva na zaokrouhlení délky z galerie.
        guard seconds <= maxVideoSeconds + 0.5 else { throw .tooLong }

        let output = try await export(asset, timeRange: nil)
        guard let poster = await poster(output) else {
            try? FileManager.default.removeItem(at: output)
            throw .failed
        }
        return .video(output, durationMs: Int((min(seconds, maxVideoSeconds) * 1000).rounded()), poster: poster)
    }

    /// Sdílený export videa do mp4 v dočasné složce, volitelně jen z časového úseku (Stories: 0–15 s).
    /// Nejdřív rychlý preset 1280×720. Ten ale datový tok neomezuje (detailní minuta ~56 MB),
    /// takže když je výsledek nad limitem, překóduje se s pevným tokem (~24 MB za minutu).
    /// Při chybě nechá po sobě čisto (zdroj nemaže).
    static func export(_ asset: AVURLAsset, timeRange: CMTimeRange?) async throws(Failure) -> URL {
        var output = temporaryVideoURL()
        guard let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPreset1280x720) else { throw .failed }
        session.shouldOptimizeForNetworkUse = true
        if let timeRange { session.timeRange = timeRange }
        do {
            try await session.export(to: output, as: .mp4)
        } catch {
            try? FileManager.default.removeItem(at: output)
            throw .failed
        }
        var size = fileSize(output)
        if size > maxVideoBytes {
            try? FileManager.default.removeItem(at: output)
            output = temporaryVideoURL()
            do {
                try await SocialVideoTranscoder.transcode(asset, to: output, timeRange: timeRange)
            } catch {
                try? FileManager.default.removeItem(at: output)
                throw .failed
            }
            size = fileSize(output)
        }
        guard size > 0 else {
            try? FileManager.default.removeItem(at: output)
            throw .failed
        }
        guard size <= maxVideoBytes else {
            try? FileManager.default.removeItem(at: output)
            throw .tooBig
        }
        return output
    }

    private static func temporaryVideoURL() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "social-video-\(UUID().uuidString).mp4")
    }

    private static func fileSize(_ url: URL) -> Int {
        (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
    }

    /// Snímek v daném čase (výchozí 0,1 s) jako JPEG, nejvýš 1280 px, otočený podle videa.
    static func poster(_ url: URL, at seconds: Double = 0.1) async -> Data? {
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 1280, height: 1280)
        guard let frame = try? await generator.image(at: CMTime(seconds: seconds, preferredTimescale: 600)).image else { return nil }
        return UIImage(cgImage: frame).jpegData(compressionQuality: 0.8)
    }

    /// Smaže dočasné soubory videí (po odebrání z pásu nebo zavření composeru).
    static func deleteFiles(_ media: [SocialDraftMedia]) {
        for case .video(let url, _, _) in media where url.path.hasPrefix(FileManager.default.temporaryDirectory.path) {
            try? FileManager.default.removeItem(at: url)
        }
    }
}
