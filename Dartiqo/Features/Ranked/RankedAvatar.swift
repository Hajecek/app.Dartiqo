import SwiftUI

/// Profilová fotka hráče v žebříčcích rankedu. Když fotku nemá, ukáže iniciály v barvě ligy.
/// Tvoje fotka se bere z profilu v telefonu, ostatní se stáhnou ze serveru a drží v paměti.
struct RankedAvatar: View {
    var name: String
    var photo: String?
    var you = false
    var league: RankedLeague
    var size: CGFloat = 40
    /// Barevný kroužek kolem fotky (stupně vítězů).
    var ring: Color?

    @EnvironmentObject private var store: AppStore
    @State private var data: Data?

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Circle().fill(league.style.mid.opacity(0.35))
                Text(initials)
                    .font(.system(size: size * 0.36, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay {
            Circle().strokeBorder(ring ?? league.style.light.opacity(0.3), lineWidth: ring == nil ? 1 : max(2, size * 0.05))
        }
        .task(id: photo) { await load() }
        .accessibilityHidden(true)
    }

    private var image: UIImage? {
        if you, let mine = store.profile?.photoJPEG, let image = UIImage(data: mine) { return image }
        return (data ?? photo.flatMap { RankedPhotoCache.shared.cached($0) }).flatMap(UIImage.init(data:))
    }

    private var initials: String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
    }

    private func load() async {
        guard let photo, !(you && store.profile?.photoJPEG != nil) else { return }
        data = await RankedPhotoCache.shared.load(photo)
    }
}

/// Stažené fotky podle cesty na serveru. Cesta nese revizi profilu, takže nová fotka má nový klíč.
@MainActor
final class RankedPhotoCache {
    static let shared = RankedPhotoCache()

    private var photos: [String: Data] = [:]
    private var running: [String: Task<Data?, Never>] = [:]

    func cached(_ path: String) -> Data? {
        guard let data = photos[path], !data.isEmpty else { return nil }
        return data
    }

    func load(_ path: String) async -> Data? {
        if let data = photos[path] { return data.isEmpty ? nil : data }
        if let task = running[path] { return await task.value }
        let task = Task { await DartiqoAccount.shared.api?.downloadImage(path) }
        running[path] = task
        let data = await task.value
        running[path] = nil
        // Prázdná data si pamatují nedostupnou fotku, ať se nestahuje znovu.
        photos[path] = data ?? Data()
        return data
    }
}
