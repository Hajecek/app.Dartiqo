import SwiftUI

/// Celoobrazovkový přehrávač Stories: proužky průběhu, hlavička autora, plátno a gesta.
/// Stav (kde jsem, co je další) drží čistý `StoryPlayback` ve `StoryPlayerState`;
/// čas běží mimo tělo pohledu, takže se 30× za sekundu překreslují jen proužky průběhu.
struct SocialStoryPlayerView: View {
    let model: SocialStoriesModel
    var onOpen: (SocialLink) -> Void
    /// Globální rám kroužku autora v řadě Stories: odsud se přehrávač přiblíží a sem se při
    /// zavření zase stáhne. `nil` (kroužek není vidět) = jen prolnutí.
    var origin: (String) -> CGRect?

    @State private var state: StoryPlayerState
    /// Autoři a počty Stories k `openedAt`; přepočítají se jen při změně modelu, ne každý snímek.
    @State private var snapshot: Snapshot
    /// Okamžik otevření: Stories prošlé už při otevření se vynechají, ty, které vyprší
    /// během přehrávání, se dohrají (rozhodnutí 3).
    @State private var openedAt: Date
    /// Podržení prstu: pauza a skrytá hlavička.
    @State private var holding = false
    @State private var pressStart: Date?
    @State private var holdTask: Task<Void, Never>?
    @State private var dragY: CGFloat = 0
    /// Rozměry vrstev zobrazené Story (`layer.id`) a globální rám plátna pro `StoryCanvas.hitLayer`:
    /// vrstvy dotyky nechytají, klepnutí na ně pozná gesto plátna samo.
    @State private var layerSizes: [String: CGSize] = [:]
    @State private var canvasFrame: CGRect = .zero
    /// Přehrávač se už zavírá: další tiky a gesta se ignorují.
    @State private var closed = false
    /// Další důvody pauzy: prst na emoji, sheet diváků, karta nálepky, nabídka a potvrzení smazání, běžící smazání.
    @State private var pickingEmoji = false
    @State private var viewersFor: SocialStory?
    /// Plná karta zápasu nebo úspěchu po klepnutí na nálepku Dartiqo.
    @State private var cardShown: StoryCardOverlay.Card?
    /// Odkaz vybraný v sheetu diváků: otevře se až po zavření sheetu (`onDismiss`).
    @State private var pendingLink: SocialLink?
    /// Potvrzení smazání mojí Story (koš vpravo dole) je otevřené.
    @State private var confirmDelete = false
    /// Safety Shield: nahlášení cizí Story a potvrzení zablokování autora (přehrávač mezitím stojí).
    @State private var reportingStory: SocialStory?
    @State private var confirmBlock: SocialAuthor?
    @State private var deleting = false
    /// Chyba posledního pokusu o smazání (ukáže se v panelu).
    @State private var deleteError: String?
    /// Krátký text přes Story (chyba reakce nebo smazání).
    @State private var notice: String?
    @State private var noticeTask: Task<Void, Never>?
    /// Emoji, které právě vylétá nahoru.
    @State private var flying: FlyingReaction?
    @State private var reactTick = 0
    @State private var deleteTick = 0
    /// Příchod a odchod přehrávače (SwiftUI animace místo UIKitu, ta by první klepnutí zahodila).
    @State private var appeared = false
    /// Přiblížení doběhlo: teprve pak se rozjede čas, ať animace neběží souběžně se startem Story.
    @State private var settled = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Podržení delší než tohle je pauza, kratší dotyk je klepnutí.
    private static let holdDelay: Double = 0.2
    /// Tah dolů delší než tohle zavře přehrávač.
    private static let closeDistance: CGFloat = 120

    init(
        model: SocialStoriesModel,
        startAuthor: String,
        origin: @escaping (String) -> CGRect? = { _ in nil },
        onOpen: @escaping (SocialLink) -> Void
    ) {
        self.model = model
        self.origin = origin
        self.onOpen = onOpen
        let now = Date.now
        let authors = model.authors(now: now)
        let playback = StoryPlayback(authors: authors, start: startAuthor)
        _openedAt = State(initialValue: now)
        _state = State(initialValue: StoryPlayerState(playback))
        _snapshot = State(initialValue: Snapshot(authors: authors, order: playback.authorIDs))
    }

    /// Pozice přehrávání (bez času).
    private var playback: StoryPlayback { state.playback }

    var body: some View {
        player
            .modifier(StoryZoom(
                progress: appeared ? 1 : 0,
                origin: currentAuthor.flatMap { origin($0.id) },
                reduceMotion: reduceMotion
            ))
    }

    private var player: some View {
        GeometryReader { proxy in
            ZStack(alignment: .top) {
                Color.black.ignoresSafeArea()
                if let author = currentAuthor, let story = currentStory {
                    ZStack {
                        StoryCanvas(
                            background: .remote(story.background),
                            layers: story.layers,
                            playing: !paused,
                            onMediaReady: { ok in
                                state.mutate { if ok { $0.mediaReady = true } else { $0.mediaFailedAt = .now } }
                            },
                            // Jen VoiceOver; dotyk řeší `gesture` přes `hitLayer`.
                            onTapLayer: { layer in tapped(layer, in: story) },
                            onLayerSizes: { layerSizes = $0 },
                            onFrame: { canvasFrame = $0 }
                        )
                        // Nové plátno pro každou Story (i se stejným pozadím) a pro start znovu.
                        .id("\(story.id)#\(playback.restarts)")
                    }
                    // Klepnutí, podržení a tah dolů jen na plátně: lišty nad ním (křížek, emoji,
                    // „Viděno“) gesto neobaluje, takže jejich tlačítka dotyk nikdy neprohrají.
                    // Gesto visí na obalu bez `.id`, aby ho výměna Story uprostřed dotyku nezrušila.
                    .contentShape(Rectangle())
                    .gesture(gesture(width: proxy.size.width))
                    // Pozadí přes celou obrazovku; lišty níž zůstávají v safe area.
                    .ignoresSafeArea()

                    StoryScrims()
                        .opacity(holding ? 0 : 1)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: holding)

                    VStack(spacing: 10) {
                        StoryProgressBars(state: state, count: author.stories.count, duration: story.durationSeconds)
                        header(author: author.author, story: story)
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 8)
                    .opacity(holding ? 0 : 1)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: holding)

                    actions(story: story)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .opacity(holding ? 0 : 1)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: holding)

                    if let flying {
                        FlyingEmoji(reaction: flying, reduceMotion: reduceMotion)
                            .id(flying.id)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                            .allowsHitTesting(false)
                    }
                    if let notice {
                        Text(notice)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(.black.opacity(0.7), in: Capsule())
                            .frame(maxHeight: .infinity, alignment: .center)
                            .allowsHitTesting(false)
                            .transition(.opacity)
                            .accessibilityAddTraits(.isStaticText)
                    }
                }
            }
            .offset(y: reduceMotion ? 0 : dragY)
            .scaleEffect(reduceMotion ? 1 : 1 - min(dragY, 400) / 2000)
        }
        // Karta nad obalem s gestem plátna: dotyky na ní (i tah dolů) plátno nevidí.
        // Ne `.sheet`: zavírající se sheet UIKitu chytal klepnutí a zavíral celý přehrávač.
        .overlay {
            ZStack {
                if let card = cardShown {
                    StoryCardOverlay(card: card, onClose: closeCard)
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.94)))
                }
            }
            // Odjíždějící karta dotyky nebere: klepnutí hned po zavření patří Story.
            .allowsHitTesting(cardShown != nil)
        }
        .overlay {
            ZStack {
                if confirmDelete, let story = currentStory, story.mine {
                    StoryDeleteModal(
                        story: story,
                        deleting: deleting,
                        error: deleteError,
                        onCancel: { confirmDelete = false },
                        onDelete: { startDelete(story.id) }
                    )
                    .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.15), value: confirmDelete)
            .allowsHitTesting(confirmDelete)
        }
        .onChange(of: confirmDelete) { _, _ in deleteError = nil }
        .background(Color.black.ignoresSafeArea())
        .statusBarHidden()
        .onAppear {
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.4, bounce: 0.14)) {
                appeared = true
            } completion: {
                settled = true
            }
        }
        .task(id: paused) { await runClock() }
        .onChange(of: model.authors) { _, _ in refreshSnapshot() }
        .onChange(of: currentStory?.id, initial: true) { _, _ in storyShown() }
        .sensoryFeedback(.impact, trigger: reactTick)
        .sensoryFeedback(.success, trigger: deleteTick)
        .sheet(item: $reportingStory) { story in
            SafetyReportSheet(target: .story(story.id))
        }
        .safetyBlockConfirm(author: $confirmBlock) { author in
            Task {
                guard await SafetyCenter.shared.setBlocked(author, true) else { return }
                // Přehrávač se zavře; zablokovaný hráč pak z řady zmizí.
                forceClose()
                model.removeAuthor(author.publicId)
            }
        }
        .sheet(item: $viewersFor, onDismiss: {
            // Zavřít přehrávač, dokud se sheet ještě zavírá, UIKit může zahodit; proto až teď.
            guard let link = pendingLink else { return }
            pendingLink = nil
            open(link)
        }) { story in
            SocialStoryViewersView(storyID: story.id) { link in
                pendingLink = link
                viewersFor = nil
            }
            .presentationDetents([.medium, .large])
        }
    }

    // MARK: - Stav

    private var paused: Bool {
        !settled || holding || dragY > 0 || scenePhase != .active
            || pickingEmoji || viewersFor != nil || cardShown != nil || pendingLink != nil || confirmDelete || deleting
            || reportingStory != nil || confirmBlock != nil
    }

    /// Autoři bez živého filtru času (Story, která vyprší během hraní, se dohraje)
    /// a počty jejich Stories v pořadí z otevření.
    private struct Snapshot {
        var authors: [String: SocialStoryTrayAuthor]
        var counts: [Int]

        init(authors list: [SocialStoryTrayAuthor], order: [String]) {
            let byID = Dictionary(list.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            authors = byID
            counts = order.map { byID[$0]?.stories.count ?? 0 }
        }
    }

    private var storyCounts: [Int] { snapshot.counts }

    /// Přečte model znovu (změna řady, smazání).
    private func refreshSnapshot() {
        snapshot = Snapshot(authors: model.authors(now: openedAt), order: playback.authorIDs)
    }

    private var currentAuthor: SocialStoryTrayAuthor? { author(at: playback.authorIndex) }

    private var currentStory: SocialStory? { story(for: playback) }

    private func author(at index: Int) -> SocialStoryTrayAuthor? {
        guard playback.authorIDs.indices.contains(index) else { return nil }
        return snapshot.authors[playback.authorIDs[index]]
    }

    private func story(for state: StoryPlayback) -> SocialStory? {
        guard let stories = author(at: state.authorIndex)?.stories, stories.indices.contains(state.storyIndex) else { return nil }
        return stories[state.storyIndex]
    }

    // MARK: - Čas

    /// Smyčka po 1/30 s; při pauze (`paused`) se úloha zruší a čas stojí.
    private func runClock() async {
        guard !paused, !closed else { return }
        let clock = ContinuousClock()
        var last = clock.now
        while !Task.isCancelled, !closed {
            try? await Task.sleep(for: .seconds(1.0 / 30))
            guard !Task.isCancelled else { return }
            let now = clock.now
            let delta = now - last
            last = now
            let dt = Double(delta.components.seconds) + Double(delta.components.attoseconds) / 1e18
            tick(dt)
        }
    }

    private func tick(_ dt: Double) {
        guard !closed else { return }
        let counts = storyCounts
        guard let story = currentStory else {
            // Autor mezitím zmizel (nebo start u neznámého autora): rovnou dál, případně zavřít.
            handle(state.mutate { $0.next(storyCounts: counts) })
            return
        }
        handle(state.mutate { $0.advance(by: dt, duration: story.durationSeconds, storyCounts: counts) })
    }

    private func handle(_ step: StoryPlayback.Step) {
        if step == .close { close() }
    }

    /// Zavře přehrávač jen jednou; další tiky a klepnutí už nic nedělají.
    private func close() {
        guard !closed else { return }
        closed = true
        leave()
    }

    /// Křížek: zavře vždy, i když předchozí zavření UIKit zahodil (např. během zavírání sheetu).
    private func forceClose() {
        closed = true
        leave()
    }

    /// Odchod animuje přehrávač sám a UIKit pak zavře bez animace: během jeho zajíždění by se
    /// zahodilo první klepnutí do feedu pod ním.
    private func leave() {
        holding = false
        withAnimation(reduceMotion ? .easeOut(duration: 0.18) : .spring(duration: 0.34, bounce: 0)) {
            appeared = false
            dragY = 0
        } completion: {
            var instant = Transaction()
            instant.disablesAnimations = true
            withTransaction(instant) { dismiss() }
        }
    }

    /// Nová Story na obrazovce: označit jako viděnou a přednačíst médium další Story.
    private func storyShown() {
        guard let story = currentStory else { return }
        model.markSeen(story.id)
        var upcoming = playback
        guard upcoming.next(storyCounts: storyCounts) == .story, let next = self.story(for: upcoming) else { return }
        let background = next.background
        let path: String? = switch background.kind {
        case .photo: background.mediaUrl
        case .video: background.hasPoster ? background.posterUrl : nil
        case .gradient: nil
        }
        guard let path else { return }
        Task { _ = await SocialMediaCache.shared.image(path: path) }
    }

    // MARK: - Akce

    private func react(_ emoji: String, to story: SocialStory) {
        reactTick += 1
        flying = FlyingReaction(emoji: emoji)
        Task {
            if await !model.react(story.id, emoji: emoji) {
                show("Reakci se nepodařilo poslat.")
            }
        }
    }

    /// Potvrzené smazání z panelu: panel točí kolečko, po úspěchu se zavře a přehrávač jde dál.
    private func startDelete(_ storyID: String) {
        guard !closed, !deleting else { return }
        deleting = true
        deleteError = nil
        Task { await delete(storyID: storyID) }
    }

    /// Smaže Story vybranou při potvrzení; `deleting` už nastavil volající.
    private func delete(storyID: String) async {
        defer { deleting = false }
        let position = (playback.authorIndex, playback.storyIndex)
        if await model.delete(storyID) {
            deleteTick += 1
            confirmDelete = false
            // Model ji už vyndal; počty se přečtou hned, `onChange` by přišel až po tomhle kroku.
            refreshSnapshot()
            // Posun jen když přehrávač stojí na místě smazané Story (čas je zmrazený na `openedAt`).
            guard !closed, (playback.authorIndex, playback.storyIndex) == position else { return }
            let counts = storyCounts
            handle(state.mutate { $0.storyRemoved(storyCounts: counts) })
        } else {
            deleteError = "Story se nepodařilo smazat. Zkontroluj připojení a zkus to znovu."
        }
    }

    /// Skryje cizí Story jen pro mě a přejde na další.
    private func hide(_ story: SocialStory) {
        Task {
            let position = (playback.authorIndex, playback.storyIndex)
            // „Vrátit“ ji odkryje na serveru; v řadě se znovu ukáže po dalším načtení.
            let hidden = await SafetyCenter.shared.hide(type: "story", id: story.id) {}
            guard hidden else { return }
            show(SafetyText.hiddenStory)
            // Jako po smazání: model ji vyndá, přehrávač přejde na další.
            model.remove(story.id)
            refreshSnapshot()
            guard !closed, (playback.authorIndex, playback.storyIndex) == position else { return }
            let counts = storyCounts
            handle(state.mutate { $0.storyRemoved(storyCounts: counts) })
        }
    }

    /// Text přes Story na 2 s; nový text nahradí starý.
    private func show(_ text: String) {
        noticeTask?.cancel()
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { notice = text }
        noticeTask = Task {
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { notice = nil }
        }
    }

    // MARK: - Navigace ven

    /// Klepnutí bez podržení a tahu (`location` v globálních souřadnicích jako gesto): vrstva
    /// s akcí v zobrazené Story, jinak levá třetina zpět a zbytek dál. Rozhodne se hned, v jednom kroku.
    private func finishTap(at location: CGPoint, width: CGFloat) {
        guard !closed else { return }
        if let story = currentStory, let layer = layer(at: location, in: story) {
            tapped(layer, in: story)
            return
        }
        let counts = storyCounts
        if location.x < width / 3 {
            state.mutate { $0.previous(storyCounts: counts) }
        } else {
            handle(state.mutate { $0.next(storyCounts: counts) })
        }
    }

    /// Vrstva s akcí pod globálním bodem; souřadnice se převedou do lokálních souřadnic plátna.
    private func layer(at location: CGPoint, in story: SocialStory) -> SocialStoryLayer? {
        guard canvasFrame.width > 0, canvasFrame.height > 0 else { return nil }
        let geometry = StoryCanvasGeometry(container: canvasFrame.size)
        let point = CGPoint(
            x: location.x - canvasFrame.minX - geometry.frame.minX,
            y: location.y - canvasFrame.minY - geometry.frame.minY
        )
        return StoryCanvas.hitLayer(at: point, layers: story.layers, sizes: layerSizes, geometry: geometry)
    }

    private func tapped(_ layer: SocialStoryLayer, in story: SocialStory) {
        guard !closed, !deleting else { return }
        switch StoryLayerAction.of(layer, authorPublicId: story.author.publicId) {
        case .open(let link): open(link)
        case .showMatch(let match): showCard(.match(match))
        case .showAchievement(let achievement): showCard(.achievement(achievement))
        case .none: break
        }
    }

    private func showCard(_ card: StoryCardOverlay.Card) {
        withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : .spring(duration: 0.25)) { cardShown = card }
    }

    private func closeCard() {
        withAnimation(.easeInOut(duration: 0.18)) { cardShown = nil }
    }

    private func open(_ link: SocialLink) {
        guard !closed else { return }
        close()
        onOpen(link)
    }

    // MARK: - Gesta

    /// Klepnutí (levá třetina zpět, jinde dál), podržení (pauza) a tah dolů (zavřít).
    private func gesture(width: CGFloat) -> some Gesture {
        // Globální souřadnice: obsah se při tahu sám posouvá a zmenšuje, lokální měření by ujíždělo s ním.
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                guard !closed else { return }
                if pressStart == nil {
                    pressStart = .now
                    holdTask = Task {
                        try? await Task.sleep(for: .seconds(Self.holdDelay))
                        guard !Task.isCancelled else { return }
                        holding = true
                    }
                }
                let down = max(0, value.translation.height)
                dragY = down > 10 ? down : 0
            }
            .onEnded { value in
                guard !closed else { return }
                holdTask?.cancel()
                holdTask = nil
                let held = pressStart.map { Date.now.timeIntervalSince($0) >= Self.holdDelay } ?? false
                pressStart = nil
                // Při mazání se dotyk jen uklidí; klepnutí nic neposouvá.
                if deleting {
                    holding = false
                    dragY = 0
                    return
                }
                let moved = abs(value.translation.width) > 10 || abs(value.translation.height) > 10

                if value.translation.height > Self.closeDistance {
                    close()
                    return
                }
                withAnimation(reduceMotion ? nil : .spring(duration: 0.25)) { dragY = 0 }
                holding = false
                guard !held, !moved else { return }
                finishTap(at: value.location, width: width)
            }
    }

    // MARK: - Části

    /// Dole: u cizí Story řada emoji, u mojí „Viděno N“ a koš pro smazání.
    @ViewBuilder
    private func actions(story: SocialStory) -> some View {
        if story.mine {
            HStack {
                Button {
                    viewersFor = story
                } label: {
                    Label("Viděno \(story.viewCount ?? 0)", systemImage: "eye")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 44)
                        .background(.black.opacity(0.45), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
                Button {
                    confirmDelete = true
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(.black.opacity(0.45), in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Smazat Story")
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        } else {
            HStack(spacing: 10) {
                ForEach(SocialAPI.emojis, id: \.self) { emoji in
                    let selected = story.myReaction == emoji
                    Button {
                        react(emoji, to: story)
                    } label: {
                        Text(emoji)
                            .font(.system(size: 26))
                            .frame(width: 46, height: 46)
                            .background(.black.opacity(0.45), in: Circle())
                            .overlay { Circle().strokeBorder(Theme.brand, lineWidth: selected ? 2.5 : 0) }
                            .contentShape(Circle())
                    }
                    .buttonStyle(PressReportingStyle(pressing: $pickingEmoji))
                    .accessibilityLabel("Reagovat \(emoji)")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.bottom, 12)
        }
    }

    private func header(author: SocialAuthor, story: SocialStory) -> some View {
        HStack(spacing: 10) {
            Button {
                open(.user(author.publicId))
            } label: {
                HStack(spacing: 8) {
                    SocialAvatar(author: author, size: 32)
                    Text(author.displayName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(SocialDate.relative(story.created))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(1)
                }
            }
            .buttonStyle(.plain)
            // Vlastní Story čekající na kontrolu nebo neschválená: štítek (vidí jen autor).
            if story.mine, let moderation = SafetyCenter.shared.moderation(for: SafetyContentRef(.story, story.id), fallback: story.moderation) {
                SafetyStatusButton(ref: SafetyContentRef(.story, story.id), moderation: moderation)
            }
            Spacer(minLength: 0)
            if !story.mine {
                Menu {
                    Button(SafetyText.hideStory, systemImage: "eye.slash") { hide(story) }
                    Button(SafetyText.menuReport, systemImage: "flag") { reportingStory = story }
                    Button(SafetyText.blockMenu(author.username), systemImage: "hand.raised", role: .destructive) { confirmBlock = author }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(SafetyText.storyOptions)
            }
            Button {
                forceClose()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Zavřít")
        }
    }
}

/// Plná karta nálepky Dartiqo přes Story: ztmavení, karta v tmavém rámu a křížek „Zavřít“.
/// Klepnutí na ztmavení nebo křížek ji zavře; dokud je vidět, přehrávač stojí.
private struct StoryCardOverlay: View {
    enum Card: Identifiable {
        case match(SocialMatchCard)
        case achievement(SocialAchievement)

        var id: String {
            switch self {
            case .match(let match): "match-\(match.id ?? match.title)"
            case .achievement(let achievement): "achievement-\(achievement.source.rawValue)-\(achievement.key)"
            }
        }
    }

    let card: Card
    var onClose: () -> Void

    var body: some View {
        ZStack {
            Theme.ink.opacity(0.65)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture(perform: onClose)
                .accessibilityHidden(true)

            VStack(spacing: 4) {
                HStack {
                    Spacer(minLength: 0)
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white.opacity(0.8))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Zavřít")
                }
                // Krátká karta bez posouvání, vysoká se posouvá v ScrollView.
                ViewThatFits(in: .vertical) {
                    content
                    ScrollView { content }
                        .scrollBounceBehavior(.basedOnSize)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 4)
            .padding(.bottom, 16)
            // Plný podklad chytá dotyky, takže klepnutí na kartu ji nezavře (nepropadne na ztmavení).
            .background(Theme.cardInk, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, 16)
            .padding(.vertical, 24)
            .environment(\.colorScheme, .dark)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, onClose)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch card {
        case .match(let match): SocialMatchCardView(match: match)
        case .achievement(let achievement): SocialAchievementCard(achievement: achievement)
        }
    }
}

/// Proužky průběhu: jediná část přehrávače, která čte čas, takže tik překreslí jen je.
private struct StoryProgressBars: View {
    let state: StoryPlayerState
    let count: Int
    let duration: Double

    var body: some View {
        let current = state.playback.storyIndex
        let progress = min(1, state.elapsed / max(duration, 0.1))
        HStack(spacing: 4) {
            ForEach(0..<count, id: \.self) { index in
                let fill: Double = index < current ? 1 : index > current ? 0 : progress
                Capsule()
                    .fill(.white.opacity(0.3))
                    .overlay(alignment: .leading) {
                        GeometryReader { bar in
                            Capsule()
                                .fill(.white)
                                .frame(width: bar.size.width * fill)
                        }
                    }
                    .frame(height: 2.5)
            }
        }
    }
}

/// Tlačítko, které hlásí stisk ven (během výběru emoji stojí čas).
private struct PressReportingStyle: ButtonStyle {
    @Binding var pressing: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, now in pressing = now }
    }
}

private struct FlyingReaction: Equatable {
    let id = UUID()
    let emoji: String
}

/// Emoji, které po klepnutí vyletí nahoru a zmizí. Bez animace při `reduceMotion`.
private struct FlyingEmoji: View {
    let reaction: FlyingReaction
    let reduceMotion: Bool
    @State private var risen = false

    var body: some View {
        Text(reaction.emoji)
            .font(.system(size: 54))
            .offset(y: risen ? -260 : -40)
            .opacity(risen ? 0 : 1)
            .opacity(reduceMotion ? 0 : 1)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeOut(duration: 0.9)) { risen = true }
            }
    }
}

#Preview("Přehrávač Stories") {
    let iso = ISO8601DateFormatter()
    let now = Date.now
    func author(_ id: String, _ first: String) -> SocialAuthor {
        SocialAuthor(publicId: id, username: first.lowercased(), first: first, last: "", photo: nil)
    }
    func story(_ id: String, by who: SocialAuthor, gradient: String, text: String, seen: Bool = false) -> SocialStory {
        SocialStory(
            id: id, author: who, mine: false,
            createdAt: iso.string(from: now.addingTimeInterval(-1800)),
            expiresAt: iso.string(from: now.addingTimeInterval(80_000)),
            audience: .everyone,
            background: SocialStoryBackground(kind: .gradient, gradient: gradient, width: nil, height: nil,
                                              durationMs: nil, hasPoster: false, mediaUrl: nil, posterUrl: nil),
            layers: [
                SocialStoryLayer(id: "\(id)-t", x: 0.5, y: 0.4, scale: 1, rotation: 0, z: 1, variant: .light,
                                 content: .text(SocialStoryText(text: text, font: .bold, color: "#FFFFFF",
                                                                background: .none, align: .center, size: 90, width: 900))),
                SocialStoryLayer(id: "\(id)-h", x: 0.5, y: 0.6, scale: 1, rotation: -0.1, z: 2, variant: .light,
                                 content: .hashtag("darts")),
            ],
            seen: seen, myReaction: nil, viewCount: nil)
    }
    let petr = author("p1", "Petr")
    let jana = author("j1", "Jana")
    let model = SocialStoriesModel(authors: [
        SocialStoryTrayAuthor(author: petr, stories: [
            story("s1", by: petr, gradient: "dusk", text: "180!"),
            story("s2", by: petr, gradient: "dusk", text: "Další leg"),
        ], allSeen: false, latestAt: iso.string(from: now)),
        SocialStoryTrayAuthor(author: jana, stories: [
            story("s3", by: jana, gradient: "ocean", text: "Trénink"),
        ], allSeen: false, latestAt: iso.string(from: now)),
    ])
    return SocialStoryPlayerView(model: model, startAuthor: "p1", onOpen: { _ in })
}

// MARK: - Přiblížení z kroužku

/// Přehrávač vyroste z kroužku autora v řadě Stories a při zavření se do něj zase stáhne:
/// kruh o velikosti kroužku se roztáhne na celou obrazovku. Jen transformace a ořez, žádné
/// přeskládání obsahu, takže animace běží plynule i s videem.
struct StoryZoom: ViewModifier, Animatable {
    /// 0 = v kroužku, 1 = přes celou obrazovku.
    var progress: CGFloat
    /// Globální rám kroužku; `nil` nebo mimo obrazovku = jen prolnutí se zvětšením.
    var origin: CGRect?
    var reduceMotion: Bool

    /// Rám obsahu (bez safe area) a safe area kolem něj; dohromady celá obrazovka.
    @State private var layout = Layout()

    nonisolated struct Layout: Equatable, Sendable {
        var frame: CGRect = .zero
        var insets = EdgeInsets()

        /// Celá obrazovka v globálních souřadnicích.
        var screen: CGRect {
            CGRect(
                x: frame.minX - insets.leading,
                y: frame.minY - insets.top,
                width: frame.width + insets.leading + insets.trailing,
                height: frame.height + insets.top + insets.bottom
            )
        }
    }

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let p = min(max(progress, 0), 1)
        let frame = layout.frame
        let screen = layout.screen
        let source = reduceMotion ? nil : visibleOrigin(in: screen)
        let start: CGFloat = source.map { $0.width / max(screen.width, 1) } ?? (reduceMotion ? 1 : 0.94)
        let scale = start + (1 - start) * p
        let dx = source.map { ($0.midX - screen.midX) * (1 - p) } ?? 0
        let dy = source.map { ($0.midY - screen.midY) * (1 - p) } ?? 0
        // Zmenšuje se ke středu obrazovky, ne ke středu safe area.
        let anchor = UnitPoint(
            x: frame.width > 0 ? (screen.midX - frame.minX) / frame.width : 0.5,
            y: frame.height > 0 ? (screen.midY - frame.minY) / frame.height : 0.5
        )
        return content
            .clipShape(StoryZoomShape(progress: source == nil ? 1 : p, insets: layout.insets))
            .scaleEffect(scale, anchor: anchor)
            .offset(x: dx, y: dy)
            .opacity(source == nil ? p : min(1, p * 5))
            .background {
                Color.clear.onGeometryChange(for: Layout.self) { proxy in
                    Layout(frame: proxy.frame(in: .global), insets: proxy.safeAreaInsets)
                } action: { layout = $0 }
            }
    }

    private func visibleOrigin(in screen: CGRect) -> CGRect? {
        guard let origin, screen.width > 0, screen.insetBy(dx: -1, dy: -1).contains(origin) else { return nil }
        return origin
    }
}

/// Ořez přiblížení přes celou obrazovku (rám obsahu rozšířený o safe area): při 0 kruh
/// o průměru šířky obrazovky (po zmenšení přesně kroužek), při 1 celá obrazovka bez zaoblení.
struct StoryZoomShape: Shape {
    var progress: CGFloat
    var insets: EdgeInsets

    func path(in rect: CGRect) -> Path {
        let screen = CGRect(
            x: rect.minX - insets.leading,
            y: rect.minY - insets.top,
            width: rect.width + insets.leading + insets.trailing,
            height: rect.height + insets.top + insets.bottom
        )
        // Hotovo: nic neořezávat (s rezervou, ať nic nezmizí ani při tahu dolů).
        if progress >= 1 { return Path(screen.insetBy(dx: -2000, dy: -2000)) }
        let height = screen.width + (screen.height - screen.width) * progress
        let frame = CGRect(x: screen.minX, y: screen.midY - height / 2, width: screen.width, height: height)
        return Path(roundedRect: frame, cornerRadius: screen.width / 2 * (1 - progress), style: .continuous)
    }
}
