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

    private var finishedMatches: [Match] { Self.finishedMatches(store.matches) }

    /// Zápasy, které jde sdílet (příspěvek i nálepka Story), nejvýš 30 v původním pořadí.
    /// Jen opravdu dohrané: opuštěný zápas 0 : 0 nemá co ukázat.
    static func finishedMatches(_ matches: [Match]) -> [Match] {
        Array(matches.filter { $0.finished && $0.winner != nil && $0.states.contains { $0.legs > 0 || $0.sets > 0 } }.prefix(30))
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
            SocialComposerPickerSheet(title: "Dohrané zápasy", onClose: { picking = false }, detents: [.large]) {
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
                        Self.matchRow(match, selected: selectedID == match.id)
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

    /// Řádek dohraného zápasu ve výběru (sdílí ho i výběr nálepky Story).
    static func matchRow(_ match: Match, selected: Bool) -> some View {
        let card = SocialMatchCard(match: match)
        let stats = [
            card.oneEighties > 0 ? "\(card.oneEighties)× 180" : nil,
            card.highestCheckout.flatMap { $0 > 0 ? "zavření \($0)" : nil },
            card.players.compactMap(\.bestLeg).min().map { "leg na \($0) šipek" }
        ].compactMap { $0 }
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(card.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(card.mode)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Text((match.completedAt ?? match.createdAt).formatted(.dateTime.day().month(.abbreviated).hour().minute()))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.45))
            }
            VStack(spacing: 8) {
                ForEach(Array(card.players.enumerated()), id: \.offset) { _, player in
                    HStack(spacing: 10) {
                        Image(systemName: player.winner ? "crown.fill" : "circle.fill")
                            .font(.system(size: player.winner ? 12 : 5, weight: .bold))
                            .foregroundStyle(player.winner ? Theme.brand : .white.opacity(0.3))
                            .frame(width: 16)
                        Text(player.name)
                            .font(.system(size: 15, weight: player.winner ? .bold : .semibold))
                            .foregroundStyle(.white.opacity(player.winner ? 1 : 0.75))
                            .lineLimit(1)
                        Spacer(minLength: 8)
                        if let average = player.average {
                            Text("Ø \(average.formatted(.number.precision(.fractionLength(1))))")
                                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                .foregroundStyle(.white.opacity(0.55))
                        }
                        Text("\(player.score)")
                            .font(.system(size: 20, weight: .heavy).monospacedDigit())
                            .foregroundStyle(player.winner ? Theme.brand : .white)
                            .frame(minWidth: 26, alignment: .trailing)
                    }
                }
            }
            if !stats.isEmpty {
                HStack(spacing: 6) {
                    ForEach(stats, id: \.self) { stat in
                        Text(stat)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white.opacity(0.8))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(.white.opacity(0.08), in: Capsule())
                    }
                }
            }
        }
        .padding(16)
        .background(SocialCardBackground())
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Theme.brand, lineWidth: selected ? 1.5 : 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
