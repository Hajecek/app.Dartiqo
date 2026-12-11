import SwiftUI

/// Akce z doku composeru. Dok je společný, akci vyřídí formulář typu
/// (otevře výběr fotky, Momentu, zápasu nebo panel ankety).
enum SocialComposerAction: Hashable {
    case photo, moment, match, poll
}

/// Jedno tlačítko formuláře v doku. Aktivní tlačítko svítí žlutě.
struct SocialComposerDockItem: Identifiable {
    let action: SocialComposerAction
    /// SF Symbol.
    let icon: String
    let title: String
    let isActive: (SocialDraft) -> Bool
    var id: SocialComposerAction { action }
}

/// Plovoucí skleněný dok nad klávesnicí: tlačítka formuláře vlevo, počet znaků vpravo.
struct SocialComposerDock: View {
    let items: [SocialComposerDockItem]
    let draft: SocialDraft
    let count: Int
    let limit: Int
    let onAction: (SocialComposerAction) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(items) { item in
                Button { onAction(item.action) } label: {
                    icon(item.icon, item.title, active: item.isActive(draft))
                }
            }
            Spacer(minLength: 8)
            SocialComposerCounter(count: count, limit: limit)
                .padding(.trailing, 10)
        }
        .buttonStyle(SocialTileStyle())
        .padding(6)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private func icon(_ icon: String, _ title: String, active: Bool) -> some View {
        Image(systemName: icon)
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(active ? .black : .white.opacity(0.85))
            .frame(width: 46, height: 46)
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
