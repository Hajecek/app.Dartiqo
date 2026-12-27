import SwiftUI

/// Akce z doku composeru. Akce formuláře (fotka, Moment, zápas, anketa, kvíz, This or That, výzva, hledám soupeře) vyřídí formulář typu,
/// společné akce (zmínka, tag, místo, komentáře, náhled) kostra.
enum SocialComposerAction: Hashable {
    case photo, moment, match, poll, achievement, quiz, thisOrThat, challenge, opponent
    case mention, hashtag, location, comments, preview

    /// Společné tlačítko doku (stejné pro všechny druhy).
    var isCommon: Bool {
        switch self {
        case .mention, .hashtag, .location, .comments, .preview: true
        case .photo, .moment, .match, .poll, .achievement, .quiz, .thisOrThat, .challenge, .opponent: false
        }
    }
}

/// Jedno tlačítko formuláře v doku. Aktivní tlačítko svítí žlutě.
struct SocialComposerDockItem: Identifiable {
    let action: SocialComposerAction
    /// SF Symbol.
    let icon: String
    let title: String
    let isActive: (SocialDraft) -> Bool
    var isEnabled: (SocialDraft) -> Bool = { _ in true }
    var id: SocialComposerAction { action }

    init(action: SocialComposerAction, icon: String, title: String, isActive: @escaping (SocialDraft) -> Bool, isEnabled: @escaping (SocialDraft) -> Bool = { _ in true }) {
        self.action = action
        self.icon = icon
        self.title = title
        self.isActive = isActive
        self.isEnabled = isEnabled
    }

    /// Společná tlačítka za tlačítky formuláře: @, #, místo, komentáře a náhled.
    static let common: [SocialComposerDockItem] = [
        SocialComposerDockItem(action: .mention, icon: "at", title: "Zmínit hráče") { _ in false },
        SocialComposerDockItem(action: .hashtag, icon: "number", title: "Přidat tag") { _ in false },
        SocialComposerDockItem(action: .location, icon: "mappin.and.ellipse", title: "Místo") { $0.location != nil },
        SocialComposerDockItem(action: .comments, icon: "bubble.left.and.bubble.right.fill", title: "Komentáře", isActive: { $0.comments != .off }, isEnabled: { $0.audience != .me }),
        SocialComposerDockItem(action: .preview, icon: "eye", title: "Náhled") { _ in false }
    ]
}

/// Plovoucí skleněný dok nad klávesnicí: tlačítka formuláře, oddělovač a společná tlačítka
/// (na užším displeji jdou posunout do strany), vpravo počet znaků.
struct SocialComposerDock: View {
    let items: [SocialComposerDockItem]
    let draft: SocialDraft
    let count: Int
    let limit: Int
    /// Tlačítka, která nejdou použít (při úpravě pole, které po zveřejnění nejde změnit).
    var locked: Set<SocialComposerAction> = []
    /// Okraj vedle sloupce s textem (iPad).
    var side: CGFloat = 0
    let onAction: (SocialComposerAction) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ScrollView(.horizontal) {
                HStack(spacing: 2) {
                    ForEach(items) { button($0) }
                    if !items.isEmpty {
                        Capsule()
                            .fill(.white.opacity(0.14))
                            .frame(width: 1.5, height: 24)
                            .padding(.horizontal, 4)
                    }
                    ForEach(SocialComposerDockItem.common) { button($0) }
                }
            }
            .scrollIndicators(.hidden)
            .clipShape(.capsule)
            SocialComposerCounter(count: count, limit: limit)
                .padding(.trailing, 10)
                .padding(.leading, 4)
        }
        .buttonStyle(SocialTileStyle())
        .padding(6)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 16 + side)
        .padding(.bottom, 8)
    }

    private func button(_ item: SocialComposerDockItem) -> some View {
        let enabled = item.isEnabled(draft) && !locked.contains(item.action)
        return Button { onAction(item.action) } label: {
            icon(item.icon, item.title, active: item.isActive(draft) && enabled)
        }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
    }

    private func icon(_ icon: String, _ title: String, active: Bool) -> some View {
        Image(systemName: icon)
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(active ? .black : .white.opacity(0.85))
            .frame(width: 42, height: 42)
            .background(active ? Theme.brand : .clear, in: Circle())
            .contentShape(Circle())
            .animation(.snappy, value: active)
            .accessibilityLabel(title)
            .accessibilityAddTraits(active ? .isSelected : [])
    }
}

/// Počet znaků s kroužkem. Číslo se ukáže až těsně před limitem.
struct SocialComposerCounter: View {
    let count: Int
    let limit: Int

    var body: some View {
        let progress = min(1, Double(count) / Double(limit))
        let left = limit - count
        HStack(spacing: 6) {
            if left < 200 {
                Text("\(left)")
                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                    .foregroundStyle(left < 0 ? .red : .orange)
            }
            ZStack {
                Circle().stroke(.white.opacity(0.14), lineWidth: 2.5)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(left < 0 ? .red : (left < 200 ? .orange : Theme.brand), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 22, height: 22)
        }
        .opacity(count == 0 ? 0.35 : 1)
        .animation(.snappy, value: progress)
        .accessibilityLabel("Zbývá \(left) znaků")
    }
}
