import SwiftUI

/// Stav rozepsané Story v builderu: pozadí, vrstvy, publikum a příprava médií.
@MainActor
@Observable
final class StoryBuilderModel {
    static let defaultGradient = "dusk"
    /// Pořadí přechodů v pásu builderu (klíče z `Theme.storyGradients`).
    static let gradientKeys = ["dusk", "ember", "ocean", "forest", "violet", "steel", "sunrise", "night"]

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
    var audience: SocialAudience = .everyone
    /// Běží příprava média (video).
    private(set) var preparing = false
    /// Chyba přípravy média k zobrazení.
    var problem: String?

    /// Délka a náhled připraveného videa v `background`.
    @ObservationIgnored private var videoInfo: (url: URL, durationMs: Int, poster: Data)?
    /// Číslo poslední změny pozadí: výsledek starší přípravy se zahodí.
    @ObservationIgnored private var generation = 0

    /// Je co zahodit: vrstva nebo jiné pozadí než výchozí přechod.
    var hasContent: Bool {
        !layers.isEmpty || background != .gradient(Self.defaultGradient)
    }

    var canShare: Bool { !preparing }

    func setGradient(_ key: String) {
        generation += 1
        preparing = false
        background = .gradient(key)
    }

    func setPhoto(_ image: UIImage) {
        generation += 1
        preparing = false
        background = .photo(image, StoryPhotoFraming())
    }

    /// Nové umístění fotky (omezené tak, aby fotka plátno pokryla).
    func setFraming(_ framing: StoryPhotoFraming) {
        guard case .photo(let image, _) = background else { return }
        background = .photo(image, framing.clamped(imageSize: image.size))
    }

    /// Prvních 15 s videa; zdrojový soubor se po přípravě smaže.
    func setVideo(_ source: URL) async {
        generation += 1
        let mine = generation
        preparing = true
        problem = nil
        let result: Result<SocialStoryDraftBackground, StoryMediaPrep.Failure>
        do {
            result = .success(try await StoryMediaPrep.video(source))
        } catch {
            result = .failure(error)
        }
        guard mine == generation else {
            // Mezitím přišlo jiné pozadí: hotové video už nikdo nepotřebuje.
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
        let draftBackground: SocialStoryDraftBackground
        switch background {
        case .gradient(let key):
            draftBackground = .gradient(key)
        case .photo(let image, let framing):
            guard let data = await StoryMediaPrep.photo(image, framing: framing) else { return nil }
            draftBackground = .photo(data)
        case .video(let url):
            guard let info = videoInfo, info.url == url else { return nil }
            draftBackground = .video(url, durationMs: info.durationMs, poster: info.poster)
        }
        return SocialStoryDraft(background: draftBackground, layers: layers, audience: audience == .me ? .friends : audience)
    }

    /// Zavření bez sdílení: smaže připravené video. Po sdílení se nevolá (soubor patří nahrávání).
    func discard() {
        generation += 1
        if case .video(let url) = background { Self.removeVideo(at: url) }
        videoInfo = nil
    }

    private static func removeVideo(at url: URL) {
        try? FileManager.default.removeItem(at: url)
    }
}
