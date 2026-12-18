import SwiftUI

extension FantasyAutopick: Identifiable {
    var id: String { players.map { String($0.playerId) }.joined(separator: "-") }
}

// MARK: - Detail hráče v sestavě

struct FantasyPlayerSheet: View {
    var slot: FantasyStore.SlotView
    var openMarket: () -> Void
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 14) {
                    FantasyPlayerAvatar(name: slot.name ?? "", category: slot.slot, size: 64)
                    VStack(alignment: .leading, spacing: 6) {
                        FantasyCategoryTag(code: slot.slot, showMultiplier: true)
                        Text(slot.name ?? "").font(FantasyStyle.display(24)).kerning(-0.6).foregroundStyle(.white)
                    }
                }
                if let o = slot.owned {
                    HStack {
                        FantasyStat(label: "Nákup", value: o.purchasePrice.display)
                        FantasyStat(label: "Trh", value: o.marketPrice.display)
                        FantasyStat(label: "Prodej", value: o.sellingPrice.display, tint: Theme.brand)
                    }
                    if let r = o.rotation {
                        HStack(spacing: 6) {
                            ForEach(0..<r.max, id: \.self) { i in
                                Capsule().fill(i < r.used ? (r.blocked ? Color.orange : Theme.brand) : Color.white.opacity(0.15)).frame(height: 6)
                            }
                        }
                        Text(r.blocked ? "Rotace vyčerpaná – znovu od kola \(r.availableFromSequence ?? 0)." : "Nasazení v posledních 10 kolech: \(r.used) z \(r.max).")
                            .font(.system(size: 13)).foregroundStyle(FantasyStyle.dim)
                    }
                    Text("Prodej vrací nákupní cenu a polovinu zhodnocení; ztrátu neseš celou.")
                        .font(.system(size: 12)).foregroundStyle(FantasyStyle.dim)
                }

                if store.team?.editable == true, let id = slot.playerId {
                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            choice("Kapitán", symbol: "c.circle.fill", on: store.effectiveCaptain == id) { store.setCaptain(id) }
                            choice("Vicekapitán", symbol: "v.circle.fill", on: store.effectiveVice == id) { store.setVice(id) }
                        }
                        Text("TAKTICKÁ ROLE").font(.system(size: 12, weight: .heavy)).kerning(1.4).foregroundStyle(FantasyStyle.dim).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
                        ForEach(FantasyText.roles(profile: store.team?.gameweek?.scoringProfile ?? "BASIC"), id: \.self) { role in
                            let on = store.effectiveRole(id) == role
                            Button { store.setRole(on ? nil : role, for: id) } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(FantasyText.role(role) ?? role).font(.system(size: 15, weight: .heavy))
                                        Text(FantasyText.roleHelp(role)).font(.system(size: 12)).opacity(0.65)
                                    }
                                    Spacer()
                                    Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                }
                                .foregroundStyle(on ? .black : .white)
                                .padding(14)
                                .background(on ? Theme.brand : FantasyStyle.raised, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            .buttonStyle(FantasyPressStyle())
                        }
                        HStack(spacing: 10) {
                            if slot.incoming {
                                Button("Vrátit změnu") { store.revert(slot: slot.slot); dismiss() }
                                    .buttonStyle(FantasyPrimaryButtonStyle(enabled: false))
                            }
                            Button("Vyměnit hráče") { dismiss(); openMarket() }
                                .buttonStyle(FantasyPrimaryButtonStyle())
                        }
                        .padding(.top, 8)
                    }
                }
            }
            .padding(22)
        }
        .environment(\.colorScheme, .dark)
    }

    private func choice(_ title: String, symbol: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.system(size: 15, weight: .heavy))
                .foregroundStyle(on ? .black : .white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(on ? Theme.brand : FantasyStyle.raised, in: Capsule())
        }
        .buttonStyle(FantasyPressStyle())
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

// MARK: - Karty

struct FantasyChipsSheet: View {
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirming: FantasyChips.Chip?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Taktické karty").font(FantasyStyle.display(28)).kerning(-0.8).foregroundStyle(.white)
                Text("Nejvýš jedna karta na kolo. Zrušit ji jde jen do uzávěrky.").font(.system(size: 14)).foregroundStyle(FantasyStyle.dim)
                ForEach(store.chips) { chip in
                    HStack(spacing: 14) {
                        Image(systemName: FantasyText.chipSymbol(chip.code))
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(chip.activeNow ? .black : Theme.brand)
                            .frame(width: 40)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(chip.name).font(.system(size: 16, weight: .heavy))
                            Text(chip.description).font(.system(size: 13)).opacity(0.7)
                            Text("Zbývá \(chip.left) z \(chip.granted)").font(.system(size: 12, weight: .bold)).opacity(0.55)
                        }
                        .foregroundStyle(chip.activeNow ? .black : .white)
                        Spacer()
                        if chip.activeNow {
                            Button("Zrušit") { Task { await store.deactivate() } }
                                .font(.system(size: 14, weight: .heavy)).foregroundStyle(.black)
                        } else if chip.availableNow {
                            Button("Použít") { confirming = chip }
                                .font(.system(size: 14, weight: .heavy)).foregroundStyle(Theme.brand)
                        }
                    }
                    .padding(16)
                    .background(chip.activeNow ? Theme.brand : FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .opacity(chip.availableNow || chip.activeNow ? 1 : 0.45)
                }
            }
            .padding(22)
        }
        .environment(\.colorScheme, .dark)
        .confirmationDialog("Použít kartu?", isPresented: Binding(get: { confirming != nil }, set: { if !$0 { confirming = nil } }), titleVisibility: .visible, presenting: confirming) { chip in
            Button("Použít \(chip.name) v tomto kole") { Task { await store.activate(chip.code) } }
        } message: { chip in
            Text(chip.description + " Kartu půjde zrušit do uzávěrky.")
        }
    }
}

// MARK: - Návrh sestavy

struct FantasyAutopickSheet: View {
    var suggestion: FantasyAutopick
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Návrh sestavy").font(FantasyStyle.display(28)).kerning(-0.8).foregroundStyle(.white)
                Text("Podle formy, dostupnosti, rotace a rozpočtu. Nic se nekoupí, dokud změnu neuložíš.")
                    .font(.system(size: 14)).foregroundStyle(FantasyStyle.dim)
                ForEach(suggestion.players) { p in
                    HStack(spacing: 12) {
                        FantasyPlayerAvatar(name: p.name, category: p.category, size: 40)
                        VStack(alignment: .leading, spacing: 3) {
                            FantasyCategoryTag(code: p.category)
                            Text(p.name).font(.system(size: 16, weight: .heavy)).foregroundStyle(.white)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(p.price.display).font(.system(size: 15, weight: .heavy)).foregroundStyle(.white)
                            Text("Ø \(FantasyText.points(p.recentPoints)) b.").font(.system(size: 12)).foregroundStyle(FantasyStyle.dim)
                        }
                    }
                    .padding(12)
                    .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                HStack {
                    FantasyStat(label: "Cena týmu", value: suggestion.cost.display)
                    FantasyStat(label: "Rozpočet", value: suggestion.budget.display)
                }
                .padding(.vertical, 6)
                Button("Převzít návrh") {
                    store.applyAutopick(suggestion)
                    dismiss()
                }
                .buttonStyle(FantasyPrimaryButtonStyle())
            }
            .padding(22)
        }
        .environment(\.colorScheme, .dark)
    }
}
