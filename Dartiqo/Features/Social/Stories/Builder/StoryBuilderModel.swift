import SwiftUI

/// Stav rozepsané Story v builderu: pozadí, vrstvy, publikum a příprava médií.
@MainActor
@Observable
final class StoryBuilderModel {
    /// Klíč v2 výchozího návrhu pozadí (tekutina, signální zelená).
    static let defaultGradient = StoryBackgroundDesign.default.key

    var background: StoryLocalBackground = .gradient(StoryBuilderModel.defaultGradient) {
        didSet {
            // Připravené video, které už na plátně není, se smaže z dočasné složky.
            if case .video(let old) = oldValue, oldValue != background {
                Self.removeVideo(at: old)
            }
        }
    }
    var layers: [SocialStoryLayer] = []
    var selectedID: String?
    /// Právě upravovaná textová vrstva.
    private(set) var editingID: String?
    static let maxLayers = 30
    /// Nálepky Dartiqo (zápas, úspěch, rekord, Zahraj si se mnou) smí být nejvýš 10, jako na serveru.
    static let maxDartiqo = 10
    static let maxText = 500
    /// Výchozí šířka zalomení: i s podkladem se vejde do viditelné části plátna na nejužším iPhonu
    /// (aspect fill tam ukáže jen ~883 z 1080 bodů), viz `StoryCanvasGeometry.safeZone`.
    static let defaultTextWidth: Double = 800
    /// Začíná na „Přátelé“: dokud nepřijde nastavení soukromí (nebo když se nenačte),
    /// nesmí Story omylem odejít všem.
    var audience: SocialAudience = .friends
    /// Uživatel publikum zvolil sám: načtené výchozí ho už nepřepíše.
    @ObservationIgnored private var audienceTouched = false
    /// Běží příprava média (video).
    private(set) var preparing = false
    /// Běží přenos fotky nebo videa z galerie; sdílet se nedá.
    var importing = false
    /// Chyba přípravy média k zobrazení.
    var problem: String?

    /// Délka a náhled připraveného videa v `background`.
    @ObservationIgnored private var videoInfo: (url: URL, durationMs: Int, poster: Data)?
    /// Číslo poslední změny pozadí: výsledek starší přípravy se zahodí.
    @ObservationIgnored private var generation = 0
    /// Builder se zavřel bez sdílení: koncept už nevznikne.
    private(set) var discarded = false
    /// Koncept odešel do řady: dočasné video patří nahrávání a nemaže se.
    @ObservationIgnored private var shared = false
    /// Příprava videa; testy dosadí vlastní.
    typealias VideoPrep = (URL) async throws(StoryMediaPrep.Failure) -> SocialStoryDraftBackground
    @ObservationIgnored private let videoPrep: VideoPrep

    init(videoPrep: @escaping VideoPrep = { source throws(StoryMediaPrep.Failure) in try await StoryMediaPrep.video(source) }) {
        self.videoPrep = videoPrep
    }

    /// Zavření builderu jakoukoli cestou (i bez křížku): nesdílené video se smaže.
    /// Pohled to nedělá v `onDisappear`, protože ten běží i při překrytí kamerou nebo potvrzením.
    isolated deinit {
        if !shared, case .video(let url) = background { Self.removeVideo(at: url) }
    }

    /// Je co zahodit: vrstva nebo jiné pozadí než výchozí návrh.
    var hasContent: Bool {
        !layers.isEmpty || background != .gradient(Self.defaultGradient)
    }

    var canShare: Bool { !preparing && !importing }

    /// Návrh pozadí na plátně; u fotky nebo videa naposledy zvolený návrh (výchozí, dokud žádný nebyl).
    var design: StoryBackgroundDesign {
        if case .gradient(let key) = background { return .resolve(key) }
        return lastDesign
    }

    /// Zapamatovaný návrh; sleduje se, aby panel nad fotkou ukázal i úpravy, které plátno nemění.
    private var lastDesign = StoryBackgroundDesign.default

    /// Výslovný výběr návrhu v panelu „Pozadí“ (hotový návrh, styl, paleta, Náhodně):
    /// pozadí se přepne na návrh i místo fotky nebo videa a uloží se jako klíč v2.
    func setDesign(_ design: StoryBackgroundDesign) {
        lastDesign = design
        setGradient(design.key)
    }

    /// Úprava v panelu (posuvník, barva, Obrátit, základ, animace). S návrhem na plátně se hned
    /// projeví; nad fotkou nebo videem se jen zapamatuje, aby ho úprava tiše nenahradila
    /// (a připravené video se nesmazalo).
    func tuneDesign(_ design: StoryBackgroundDesign) {
        guard case .gradient = background else {
            lastDesign = design
            return
        }
        setDesign(design)
    }

    /// Publikum zvolené uživatelem.
    func chooseAudience(_ audience: SocialAudience) {
        audienceTouched = true
        self.audience = audience
    }

    /// Výchozí publikum z nastavení soukromí; `.me` je u Stories `.friends`.
    /// Chyba nechá „Přátelé“, volbu uživatele načtení nepřepíše.
    func loadDefaultAudience(_ load: @MainActor () async throws -> SocialAudience) async {
        guard !audienceTouched, let loaded = try? await load(), !audienceTouched else { return }
        audience = loaded == .me ? .friends : loaded
    }

    func setGradient(_ key: String) {
        generation += 1
        preparing = false
        problem = nil
        background = .gradient(key)
    }

    func setPhoto(_ image: UIImage) {
        generation += 1
        preparing = false
        problem = nil
        background = .photo(image, StoryPhotoFraming())
    }

    /// Nové umístění fotky (omezené tak, aby fotka plátno pokryla).
    func setFraming(_ framing: StoryPhotoFraming) {
        guard case .photo(let image, _) = background else { return }
        background = .photo(image, framing.clamped(imageSize: image.size))
    }

    /// Prvních 15 s videa; zdrojový soubor se po přípravě smaže.
    func setVideo(_ source: URL) async {
        // Přenos z galerie doběhl až po sdílení nebo zavření: soubor už nikdo nepotřebuje.
        guard !shared, !discarded else {
            Self.removeVideo(at: source)
            return
        }
        generation += 1
        let mine = generation
        preparing = true
        problem = nil
        let result: Result<SocialStoryDraftBackground, StoryMediaPrep.Failure>
        do {
            result = .success(try await videoPrep(source))
        } catch {
            result = .failure(error)
        }
        guard mine == generation, !shared, !discarded else {
            // Mezitím přišlo jiné pozadí nebo Story odešla: hotové video už nikdo nepotřebuje.
            if case .success(.video(let url, _, _)) = result { Self.removeVideo(at: url) }
            return
        }
        preparing = false
        switch result {
        case .success(.video(let url, let durationMs, let poster)):
            background = .video(url)
            videoInfo = (url, durationMs, poster)
        case .success:
            problem = "Video se nepodařilo připravit."
        case .failure(.tooBig):
            problem = "Video je moc velké (max. 30 MB)."
        case .failure:
            problem = "Video se nepodařilo připravit."
        }
    }

    /// Koncept k nahrání; fotka se ořízne na 1080 × 1920. nil = nepodařilo se.
    func makeDraft() async -> SocialStoryDraft? {
        guard !discarded else { return nil }
        // Rozepsaný prázdný text se neposílá (server ho odmítne).
        finishEditing()
        let draftBackground: SocialStoryDraftBackground
        switch background {
        case .gradient(let key):
            draftBackground = .gradient(key)
        case .photo(let image, let framing):
            guard let data = await StoryMediaPrep.photo(image, framing: framing), !discarded else { return nil }
            draftBackground = .photo(data)
        case .video(let url):
            guard let info = videoInfo, info.url == url else { return nil }
            draftBackground = .video(url, durationMs: info.durationMs, poster: info.poster)
        }
        return SocialStoryDraft(background: draftBackground, layers: layers, audience: audience == .me ? .friends : audience)
    }

    // MARK: - Textové vrstvy

    /// Nové vrstvy nad limit serveru nevzniknou.
    func addText() {
        finishEditing()
        guard layers.count < Self.maxLayers else { return }
        let layer = SocialStoryLayer(
            id: UUID().uuidString.lowercased(),
            x: 0.5, y: 0.4, scale: 1, rotation: 0,
            z: nextZ,
            variant: .light,
            content: .text(SocialStoryText(
                text: "", font: .classic, color: "#FFFFFF", background: .none,
                align: .center, size: 64, width: Self.defaultTextWidth
            ))
        )
        layers.append(layer)
        selectedID = layer.id
        editingID = layer.id
    }

    // MARK: - Nálepky

    /// Proč nálepku nejde přidat.
    enum StickerBlock: Equatable { case layers, dartiqo }

    /// nil = nálepku jde přidat. Počítá se jako na serveru: 30 vrstev celkem, 10 nálepek Dartiqo.
    func stickerBlock(for content: SocialStoryLayer.Content) -> StickerBlock? {
        if layers.count >= Self.maxLayers { return .layers }
        let candidate = SocialStoryLayer(
            id: "", x: 0.5, y: 0.5, scale: 1, rotation: 0, z: 0, variant: .light, content: content
        )
        if candidate.isDartiqo, layers.filter(\.isDartiqo).count >= Self.maxDartiqo { return .dartiqo }
        return nil
    }

    /// Přidá nálepku doprostřed nad ostatní vrstvy. Nevybírá ji: výběr trvá jen během úpravy nebo gesta,
    /// jinak by zůstalo vypnuté gesto fotky.
    /// Text sem nepatří (`addText`). false = limit.
    @discardableResult
    func addSticker(_ content: SocialStoryLayer.Content) -> Bool {
        finishEditing()
        guard stickerBlock(for: content) == nil else { return false }
        let layer = SocialStoryLayer(
            id: UUID().uuidString.lowercased(),
            x: 0.5, y: 0.5, scale: 1, rotation: 0,
            z: nextZ,
            variant: .light,
            content: content
        )
        layers.append(layer)
        return true
    }

    /// light → dark → translucent → light; vrstva bez varianty (emoji, text) se nemění.
    func cycleVariant(_ id: String) {
        guard let index = layers.firstIndex(where: { $0.id == id }), layers[index].hasVariant else { return }
        switch layers[index].variant {
        case .light: layers[index].variant = .dark
        case .dark: layers[index].variant = .translucent
        case .translucent: layers[index].variant = .light
        }
    }

    /// Klepnutí na vrstvu: text se otevře k úpravě, nálepka přepne variantu.
    func tapLayer(_ id: String) {
        guard let layer = layers.first(where: { $0.id == id }) else { return }
        if case .text = layer.content {
            beginEditing(id)
        } else {
            finishEditing()
            cycleVariant(id)
        }
    }

    /// Změna stylu nebo textu vrstvy; text se ořízne na `maxText` kódových bodů (viz `cappedText`).
    func updateText(_ id: String, _ change: (inout SocialStoryText) -> Void) {
        guard let index = layers.firstIndex(where: { $0.id == id }),
              case .text(var text) = layers[index].content else { return }
        change(&text)
        text.text = Self.cappedText(text.text)
        layers[index].content = .text(text)
    }

    /// Konec úpravy: vrstva s prázdným textem zmizí.
    func finishEditing() {
        guard let id = editingID else { return }
        editingID = nil
        // Výběr trvá jen během úpravy, jinak by zůstalo vypnuté gesto fotky.
        if selectedID == id { selectedID = nil }
        if let index = layers.firstIndex(where: { $0.id == id }),
           case .text(let text) = layers[index].content,
           text.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            layers.remove(at: index)
        }
    }

    /// Klepnutí na hotovou textovou vrstvu.
    func beginEditing(_ id: String) {
        guard id != editingID else { return }
        finishEditing()
        guard let layer = layers.first(where: { $0.id == id }), case .text = layer.content else { return }
        selectedID = id
        editingID = id
        bringToFront(id)
    }

    /// Dotknutá vrstva jde nahoru; `z` se přečísluje až při nahrání.
    func bringToFront(_ id: String) {
        guard let index = layers.firstIndex(where: { $0.id == id }) else { return }
        guard layers.contains(where: { $0.id != id && $0.z >= layers[index].z }) else { return }
        layers[index].z = nextZ
    }

    /// Posun, zvětšení nebo otočení vrstvy po gestu.
    func transform(_ id: String, _ change: (inout SocialStoryLayer) -> Void) {
        guard let index = layers.firstIndex(where: { $0.id == id }) else { return }
        change(&layers[index])
    }

    /// Vrstva puštěná nad košem.
    func remove(_ id: String) {
        layers.removeAll { $0.id == id }
        if selectedID == id { selectedID = nil }
        if editingID == id { editingID = nil }
    }

    /// Server počítá délku jako kódové body (`mb_strlen`), ne jako znaky: emoji se ZWJ má i 7 bodů.
    /// Bere celé znaky, dokud součet bodů nepřekročí `maxText`, takže se žádný znak nerozdělí.
    static func cappedText(_ text: String) -> String {
        guard text.unicodeScalars.count > maxText else { return text }
        var total = 0
        var end = text.startIndex
        for index in text.indices {
            let scalars = text[index].unicodeScalars.count
            guard total + scalars <= maxText else { break }
            total += scalars
            end = text.index(after: index)
        }
        return String(text[..<end])
    }

    private var nextZ: Int {
        layers.map(\.z).max().map { $0 + 1 } ?? 0
    }

    /// Koncept se předal řadě; od teď se video nemaže.
    func markShared() {
        shared = true
    }

    /// Zavření bez sdílení: smaže připravené video. Po sdílení se nevolá (soubor patří nahrávání).
    func discard() {
        discarded = true
        generation += 1
        preparing = false
        if case .video(let url) = background { Self.removeVideo(at: url) }
        videoInfo = nil
    }

    private static func removeVideo(at url: URL) {
        try? FileManager.default.removeItem(at: url)
    }
}

extension StoryPhotoFraming {
    /// Umístění během gesta: posun (body obrazovky, `k` = obrazovka / plátno) i přiblížení
    /// najednou od výchozího umístění, omezené na plátno.
    static func gestured(
        from start: StoryPhotoFraming,
        translation: CGSize,
        magnification: Double,
        rotation: Double = 0,
        k: CGFloat,
        imageSize: CGSize
    ) -> StoryPhotoFraming {
        let scale = max(k, 0.01)
        var framing = start
        framing.offset.width += translation.width / scale
        framing.offset.height += translation.height / scale
        framing.zoom = start.zoom * magnification
        framing.rotation = start.rotation + rotation
        // Vyplňující fotka při otáčení plátno dál kryje (zvětší se), dokud ji prsty neoddálí.
        if start.fills(imageSize: imageSize), magnification >= 1 {
            framing.zoom = max(framing.zoom, framing.fillZoom(imageSize: imageSize))
        }
        return framing.clamped(imageSize: imageSize)
    }
}
