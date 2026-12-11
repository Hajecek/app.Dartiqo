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
    /// Odkaz z přehrávače, který se otevře po zavření coveru.
    @State private var pendingLink: SocialLink?
    @Environment(\.openURL) private var openURL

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
                SocialStoryPlayerView(model: model, startAuthor: start.id) { link in
                    pendingLink = link
                }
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
        playing = Start(id: author.id)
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
    /// vytvoří novou; bez Stories vytvoří novou klepnutí kamkoli.
    private func ownBubble(_ author: SocialAuthor, stories: SocialStoryTrayAuthor?) -> some View {
        VStack(spacing: 6) {
            ZStack(alignment: .bottomTrailing) {
                SocialAvatar(author: author, size: Self.size - 12)
                    .frame(width: Self.size, height: Self.size)
                    .overlay {
                        if let stories { ring(stories) }
                    }
                    .contentShape(Circle())
                    .onTapGesture {
                        if let stories { play(stories) } else { create() }
                    }
                    .onLongPressGesture(minimumDuration: 0.4) { create() }
                Button(action: create) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(Theme.onAccent)
                        .frame(width: Self.badge, height: Self.badge)
                        .background(Circle().fill(Theme.brand))
                        .overlay { Circle().strokeBorder(Theme.brandBlack, lineWidth: 2) }
                        .frame(width: 36, height: 36, alignment: .bottomTrailing)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            label("Tvoje Story")
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stories.map { "Tvoje Story, \($0.allSeen ? "viděná" : "neviděná")" } ?? "Přidat Story")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            if let stories { play(stories) } else { create() }
        }
        .accessibilityActions {
            if stories != nil {
                Button("Přidat Story", action: create)
            }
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
