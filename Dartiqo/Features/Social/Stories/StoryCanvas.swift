import AVFoundation
import Combine
import SwiftUI

// MARK: - Geometrie

/// Rozložení plátna 1080 × 1920 v zadaném prostoru. Autor (builder) i divák (přehrávač)
/// používají tuhle geometrii, takže vrstvy sedí stejně na každé obrazovce.
struct StoryCanvasGeometry: Equatable {
    static let size = CGSize(width: 1080, height: 1920)

    /// Nejmenší 9:16 obdélník, který `container` celý pokryje (aspect fill), vystředěný.
    /// Co přečnívá, ořízne obrazovka, takže `x` nebo `y` může být záporné.
    var frame: CGRect
    /// Poměr zobrazené šířky plátna k 1080.
    var k: CGFloat

    init(container: CGSize) {
        let scale = max(container.width / Self.size.width, container.height / Self.size.height)
        let width = Self.size.width * scale
        let height = Self.size.height * scale
        frame = CGRect(
            x: (container.width - width) / 2,
            y: (container.height - height) / 2,
            width: width,
            height: height
        )
        k = width / Self.size.width
    }

    /// Část plátna v bodech plátna 1080 × 1920, kterou je na obrazovce vidět.
    var visibleRect: CGRect {
        guard k > 0 else { return .zero }
        let container = CGRect(x: 0, y: 0, width: frame.width + 2 * frame.minX, height: frame.height + 2 * frame.minY)
        let visible = container.intersection(frame)
        return CGRect(
            x: (visible.minX - frame.minX) / k,
            y: (visible.minY - frame.minY) / k,
            width: visible.width / k,
            height: visible.height / k
        )
    }

    /// Nejužší dnešní iPhone (poměr ~19.5:9). Na něm aspect fill ukáže z plátna nejméně do stran.
    static let narrowestPhone = CGSize(width: 402, height: 874)

    /// Část plátna (body plátna), kterou vidí každý dnešní iPhone; co je mimo, může být jinde oříznuté.
    static let safeZone = StoryCanvasGeometry(container: narrowestPhone).visibleRect

    /// Nejširší zalomení textu, které se i s podkladem vejde do `safeZone`.
    static let maxSafeTextWidth = safeZone.width - 2 * StoryCanvasMetrics.textPadding

    /// Nejširší kapsle nálepky (včetně odsazení), aby se vešla do `safeZone`.
    static let maxStickerWidth = safeZone.width

    /// Střed vrstvy v lokálních souřadnicích plátna (počátek v levém horním rohu plátna,
    /// který může ležet mimo obrazovku).
    func point(x: Double, y: Double) -> CGPoint {
        CGPoint(x: frame.width * x, y: frame.height * y)
    }

    /// Střed vrstvy na plátně; `scale` a `rotation` se kolem něj otáčí a zvětšují.
    func center(of layer: SocialStoryLayer) -> CGPoint {
        point(x: layer.x, y: layer.y)
    }
}

extension View {
    /// Umístí hotovou vrstvu na plátno: otočení, zvětšení a pozice středu.
    /// Používá ho přehrávač (`StoryCanvas`) i builder, aby vrstvy seděly stejně.
    func storyPlacement(_ layer: SocialStoryLayer, in geometry: StoryCanvasGeometry) -> some View {
        rotationEffect(.radians(layer.rotation))
            .scaleEffect(layer.scale)
            .position(geometry.center(of: layer))
    }
}

/// Rozměry v bodech plátna 1080 × 1920, sdílí je builder.
enum StoryCanvasMetrics {
    static let stickerFont: CGFloat = 52
    static let stickerHeight: CGFloat = 96
    static let emojiSize: CGFloat = 170
    /// Vodorovné i svislé odsazení podkladu textu.
    static let textPadding: CGFloat = 24
    /// Vodorovné odsazení obsahu nálepky v kapsli.
    static let stickerPadding: CGFloat = 36
    /// Zaoblení podkladu textu.
    static let textCornerRadius: CGFloat = 20

    // Karty nálepek Dartiqo (šířka včetně odsazení, vejde se do `StoryCanvasGeometry.safeZone`).
    static let matchCardWidth: CGFloat = 760
    static let achievementCardWidth: CGFloat = 680
    static let cardPadding: CGFloat = 36
    static let cardCornerRadius: CGFloat = 44
    static let cardSpacing: CGFloat = 18
    /// Ikona terče u zápasu, symbol u úspěchu.
    static let cardIconSize: CGFloat = 64
    static let cardEmblemSize: CGFloat = 132
    static let cardLabelFont: CGFloat = 28
    static let cardTitleFont: CGFloat = 40
    static let cardNameFont: CGFloat = 44
    static let cardScoreFont: CGFloat = 56
    static let cardStatFont: CGFloat = 30
    static let cardValueFont: CGFloat = 60
}

extension Color {
    /// `#RRGGBB` na barvu, cokoli jiného je nil.
    init?(storyHex: String) {
        guard let (r, g, b) = Self.storyRGB(storyHex) else { return nil }
        self.init(red: r, green: g, blue: b)
    }

    /// Složky 0–1 z `#RRGGBB`.
    static func storyRGB(_ hex: String) -> (Double, Double, Double)? {
        guard hex.count == 7, hex.hasPrefix("#"), let value = UInt32(hex.dropFirst(), radix: 16) else { return nil }
        return (
            Double((value >> 16) & 0xFF) / 255,
            Double((value >> 8) & 0xFF) / 255,
            Double(value & 0xFF) / 255
        )
    }
}

// MARK: - Plátno

enum StoryBackgroundSource: Equatable {
    case remote(SocialStoryBackground)
    /// Pozadí rozepsané Story v builderu.
    case local(StoryLocalBackground)
}

/// Pozadí v builderu, ještě před přípravou a nahráním.
enum StoryLocalBackground: Equatable {
    case gradient(String)
    /// Fotka umístěná podle `framing` (body plátna 1080 × 1920), plátno ji ořízne.
    case photo(UIImage, StoryPhotoFraming)
    /// Připravené video, hraje ztlumené ve smyčce a vyplní plátno.
    case video(URL)
}

/// Sdílené vykreslení Story: pozadí a vrstvy na plátně 9:16, které vyplní celý prostor
/// (aspect fill); co přečnívá do stran, se ořízne.
struct StoryCanvas: View {
    var background: StoryBackgroundSource
    var layers: [SocialStoryLayer]
    /// Video hraje (true) nebo stojí (false).
    var playing: Bool = true
    /// True = pozadí je načtené, false = chyba.
    var onMediaReady: (Bool) -> Void = { _ in }
    /// Aktivace vrstvy s akcí přes VoiceOver. Dotyky vrstvy nechytají, klepnutí řeší
    /// volající přes `hitLayer` z velikostí (`onLayerSizes`) a rámu plátna (`onFrame`).
    var onTapLayer: ((SocialStoryLayer) -> Void)? = nil
    /// Rozměry vrstev (`layer.id`) před otočením a zvětšením, v bodech obrazovky.
    var onLayerSizes: (([String: CGSize]) -> Void)? = nil
    /// Rám celého prostoru plátna v globálních souřadnicích.
    var onFrame: ((CGRect) -> Void)? = nil

    @State private var layerSizes: [String: CGSize] = [:]

    var body: some View {
        GeometryReader { proxy in
            let geometry = StoryCanvasGeometry(container: proxy.size)
            ZStack {
                switch background {
                case .remote(let remote):
                    StoryBackgroundView(background: remote, k: geometry.k, playing: playing, onMediaReady: onMediaReady)
                case .local(let local):
                    StoryLocalBackgroundView(background: local, k: geometry.k, playing: playing, onMediaReady: onMediaReady)
                }
                ForEach(Self.drawOrder(layers)) { layer in
                    if case .unsupported = layer.content {
                        EmptyView()
                    } else {
                        StoryLayerView(layer: layer, k: geometry.k, onTap: tapHandler(for: layer), passive: true)
                            // Velikost před umístěním: `position` by vrstvu roztáhla na celé plátno.
                            .onGeometryChange(for: CGSize.self, of: \.size) { size in
                                layerSizes[layer.id] = size
                            }
                            .storyPlacement(layer, in: geometry)
                    }
                }
            }
            .frame(width: geometry.frame.width, height: geometry.frame.height)
            .clipped()
            .position(x: geometry.frame.midX, y: geometry.frame.midY)
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
        .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { frame in
            onFrame?(frame)
        }
        .onChange(of: layerSizes, initial: true) { _, sizes in onLayerSizes?(sizes) }
        .background(Color.black)
    }

    /// Klepnutí mají jen vrstvy s akcí (`StoryLayerAction`), a to když je hlídač nastaven.
    /// Autor tu na rozhodnutí nemá vliv (`playWithMe` má akci vždy), proto prázdné id.
    private func tapHandler(for layer: SocialStoryLayer) -> (() -> Void)? {
        guard let onTapLayer, StoryLayerAction.of(layer, authorPublicId: "") != .none else { return nil }
        return { onTapLayer(layer) }
    }

    /// Pořadí kreslení: nižší `z` dřív, poslední je nahoře.
    static func drawOrder(_ layers: [SocialStoryLayer]) -> [SocialStoryLayer] {
        layers.sorted { $0.z < $1.z }
    }

    /// Nejvyšší vrstva s akcí pod bodem `point` (lokální souřadnice plátna jako `geometry.center`).
    /// Obrací `storyPlacement`: posun na střed, pak zvětšení a otočení, a porovná s půlkou rozměru.
    /// Vrstva bez změřené velikosti se přeskočí.
    static func hitLayer(
        at point: CGPoint,
        layers: [SocialStoryLayer],
        sizes: [String: CGSize],
        geometry: StoryCanvasGeometry
    ) -> SocialStoryLayer? {
        for layer in drawOrder(layers).reversed() {
            guard StoryLayerAction.of(layer, authorPublicId: "") != .none,
                  let size = sizes[layer.id], layer.scale > 0 else { continue }
            let center = geometry.center(of: layer)
            let dx = (point.x - center.x) / layer.scale
            let dy = (point.y - center.y) / layer.scale
            // `rotationEffect` otáčí po směru hodin (osa y dolů); zpět o -rotation.
            let cosine = cos(layer.rotation)
            let sine = sin(layer.rotation)
            let localX = dx * cosine + dy * sine
            let localY = -dx * sine + dy * cosine
            if abs(localX) <= size.width / 2, abs(localY) <= size.height / 2 { return layer }
        }
        return nil
    }
}

/// Jemné ztmavení pod horní a dolní lištou (přehrávač i builder), aby lišty byly čitelné
/// i na světlém pozadí. Leží přes celou obrazovku a dotyky propouští.
struct StoryScrims: View {
    static let height: CGFloat = 140

    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [Color.black.opacity(0.45), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: Self.height)
            Spacer(minLength: 0)
            LinearGradient(colors: [.clear, Color.black.opacity(0.45)], startPoint: .top, endPoint: .bottom)
                .frame(height: Self.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Pozadí

private struct StoryBackgroundView: View {
    var background: SocialStoryBackground
    var k: CGFloat
    var playing: Bool
    var onMediaReady: (Bool) -> Void

    var body: some View {
        switch background.kind {
        case .gradient:
            // Nový klíč návrhu i starý klíč přechodu; neznámý dá výchozí návrh.
            StoryBackgroundDesignView(design: .resolve(background.gradient ?? ""), k: k, animated: playing)
                .task(id: background) { onMediaReady(true) }
        case .photo:
            StoryRemoteImage(path: background.mediaUrl, onResult: onMediaReady)
        case .video:
            StoryVideoBackground(background: background, playing: playing, onMediaReady: onMediaReady)
        }
    }
}

/// Obrázek ze serveru vyplní plátno a ořízne se. Dekóduje se jednou v úloze, ne v `body`.
private struct StoryRemoteImage: View {
    var path: String?
    var onResult: ((Bool) -> Void)?
    @State private var image: UIImage?

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                }
            }
            .clipped()
            .task(id: path) {
                // Nová cesta: starý obrázek pryč a po zrušení úlohy už nic nezapisovat.
                image = nil
                guard let path else {
                    onResult?(false)
                    return
                }
                let data: Data?
                if let cached = SocialMediaCache.shared.cachedImage(path: path) {
                    data = cached
                } else {
                    data = await SocialMediaCache.shared.image(path: path)
                }
                let decoded = await Self.decode(data)
                guard !Task.isCancelled else { return }
                image = decoded
                onResult?(decoded != nil)
            }
    }

    /// JPEG se rozbalí mimo hlavní vlákno a připraví k vykreslení.
    private static func decode(_ data: Data?) async -> UIImage? {
        guard let data, let image = UIImage(data: data) else { return nil }
        return await image.byPreparingForDisplay() ?? image
    }
}

/// Video: nejdřív poster, po `.readyToPlay` hraje přehrávač přes něj.
/// Když se video do `loadTimeout` nenačte, hlásí chybu (Story se po chvíli přeskočí).
private struct StoryVideoBackground: View {
    static let loadTimeout: Duration = .seconds(10)

    var background: SocialStoryBackground
    var playing: Bool
    var onMediaReady: (Bool) -> Void
    @State private var player: AVPlayer?
    @State private var ready = false

    var body: some View {
        ZStack {
            if let poster = background.posterUrl, background.hasPoster {
                StoryRemoteImage(path: poster)
            }
            if let player {
                StoryPlayerLayer(player: player)
                    .opacity(ready ? 1 : 0)
            }
        }
        .task(id: background) { await load() }
        .onChange(of: playing) { _, _ in sync() }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }

    private func load() async {
        // Předchozí přehrávač pryč dřív, než se začne nové video.
        player?.pause()
        player = nil
        ready = false
        guard let path = background.mediaUrl, let api = SocialAPI(), let url = api.mediaURL(path) else {
            guard !Task.isCancelled else { return }
            onMediaReady(false)
            return
        }
        let asset = AVURLAsset(url: url, options: ["AVURLAssetHTTPHeaderFieldsKey": api.mediaHeaders])
        let item = AVPlayerItem(asset: asset)
        let avPlayer = AVPlayer(playerItem: item)
        SocialVideoAudio.prepare(withSound: true)
        player = avPlayer
        sync()
        // Kdo dřív: stav položky, nebo časový limit. nil = úloha zrušena (nová Story, zavření).
        let result = await KVOStream.first(within: Self.loadTimeout, timeout: false) {
            await StoryVideoReadiness.wait(for: item)
        }
        guard !Task.isCancelled, let result else { return }
        if result {
            ready = true
            onMediaReady(true)
        } else {
            // Uvízlé načítání už dál nestahovat.
            avPlayer.replaceCurrentItem(with: nil)
            onMediaReady(false)
        }
    }

    private func sync() {
        if playing { player?.play() } else { player?.pause() }
    }
}

/// Čekání na připravenost videa (ze serveru i z telefonu) a hlídání selhání smyčky.
/// Stav se čte přes `KVOStream`: `publisher(for:).values` změnu na `.readyToPlay` ztrácí.
enum StoryVideoReadiness {
    /// true = `.readyToPlay`, false = `.failed`, nil = úloha zrušena.
    static func wait(for item: AVPlayerItem) async -> Bool? {
        for await status in KVOStream.values(item, \.status) {
            switch status {
            case .readyToPlay: return true
            case .failed: return false
            default: continue
            }
        }
        return nil
    }

    /// První položka, kterou looper zařadí do fronty, a její stav. Bez limitu čeká, dokud položka nepřijde.
    static func wait(forFirstItemOf queue: AVQueuePlayer) async -> Bool? {
        for await item in KVOStream.values(queue, \.currentItem) {
            if let item { return await wait(for: item) }
        }
        return nil
    }

    /// true, jakmile smyčka selže (`AVPlayerLooper.status` nebo první položka `.failed`).
    /// Video, které hraje, se hlídá dál; nil = úloha zrušena.
    static func failure(of looper: AVPlayerLooper, queue: AVQueuePlayer) async -> Bool? {
        await withTaskGroup(of: Bool?.self) { group in
            group.addTask { @MainActor in
                for await status in KVOStream.values(looper, \.status) where status == .failed { return true }
                return nil
            }
            group.addTask { @MainActor in
                // Připravená položka selhání nehlásí; o pozdější chybě rozhodne looper.
                await wait(forFirstItemOf: queue) == false ? true : nil
            }
            for await result in group where result == true {
                group.cancelAll()
                return true
            }
            return nil
        }
    }
}

// MARK: - Lokální pozadí (builder)

private struct StoryLocalBackgroundView: View {
    var background: StoryLocalBackground
    var k: CGFloat
    var playing: Bool
    var onMediaReady: (Bool) -> Void

    var body: some View {
        switch background {
        case .gradient(let key):
            StoryBackgroundDesignView(design: .resolve(key), k: k, animated: playing)
                .task(id: key) { onMediaReady(true) }
        case .photo(let image, let framing):
            StoryLocalPhoto(image: image, framing: framing, k: k, onMediaReady: onMediaReady)
        case .video(let url):
            StoryLocalVideo(url: url, playing: playing, onMediaReady: onMediaReady)
        }
    }
}

/// Fotka z telefonu: kreslí se do `drawRect × k`, přesah ořízne plátno.
/// Pro vykreslení se připraví jednou v úloze, ne v `body`.
private struct StoryLocalPhoto: View {
    var image: UIImage
    var framing: StoryPhotoFraming
    var k: CGFloat
    var onMediaReady: (Bool) -> Void
    @State private var prepared: UIImage?
    @State private var backdrop: UIImage?

    var body: some View {
        let rect = framing.drawRect(imageSize: image.size)
        let fills = framing.fills(imageSize: image.size)
        Color.clear
            .overlay {
                // Za menší fotkou rozmazaná kopie (stejně jako ve výsledné Story).
                if !fills, let backdrop {
                    let size = StoryPhotoBackdrop.coverSize(backdrop.size, rotation: framing.rotation)
                    Image(uiImage: backdrop)
                        .resizable()
                        .frame(width: size.width * k, height: size.height * k)
                        .rotationEffect(.degrees(framing.rotation))
                }
            }
            .overlay(alignment: .topLeading) {
                if let prepared {
                    Image(uiImage: prepared)
                        .resizable()
                        .frame(width: rect.width * k, height: rect.height * k)
                        .rotationEffect(.degrees(framing.rotation))
                        .offset(x: rect.minX * k, y: rect.minY * k)
                }
            }
            .clipped()
            .task(id: ObjectIdentifier(image)) {
                prepared = nil
                backdrop = nil
                let ready = await image.byPreparingForDisplay() ?? image
                guard !Task.isCancelled else { return }
                prepared = ready
                onMediaReady(true)
                let blurred = await StoryPhotoBackdrop.make(image)
                guard !Task.isCancelled else { return }
                backdrop = blurred
            }
    }
}

/// Video z telefonu: ztlumené, ve smyčce, vyplní plátno na střed.
private struct StoryLocalVideo: View {
    var url: URL
    var playing: Bool
    var onMediaReady: (Bool) -> Void
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?

    var body: some View {
        ZStack {
            if let player {
                StoryPlayerLayer(player: player)
            }
        }
        .task(id: url) { await load() }
        .onChange(of: playing) { _, _ in sync() }
        .onDisappear {
            player?.pause()
            looper = nil
            player = nil
        }
    }

    private func load() async {
        player?.pause()
        looper = nil
        player = nil
        let item = AVPlayerItem(url: url)
        let queue = AVQueuePlayer()
        queue.isMuted = true
        looper = AVPlayerLooper(player: queue, templateItem: item)
        player = queue
        sync()
        // Lokální soubor: čeká se na stav první položky smyčky (rozbitý soubor = chyba).
        // Když looper nic nezařadí, limit čekání ukončí jako chybu.
        let result = await KVOStream.first(within: Self.loadTimeout, timeout: false) {
            await StoryVideoReadiness.wait(forFirstItemOf: queue)
        }
        guard !Task.isCancelled, let result else { return }
        onMediaReady(result)
    }

    /// Lokální soubor je připravený za zlomek sekundy; delší čekání je chyba.
    private static let loadTimeout: Duration = .seconds(10)

    private func sync() {
        if playing { player?.play() } else { player?.pause() }
    }
}

/// Vrstva přehrávače bez ovládacích prvků, video vyplní plátno.
private struct StoryPlayerLayer: UIViewRepresentable {
    var player: AVPlayer

    final class View: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }

    func makeUIView(context: Context) -> View {
        let view = View()
        view.playerLayer.videoGravity = .resizeAspectFill
        view.playerLayer.player = player
        return view
    }

    func updateUIView(_ view: View, context: Context) {
        if view.playerLayer.player !== player { view.playerLayer.player = player }
    }
}

// MARK: - Náhled

#Preview {
    func layer(_ id: String, _ y: Double, _ content: SocialStoryLayer.Content, z: Int = 0) -> SocialStoryLayer {
        SocialStoryLayer(id: id, x: 0.5, y: y, scale: 1, rotation: 0, z: z, variant: .light, content: content)
    }
    return StoryCanvas(
        background: .remote(SocialStoryBackground(kind: .gradient, gradient: "rings.coral-prism.flow", hasPoster: false)),
        layers: [
            layer("t", 0.12, .text(SocialStoryText(text: "Dnes padla 180", font: .bold, color: "#FFFFFF", background: .translucent, align: .center, size: 80, width: 800))),
            layer("m", 0.24, .mention(username: "hajecek", publicId: "abc")),
            layer("h", 0.34, .hashtag("darts")),
            layer("l", 0.44, .location(SocialLocation(name: "Praha"))),
            layer("c", 0.54, .time(.now)),
            layer("e", 0.66, .emoji("🎯")),
            layer("p", 0.8, .playWithMe),
        ]
    )
    .ignoresSafeArea()
}
