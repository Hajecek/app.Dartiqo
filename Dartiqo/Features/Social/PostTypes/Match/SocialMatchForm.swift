import SwiftUI

/// Formulář druhu Zápas: dnešní výběr dohraného zápasu a jeho karta.
struct SocialMatchForm: SocialPostTypeForm {
    @Binding var draft: SocialDraft
    @Binding var action: SocialComposerAction?

    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var picking = false
    @State private var showAll = false
    /// Vybraný zápas (karta v konceptu nemá id zápasu, jen to, co ukazuje).
    @State private var selectedID: UUID?

    init(draft: Binding<SocialDraft>, action: Binding<SocialComposerAction?>) {
        _draft = draft
        _action = action
    }

    static let dockItems: [SocialComposerDockItem] = [
        SocialComposerDockItem(action: .match, icon: "target", title: "Zápas") { $0.match != nil }
    ]

    static func isValid(_ draft: SocialDraft) -> Bool { draft.match != nil }

    static func placeholder(_ draft: SocialDraft) -> String { "Jak se hrálo?" }

    static func hasContent(_ draft: SocialDraft) -> Bool { draft.match != nil }

    private var finishedMatches: [Match] {
        // Jen opravdu dohrané: opuštěný zápas 0 : 0 nemá co ukázat.
        Array(store.matches.filter { $0.finished && $0.winner != nil && $0.states.contains { $0.legs > 0 || $0.sets > 0 } }.prefix(30))
    }

    private var spring: Animation? {
        reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86)
    }

    var body: some View {
        Group {
            if let card = draft.match {
                SocialMatchCardView(match: card)
                    .padding(.top, 6)
                    .overlay(alignment: .topTrailing) {
                        // Křížek sedí na rohu karty, ať nepřekryje skóre.
                        SocialComposerRemoveButton {
                            draft.match = nil
                            selectedID = nil
                        }
                        .offset(x: 14, y: -14)
                    }
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.94, anchor: .top).combined(with: .opacity))
            } else {
                SocialComposerAddTile(icon: "target", title: "Vybrat zápas") { picking = true }
            }
        }
        .onChange(of: action) { _, new in handle(new) }
        .onAppear { handle(action) }
        .sheet(isPresented: $picking) {
            SocialComposerPickerSheet(title: "Dohrané zápasy", onClose: { picking = false }) {
                matchList
            }
        }
    }

    private func handle(_ action: SocialComposerAction?) {
        guard let action else { return }
        self.action = nil
        if action == .match { picking = true }
    }

    // MARK: Výběr zápasu

    @ViewBuilder
    private var matchList: some View {
        if finishedMatches.isEmpty {
            SocialComposerEmptyHint(text: "Zatím nemáš dohraný zápas. Po zápase ho tu najdeš.")
        } else {
            LazyVStack(spacing: 10) {
                ForEach(showAll ? finishedMatches : Array(finishedMatches.prefix(8))) { match in
                    Button {
                        selectedID = match.id
                        draft.match = SocialMatchCard(match: match)
                        picking = false
                    } label: {
                        matchRow(match, selected: selectedID == match.id)
                    }
                    .buttonStyle(SocialTileStyle())
                }
                if !showAll && finishedMatches.count > 8 {
                    Button("Zobrazit další (\(finishedMatches.count - 8))") {
                        withAnimation(spring) { showAll = true }
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }
            }
        }
    }

    private func matchRow(_ match: Match, selected: Bool) -> some View {
        let card = SocialMatchCard(match: match)
        let winner = card.players.first(where: \.winner)?.name
        return HStack(spacing: 12) {
            Image(systemName: "target")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(selected ? .black : Theme.brand)
                .frame(width: 40, height: 40)
                .background(selected ? Theme.brand : Theme.brand.opacity(0.14), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(card.title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text([card.mode, card.scoreLabel, winner.map { "vyhrál \($0)" }].compactMap { $0 }.joined(separator: " · "))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Text((match.completedAt ?? match.createdAt).formatted(.dateTime.day().month(.abbreviated)))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.45))
        }
        .padding(12)
        .background(SocialCardBackground())
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Theme.brand, lineWidth: selected ? 1.5 : 0)
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
