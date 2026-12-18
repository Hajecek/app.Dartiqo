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

    private var color: Color { FantasyStyle.categoryColor(slot.slot) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 16) {
                    FantasyFace(name: slot.name, photo: slot.photo, color: color, size: 84)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(slot.name ?? "").font(FantasyStyle.display(24)).kerning(-0.6).foregroundStyle(.white)
                            .lineLimit(2).minimumScaleFactor(0.7)
                        Text(FantasyPosition(rawValue: slot.slot).map { "\($0.name): \($0.effect.prefix(1).lowercased() + $0.effect.dropFirst())" } ?? FantasyCategory(rawValue: slot.slot).map { "\($0.name), body \($0.multiplier.replacingOccurrences(of: ".", with: ","))" } ?? "")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(color)
                    }
                }
                if store.team?.editable == true, let id = slot.playerId {
                    VStack(spacing: 10) {
                        if !store.isTactical { HStack(spacing: 10) {
                            choice("Kapitán", symbol: "c.circle.fill", on: store.effectiveCaptain == id) { store.setCaptain(id) }
                            choice("Vicekapitán", symbol: "v.circle.fill", on: store.effectiveVice == id) { store.setVice(id) }
                        } }
                        HStack(spacing: 10) {
                            if slot.incoming {
                                choice("Vrátit", symbol: "arrow.uturn.backward", on: false) { store.revert(slot: slot.slot); dismiss() }
                                    .accessibilityLabel("Vrátit změnu")
                            }
                            Button("Vyměnit hráče") { openMarket(); dismiss() }
                                .buttonStyle(FantasyPrimaryButtonStyle())
                        }
                    }
                    if store.isTactical {
                        FantasyPositionSwapRow(slot: slot.slot) { _ in dismiss() }
                    } else {
                        Text("Taktická role").font(.headline).foregroundStyle(.white).padding(.top, 4)
                    }
                    ForEach(store.isTactical ? [] : FantasyText.roles(profile: store.team?.gameweek?.scoringProfile ?? "BASIC"), id: \.self) { role in
                        let on = store.effectiveRole(id) == role
                        Button { store.setRole(on ? nil : role, for: id) } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(FantasyText.role(role) ?? role).font(.system(size: 15, weight: .heavy))
                                    Text(FantasyText.roleHelp(role)).font(.system(size: 13)).opacity(0.65)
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
                }
                if let o = slot.owned {
                    VStack(spacing: 10) {
                        detail("Nákupní cena", o.purchasePrice.display)
                        detail("Cena na trhu", o.marketPrice.display)
                        detail("Při prodeji dostaneš", o.sellingPrice.display)
                        if let r = o.rotation, !store.isTactical || r.blocked {
                            detail("Nasazení v posledních 10 kolech", "\(r.used) z \(r.max)", tint: r.blocked ? .orange : .white)
                        }
                    }
                    .padding(.top, 4)
                    if let r = o.rotation, r.blocked {
                        Text("Hráč musí odpočívat, znovu nastoupí v kole \(r.availableFromSequence ?? 0).")
                            .font(.footnote).foregroundStyle(.orange)
                    }
                    Text("Prodej vrací nákupní cenu a polovinu zhodnocení; ztrátu neseš celou.")
                        .font(.footnote).foregroundStyle(FantasyStyle.dim)
                }
                if store.isTactical, let id = slot.playerId { FantasyTacticalProfile(playerID: id, slot: slot.slot) }
                FantasyPhotoCredit(photo: slot.photo)
            }
            .padding(22)
            .padding(.top, 8)
        }
        .scrollIndicators(.hidden)
        .presentationBackground(Color.black)
        .presentationDragIndicator(.visible)
        .environment(\.colorScheme, .dark)
    }

    private func detail(_ label: String, _ value: String, tint: Color = .white) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).fontWeight(.bold).monospacedDigit().foregroundStyle(tint)
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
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
                Text(store.isTactical ? "Nejlepší pětice, která se vejde do rozpočtu, rozmístěná podle vhodnosti na pozice. Nic se nekoupí, dokud změnu neuložíš." : "Podle formy, dostupnosti, rotace a rozpočtu. Nic se nekoupí, dokud změnu neuložíš.")
                    .font(.system(size: 14)).foregroundStyle(FantasyStyle.dim)
                ForEach(suggestion.players) { p in
                    HStack(spacing: 12) {
                        FantasyPlayerAvatar(name: p.name, category: p.slot, size: 40, photo: p.photo)
                        VStack(alignment: .leading, spacing: 3) {
                            FantasyCategoryTag(code: p.slot)
                            Text(p.name).font(.system(size: 16, weight: .heavy)).foregroundStyle(.white)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(p.price.display).font(.system(size: 15, weight: .heavy)).foregroundStyle(.white)
                            if let points = p.recentPoints ?? p.expectedPoints {
                                Text("\(p.recentPoints == nil ? "čekáme" : "Ø") \(FantasyText.points(p.recentPoints == nil ? points.rounded() : points)) b.").font(.system(size: 12)).foregroundStyle(FantasyStyle.dim)
                            }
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
