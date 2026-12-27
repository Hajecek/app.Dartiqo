import SwiftUI
import AVKit
import Combine

extension EnvironmentValues {
    /// Náhled v composeru: lokální obrázky médií podle pozice (fotka, nebo plakát videa).
    /// Na serveru médium ještě není, karusel tak kreslí data z draftu.
    @Entry var socialLocalMedia: [Int: Data] = [:]
    /// Ukázka `-socialDemo`: videa v karuselu ze souboru místo ze serveru.
    @Entry var socialLocalVideo: URL? = nil
}

/// Média příspěvku `post`: stránky s tečkami. Výška podle první položky (4:5 až 1,91:1),
/// video hraje ztlumené jen když je karta vidět a stránka vybraná.
struct SocialPostMediaCarousel: View {
    var postID: String
    var media: [SocialMedia]
    /// Dvojklik na fotku předá kartě (lajk).
    var onDoubleTap: ((CGPoint) -> Void)? = nil
    @State private var page = 0
    @State private var visible = false

    /// Poměr stran stránky podle první položky, omezený na 4:5 až 1,91:1.
    static func aspect(of item: SocialMedia?) -> CGFloat {
        guard let item, let width = item.width, let height = item.height, width > 0, height > 0 else {
            return item?.type == .moment ? 16 / 10 : 1
        }
        return min(max(CGFloat(width) / CGFloat(height), 4 / 5), 1.91)
    }

    private var items: [SocialMedia] { media.sorted { $0.position < $1.position } }

    var body: some View {
        let items = items
        Color.white.opacity(0.05)
            .aspectRatio(Self.aspect(of: items.first), contentMode: .fit)
            .overlay {
                TabView(selection: $page) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        SocialMediaPage(postID: postID, item: item, active: visible && page == index, onDoubleTap: onDoubleTap)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: items.count > 1 ? .always : .never))
            }
            .overlay(alignment: .topTrailing) {
                if items.count > 1 {
                    Text("\(page + 1)/\(items.count)")
                        .font(.system(size: 12, weight: .bold).monospacedDigit())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .frame(height: 24)
                        .background(.black.opacity(0.5), in: Capsule())
                        .padding(10)
                        .contentTransition(.numericText())
                        .animation(.snappy, value: page)
                        .accessibilityHidden(true)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .onScrollVisibilityChange(threshold: 0.6) { visible = $0 }
            .onDisappear { visible = false }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(items.count > 1 ? "Média, \(items.count) položky" : "Médium")
    }
}

/// Jedna stránka karuselu podle typu média.
private struct SocialMediaPage: View {
    var postID: String
    var item: SocialMedia
    var active: Bool
    var onDoubleTap: ((CGPoint) -> Void)?
    @Environment(\.socialLocalMedia) private var local

    var body: some View {
        switch item.type {
        case .photo:
            SocialMediaPhoto(path: item.url, local: local[item.position], onDoubleTap: onDoubleTap)
        case .video:
            SocialMediaVideo(item: item, poster: local[item.position], active: active)
        case .moment:
            if let moment = item.moment {
                SocialMomentView(postID: postID, moment: moment, onDoubleTap: onDoubleTap, compact: true, thumbPath: item.thumbUrl, videoPath: item.url)
            } else {
                Label("Moment", systemImage: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        case .unknown:
            SocialUnknownMediaTile()
        }
    }
}

/// Médium, které tahle verze appky neumí ukázat (novější druh ze serveru).
struct SocialUnknownMediaTile: View {
    static let message = "Tohle potřebuje novější Dartiqo"

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "sparkles.rectangle.stack")
                .font(.system(size: 26, weight: .semibold))
            Text(Self.message)
                .font(.system(size: 14, weight: .semibold))
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.white.opacity(0.6))
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white.opacity(0.04))
        .accessibilityElement(children: .combine)
    }
}

/// Obrázek média (fotka nebo náhled videa): z cesty na serveru, nebo lokální data v náhledu.
private struct SocialMediaImage: View {
    var path: String?
    var local: Data?
    @Binding var data: Data?

    var body: some View {
        Color.clear
            .overlay {
                if let data, let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                } else if path != nil {
                    ProgressView().tint(.white.opacity(0.6))
                }
            }
            .clipped()
            .task(id: path) {
                if let local { data = local; return }
                guard let path else { return }
                data = SocialMediaCache.shared.cachedImage(path: path)
                if data == nil {
                    let loaded = await SocialMediaCache.shared.image(path: path)
                    withAnimation(.easeOut(duration: 0.25)) { data = loaded }
                }
            }
    }
}

/// Fotka v karuselu: dvojklik lajk, klepnutí na celou obrazovku.
private struct SocialMediaPhoto: View {
    var path: String?
    var local: Data?
    var onDoubleTap: ((CGPoint) -> Void)?
    @State private var data: Data?
    @State private var zoomed = false

    var body: some View {
        SocialMediaImage(path: path, local: local, data: $data)
            .contentShape(Rectangle())
            .onTapGesture(count: 2, coordinateSpace: .socialPostCard) { onDoubleTap?($0) }
            // Nenačtená fotka nemá co zvětšit, klepnutí na ni nechá kartě (detail).
            .gesture(TapGesture().onEnded { zoomed = true }, isEnabled: data != nil)
            .steadyCover(isPresented: $zoomed) {
                SocialPhotoViewer(data: data)
            }
            .accessibilityLabel("Fotka")
            .accessibilityAddTraits(.isImage)
    }
}

/// Zvuk videí v karuselu. Ztlumený autoplay běží v `.ambient` (nepřeruší hudbu jiných appek),
/// se zvukem `.playback`. Kategorii, kterou si nastavil hlasový komentář nebo zadávání hlasem
/// (`.spokenAudio`, `.playAndRecord`), nepřepisuje.
@MainActor
enum SocialVideoAudio {
    static func prepare(withSound: Bool) {
        let session = AVAudioSession.sharedInstance()
        guard session.category != .playAndRecord, session.mode != .spokenAudio else { return }
        if withSound {
            guard session.category != .playback else { return }
            try? session.setCategory(.playback, mode: .moviePlayback)
        } else {
            // Výchozí kategorie, nebo naše po videu se zvukem: zpátky na mix s ostatními.
            let ours = session.category == .playback && session.mode == .moviePlayback
            guard session.category == .soloAmbient || ours else { return }
            try? session.setCategory(.ambient)
        }
    }
}

/// Video v karuselu. Ztlumené hraje dokola, jen když je stránka vidět; jinak se přehrávač uvolní.
/// S omezeným pohybem (nebo mimo scrollovací seznam, třeba v detailu) se samo nespouští,
/// hraje až po klepnutí na tlačítko, pak se zvukem.
private struct SocialMediaVideo: View {
    var item: SocialMedia
    /// Plakát z draftu v náhledu composeru.
    var poster: Data?
    /// Karta je vidět a stránka je vybraná (mimo ScrollView zůstává false).
    var active: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.socialLocalVideo) private var localVideo
    @State private var posterData: Data?
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?
    /// Hráč video spustil sám (tlačítkem), pak hraje se zvukem i mimo viditelnost ze scrollu.
    @State private var started = false
    /// Video nejde načíst (vypršelé přihlášení, síť): zpátky plakát s tlačítkem.
    @State private var failed = false
    @State private var watch: Task<Void, Never>?

    var body: some View {
        ZStack {
            SocialMediaImage(path: item.thumbUrl, local: poster, data: $posterData)
            if let player {
                VideoPlayer(player: player)
                    .transition(.opacity)
            } else if item.url != nil {
                Button {
                    failed = false
                    started = true
                    sync()
                } label: {
                    Image(systemName: failed ? "arrow.clockwise" : "play.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 56, height: 56)
                        .background(Theme.brand, in: Circle())
                        .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(failed ? "Video nejde přehrát, zkusit znovu" : "Přehrát video")
            }
        }
        .overlay(alignment: .bottomLeading) {
            if player == nil, let duration = item.durationMs {
                Text(Duration.milliseconds(duration).formatted(.time(pattern: .minuteSecond)))
                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .frame(height: 22)
                    .background(.black.opacity(0.5), in: Capsule())
                    .padding(10)
            }
        }
        .onAppear { sync() }
        .onChange(of: active) { _, now in
            // Odjelo z obrazovky nebo na jinou stránku: uvolnit i video spuštěné klepnutím.
            if !now { started = false }
            sync()
        }
        .onChange(of: reduceMotion) { _, _ in sync() }
        .onDisappear {
            started = false
            release()
        }
    }

    /// Spustí, zastaví nebo uvolní přehrávač. Klepnutí (`started`) obchází viditelnost,
    /// autoplay potřebuje viditelnou stránku, žádné omezení pohybu a žádnou chybu.
    private func sync() {
        guard active || started else {
            release()
            return
        }
        guard started || (!reduceMotion && !failed) else {
            player?.pause()
            return
        }
        if player == nil {
            guard let asset else { return }
            let template = AVPlayerItem(asset: asset)
            let queue = AVQueuePlayer()
            queue.isMuted = !started
            SocialVideoAudio.prepare(withSound: started)
            let looping = AVPlayerLooper(player: queue, templateItem: template)
            looper = looping
            watchFailure(of: looping, queue: queue)
            withAnimation(.easeOut(duration: 0.2)) { player = queue }
        } else if started, player?.isMuted == true {
            SocialVideoAudio.prepare(withSound: true)
            player?.isMuted = false
        }
        player?.play()
    }

    private var asset: AVURLAsset? {
        if let localVideo { return AVURLAsset(url: localVideo) }
        guard let path = item.url, let api = SocialAPI(), let url = api.mediaURL(path) else { return nil }
        return AVURLAsset(url: url, options: ["AVURLAssetHTTPHeaderFieldsKey": api.mediaHeaders])
    }

    /// Hlídá looper: když se video nenačte (status `.failed`), přehrávač pryč a plakát s tlačítkem.
    private func watchFailure(of looper: AVPlayerLooper, queue: AVQueuePlayer) {
        watch?.cancel()
        watch = Task { @MainActor in
            // `KVOStream` místo `publisher(for:).values`, který změnu na `.failed` ztrácí.
            guard await StoryVideoReadiness.failure(of: looper, queue: queue) == true,
                  !Task.isCancelled, player === queue else { return }
            failed = true
            started = false
            release()
        }
    }

    private func release() {
        watch?.cancel()
        watch = nil
        player?.pause()
        looper?.disableLooping()
        player?.removeAllItems()
        looper = nil
        player = nil
    }
}

#Preview("Karusel s lokálními fotkami") {
    let colors: [UIColor] = [.systemYellow, .systemTeal]
    let local = Dictionary(uniqueKeysWithValues: colors.enumerated().map { index, color in
        (index, UIGraphicsImageRenderer(size: CGSize(width: 400, height: 300)).jpegData(withCompressionQuality: 0.8) { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 400, height: 300))
        })
    })
    SocialPostMediaCarousel(postID: "preview", media: [
        SocialMedia(position: 0, type: .photo, width: 400, height: 300),
        SocialMedia(position: 1, type: .photo, width: 400, height: 300)
    ])
    .environment(\.socialLocalMedia, local)
    .padding()
    .background(.black)
}
