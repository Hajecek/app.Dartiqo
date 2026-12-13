import SwiftUI

/// Řada Stories nahoře ve feedu: vlastní kroužek „Tvoje Story“ vždy první, pak autoři
/// v pořadí z modelu. Klepnutí otevře celoobrazovkový přehrávač; odkaz z přehrávače
/// (profil, #tag) se otevře až po jeho zavření přes `openURL`, který obsluhuje
/// `.socialLinkRouting()` nad feedem.
struct SocialStoryRow: View {
    let model: SocialStoriesModel
    /// Přihlášený hráč. Jeho fotka je ve vlastním kroužku hned, bez čekání na server.
    var me: SocialAuthor?
    /// Vytvoření nové Story. Bez něj se „+“ ukáže, ale klepnutí nic neudělá.
    var onCreate: (() -> Void)?

    @State private var playing: Start?
    /// Dotaz po neúspěšném nahrání: zkusit znovu, nebo zahodit.
    @State private var failedPrompt = false
    /// Odkaz z přehrávače, který se otevře po zavření coveru.
    @State private var pendingLink: SocialLink?
    /// Globální rámy kroužků podle autora: z nich se přehrávač přibližuje a do nich se vrací.
    @State private var bubbleFrames: [String: CGRect] = [:]
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Průměr kroužku.
    private static let size: CGFloat = 68
    /// Průměr odznaku „+“ u vlastního kroužku.
    private static let badge: CGFloat = 24

    init(model: SocialStoriesModel, me: SocialAuthor? = nil, onCreate: (() -> Void)? = nil) {
        self.model = model
        self.me = me
        self.onCreate = onCreate
    }

    private struct Start: Identifiable {
        let id: String
    }

    /// Co ukazuje vlastní kroužek: běžící nahrávání, chybu, nebo chování z fáze 2.
    enum OwnRing: Equatable {
        case sending(Double)
        case failed(String)
        /// Mám Stories: klepnutí přehraje, „+“ vytvoří novou.
        case stories
        /// Nemám Stories: klepnutí vytvoří novou.
        case empty

        init(upload: StoryUpload?, hasStories: Bool) {
            switch upload {
            case .sending(let progress): self = .sending(min(max(progress, 0), 1))
            case .failed(let message): self = .failed(message)
            case nil: self = hasStories ? .stories : .empty
            }
        }

        var isSending: Bool {
            if case .sending = self { true } else { false }
        }
    }

    var body: some View {
        let authors = model.authors(now: .now)
        let mine = authors.first { $0.stories.contains(where: \.mine) }
        let others = authors.filter { $0.id != mine?.id }
        // Vlastní kroužek je vidět vždy, i před prvním načtením (žádný spinner).
        if me != nil || !authors.isEmpty || playing != nil {
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 14) {
                    if let own = me ?? mine?.author {
                        ownBubble(own, stories: mine)
                    }
                    ForEach(others) { author in
                        bubble(author)
                    }
                }
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollIndicators(.hidden)
            .fullScreenCover(item: $playing, onDismiss: openPending) { start in
                SocialStoryPlayerView(
                    model: model,
                    startAuthor: start.id,
                    origin: { bubbleFrames[$0] },
                    onOpen: { pendingLink = $0 }
                )
                // Příchod animuje přehrávač sám; pod ním je vidět řádek, dokud nezčerná.
                .presentationBackground(.clear)
            }
        }
    }

    private func openPending() {
        guard let link = pendingLink else { return }
        pendingLink = nil
        if let url = link.url { openURL(url) }
    }

    private func play(_ author: SocialStoryTrayAuthor) {
        pendingLink = nil
        // Bez animace UIKitu: během vyjíždění fullScreenCoveru UIKit zahazuje dotyky, takže by
        // první klepnutí do přehrávače (koš, „Viděno“, další Story) propadlo. Příchod animuje přehrávač.
        var instant = Transaction()
        instant.disablesAnimations = true
        withTransaction(instant) { playing = Start(id: author.id) }
    }

    private func create() {
        onCreate?()
    }

    private func ring(_ author: SocialStoryTrayAuthor) -> some View {
        let seen = author.allSeen
        return Circle().strokeBorder(seen ? Color.white.opacity(0.25) : Theme.brand, lineWidth: seen ? 2 : 3)
    }

    private func bubble(_ author: SocialStoryTrayAuthor) -> some View {
        Button {
            play(author)
        } label: {
            VStack(spacing: 6) {
                SocialAvatar(author: author.author, size: Self.size - 12)
                    .frame(width: Self.size, height: Self.size)
                    .overlay { ring(author) }
                    .modifier(BubbleFrame(id: author.id, frames: $bubbleFrames))
                label(author.author.displayName)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Story hráče \(author.author.displayName), \(author.allSeen ? "viděná" : "neviděná")")
        .accessibilityAddTraits(.isButton)
    }

    /// Vlastní kroužek s odznakem „+“. Se Stories klepnutí přehraje a „+“ nebo podržení
    /// vytvoří novou; bez Stories vytvoří novou klepnutí kamkoli. Během nahrávání ukáže
    /// průběh, po chybě červený kroužek s vykřičníkem a klepnutí nabídne nový pokus.
    private func ownBubble(_ author: SocialAuthor, stories: SocialStoryTrayAuthor?) -> some View {
        let state = OwnRing(upload: model.upload, hasStories: stories != nil)
        let failedMessage: String? = if case .failed(let message) = state { message } else { nil }
        return VStack(spacing: 6) {
            ZStack(alignment: .bottomTrailing) {
                SocialAvatar(author: author, size: Self.size - 12)
                    .opacity(state.isSending ? 0.6 : 1)
                    .frame(width: Self.size, height: Self.size)
                    .overlay { ownRing(state, stories: stories) }
                    .modifier(BubbleFrame(id: stories?.id, frames: $bubbleFrames))
                    .contentShape(Circle())
                    .onTapGesture { tapOwn(state, stories: stories) }
                    .onLongPressGesture(minimumDuration: 0.4) { create() }
                if failedMessage != nil {
                    Button { failedPrompt = true } label: {
                        ownBadge("exclamationmark", fill: Theme.negative, foreground: .white)
                    }
                    .buttonStyle(.plain)
                } else {
                    Button(action: create) {
                        ownBadge("plus", fill: Theme.brand, foreground: Theme.onAccent)
                    }
                    .buttonStyle(.plain)
                }
            }
            label(ownTitle(state))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ownAccessibilityLabel(state, stories: stories))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { tapOwn(state, stories: stories) }
        .accessibilityActions {
            if stories != nil || failedMessage != nil {
                Button("Přidat Story", action: create)
            }
        }
        .confirmationDialog("Story se nenahrála", isPresented: $failedPrompt, titleVisibility: .visible) {
            Button("Zkusit znovu") { model.retryUpload() }
            Button("Zahodit", role: .destructive) { model.dismissFailedUpload() }
        } message: {
            Text(failedMessage ?? "")
        }
    }

    private func tapOwn(_ state: OwnRing, stories: SocialStoryTrayAuthor?) {
        if case .failed = state {
            failedPrompt = true
        } else if let stories {
            play(stories)
        } else {
            create()
        }
    }

    @ViewBuilder
    private func ownRing(_ state: OwnRing, stories: SocialStoryTrayAuthor?) -> some View {
        switch state {
        case .sending(let progress):
            ZStack {
                Circle().stroke(Color.white.opacity(0.15), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Theme.brand, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(reduceMotion ? nil : .linear(duration: 0.25), value: progress)
            }
            .padding(1.5)
        case .failed:
            Circle().strokeBorder(Theme.negative, lineWidth: 3)
        case .stories, .empty:
            if let stories { ring(stories) }
        }
    }

    private func ownTitle(_ state: OwnRing) -> String {
        switch state {
        case .sending: model.uploadRetry > 0 ? "Znovu…" : "Nahrávám…"
        case .failed: "Nenahráno"
        case .stories, .empty: "Tvoje Story"
        }
    }

    private func ownBadge(_ symbol: String, fill: Color, foreground: Color) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 12, weight: .heavy))
            .foregroundStyle(foreground)
            .frame(width: Self.badge, height: Self.badge)
            .background(Circle().fill(fill))
            .overlay { Circle().strokeBorder(Theme.brandBlack, lineWidth: 2) }
            .frame(width: 36, height: 36, alignment: .bottomTrailing)
            .contentShape(Rectangle())
    }

    private func ownAccessibilityLabel(_ state: OwnRing, stories: SocialStoryTrayAuthor?) -> String {
        switch state {
        case .sending(let progress): "Tvoje Story se nahrává, \(Int((progress * 100).rounded())) %"
        case .failed: "Tvoje Story se nenahrála. Klepnutím zkusíš znovu nebo ji zahodíš."
        case .stories: stories.map { "Tvoje Story, \($0.allSeen ? "viděná" : "neviděná")" } ?? "Přidat Story"
        case .empty: "Přidat Story"
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundStyle(.white)
            .lineLimit(1)
            .frame(width: Self.size + 6)
    }
}

/// Zapíše globální rám kroužku pro přiblížení přehrávače.
private struct BubbleFrame: ViewModifier {
    let id: String?
    @Binding var frames: [String: CGRect]

    func body(content: Content) -> some View {
        content.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
            if let id { frames[id] = frame }
        }
    }
}
