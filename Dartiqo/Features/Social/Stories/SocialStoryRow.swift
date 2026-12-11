import SwiftUI

/// Řada Stories nahoře ve feedu: vlastní kroužek první, pak autoři v pořadí z modelu.
/// Klepnutí otevře celoobrazovkový přehrávač; odkaz z přehrávače (profil, #tag) se otevře
/// až po jeho zavření přes `openURL`, který obsluhuje `.socialLinkRouting()` nad feedem.
struct SocialStoryRow: View {
    let model: SocialStoriesModel
    var onCreate: (() -> Void)?

    @State private var playing: Start?
    /// Odkaz z přehrávače, který se otevře po zavření coveru.
    @State private var pendingLink: SocialLink?
    @Environment(\.openURL) private var openURL

    /// Průměr kroužku.
    private static let size: CGFloat = 68

    init(model: SocialStoriesModel, onCreate: (() -> Void)? = nil) {
        self.model = model
        self.onCreate = onCreate
    }

    private struct Start: Identifiable {
        let id: String
    }

    var body: some View {
        let authors = model.authors(now: .now)
        let mine = authors.first { $0.stories.contains(where: \.mine) }
        let others = authors.filter { $0.id != mine?.id }
        // Prázdná řada bez „+“ (i při prvním načtení) se vůbec nevykreslí.
        // Během přehrávání zůstane, jinak by s ní zmizel i otevřený přehrávač.
        if !authors.isEmpty || onCreate != nil || playing != nil {
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 14) {
                    if let mine {
                        bubble(mine, name: "Tvoje Story")
                    } else if let onCreate {
                        createBubble(onCreate)
                    }
                    ForEach(others) { author in
                        bubble(author, name: author.author.displayName)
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

    private func bubble(_ author: SocialStoryTrayAuthor, name: String) -> some View {
        let seen = author.allSeen
        return Button {
            pendingLink = nil
            playing = Start(id: author.id)
        } label: {
            VStack(spacing: 6) {
                SocialAvatar(author: author.author, size: Self.size - 12)
                    .frame(width: Self.size, height: Self.size)
                    .overlay {
                        Circle().strokeBorder(seen ? Color.white.opacity(0.25) : Theme.brand, lineWidth: seen ? 2 : 3)
                    }
                label(name)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Story hráče \(author.author.displayName), \(seen ? "viděná" : "neviděná")")
        .accessibilityAddTraits(.isButton)
    }

    private func createBubble(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Circle()
                    .fill(Color.white.opacity(0.12))
                    .overlay {
                        Image(systemName: "plus")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(Theme.brand)
                    }
                    .overlay { Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 2) }
                    .frame(width: Self.size, height: Self.size)
                label("Tvoje Story")
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Přidat Story")
        .accessibilityAddTraits(.isButton)
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundStyle(.white)
            .lineLimit(1)
            .frame(width: Self.size + 6)
    }
}
