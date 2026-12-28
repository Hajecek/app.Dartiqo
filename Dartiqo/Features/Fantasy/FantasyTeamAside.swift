import SwiftUI

// Karty vedle velké sestavy v okně iPadu. Na telefonu je totéž v pruhu klubu a v menu.

extension View {
    /// Obsah jako karta s nadpisem. Vypnutá nechá obsah tak, jak je na telefonu.
    func fantasyPanel(_ title: String, on: Bool) -> some View {
        VStack(alignment: .leading, spacing: on ? 12 : 0) {
            if on { FantasyPanelTitle(title: title) }
            self
        }
        .padding(on ? 18 : 0)
        .background(on ? FantasyStyle.surface : .clear, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .padding(.horizontal, on ? 12 : 0)
    }
}

struct FantasyPanelTitle: View {
    var title: String
    var trailing: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title).font(.caption2.weight(.heavy)).kerning(1.2)
            Spacer(minLength: 0)
            if let trailing { Text(trailing).font(.caption.weight(.semibold)) }
        }
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Poslední vyhodnocené kolo: body, pořadí a sloupce posledních kol. Klepnutí otevře body kola.
struct FantasyRoundCard: View {
    var history: [FantasyHistoryRow]
    var open: () -> Void
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        let rows = history.sorted { $0.sequence < $1.sequence }
        if let last = rows.last {
            let recent = Array(rows.suffix(8))
            let top = max(recent.map(\.points).max() ?? 1, 1)
            Button(action: open) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        FantasyPanelTitle(title: last.name.uppercased())
                        Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
                    }
                    HStack(alignment: .bottom, spacing: 16) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("\(FantasyText.points(last.points)) b.")
                                .font(FantasyStyle.display(30)).kerning(-1)
                                .contentTransition(.numericText())
                            Text(last.rank.map { "\($0). v kole" } ?? "Pořadí zatím není")
                                .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        Spacer(minLength: 0)
                        HStack(alignment: .bottom, spacing: 5) {
                            ForEach(recent) { row in
                                Capsule()
                                    .fill(row.id == last.id ? store.clubColor : .white.opacity(0.18))
                                    .frame(width: 9, height: max(6, 52 * row.points / top))
                            }
                        }
                        .frame(height: 52, alignment: .bottom)
                        .accessibilityHidden(true)
                    }
                }
                .foregroundStyle(.white)
                .padding(18)
                .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(FantasyPressStyle())
            .accessibilityHint("Otevře body kola")
            .padding(.horizontal, 12)
        }
    }
}

/// Taktické karty klubu a kolik jich zbývá. Klepnutí otevře jejich použití.
struct FantasyChipsCard: View {
    var open: () -> Void
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        let chips = store.chips
        if !chips.isEmpty {
            Button(action: open) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        FantasyPanelTitle(title: "TAKTICKÉ KARTY")
                        if store.team?.editable == true {
                            Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
                        }
                    }
                    VStack(spacing: 10) { ForEach(chips) { row($0) } }
                }
                .foregroundStyle(.white)
                .padding(18)
                .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(FantasyPressStyle())
            // Použít nebo zrušit kartu jde jen do uzávěrky
            .disabled(store.team?.editable != true)
            .accessibilityHint("Otevře taktické karty")
            .padding(.horizontal, 12)
        }
    }

    private func row(_ chip: FantasyChips.Chip) -> some View {
        HStack(spacing: 12) {
            Image(systemName: FantasyText.chipSymbol(chip.code))
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(chip.activeNow ? .black : store.clubColor)
                .frame(width: 34, height: 34)
                .background(chip.activeNow ? store.clubColor : store.clubColor.opacity(0.13), in: Circle())
            Text(chip.name).font(.subheadline.weight(.bold))
            Spacer(minLength: 8)
            Text(chip.activeNow ? "hraje se" : "\(chip.left) z \(chip.granted)")
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(chip.activeNow ? AnyShapeStyle(store.clubColor) : AnyShapeStyle(.secondary))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .opacity(chip.left > 0 || chip.activeNow ? 1 : 0.45)
    }
}
