import SwiftUI

// MARK: - Scéna týmu

/// Jeden hráč na scéně (sestava v otevřeném kole i body uzavřeného kola).
struct FantasyStageSlot: Identifiable, Equatable {
    var id: String { slot }
    var slot: String
    var playerId: Int?
    var name: String?
    /// Spodní štítek: cena v otevřeném kole, body ve výsledcích.
    var value: String?
    var valueHighlight = false
    var captain = false
    var vice = false
    var role = false
    var warning = false
    var incoming = false
    var faded = false
}

/// Grafická sestava: pět hráčských karet nad terčem ve formaci 1–2–2 (Superstar vpředu, pak Elite a Challenger,
/// vzadu Contender a Underdog). Prázdné místo je přerušovaný kruh s plusem.
struct FantasyStage: View {
    var slots: [FantasyStageSlot]
    var editable = true
    /// Barva klubu pro pozadí hracího pole.
    var accent: Color = Theme.brand
    var onTap: (FantasyStageSlot) -> Void

    private let rows: [[String]] = [["SUPERSTAR"], ["ELITE", "CHALLENGER"], ["CONTENDER", "UNDERDOG"]]

    var body: some View {
        GlassEffectContainer(spacing: 20) {
            VStack(spacing: 12) {
                ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                    HStack(spacing: i == 0 ? 0 : 26) {
                        ForEach(row, id: \.self) { code in
                            let s = slots.first { $0.slot == code } ?? FantasyStageSlot(slot: code)
                            Button { onTap(s) } label: { FantasyStagePlayer(slot: s, editable: editable) }
                                .buttonStyle(FantasyPressStyle())
                                .disabled(!editable && s.playerId == nil)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 26)
        .frame(maxWidth: .infinity)
        // Hrací pole je samostatná vystouplá plocha: rozmazané barvy uvnitř, světlá hrana nahoře a záře pod ním
        .background { FantasyStageBackdrop(accent: accent) }
        .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.32), .white.opacity(0.06), accent.opacity(0.25)],
                                             startPoint: .top, endPoint: .bottom), lineWidth: 1)
        }
        .shadow(color: accent.opacity(0.22), radius: 28, y: 14)
        .shadow(color: .black.opacity(0.6), radius: 10, y: 6)
        .padding(.horizontal, 16)
    }
}

/// Hráčská karta na scéně: portrét s iniciálami v barvě kategorie, odznaky (C/V, role, nový, varování),
/// jméno a hodnota (cena v otevřeném kole, body ve výsledcích). Skleněná karta podle systému.
struct FantasyStagePlayer: View {
    var slot: FantasyStageSlot
    var editable: Bool

    var body: some View {
        let color = FantasyStyle.categoryColor(slot.slot)
        VStack(spacing: 7) {
            portrait(color)
                .overlay(alignment: .topTrailing) { badge.offset(x: 6, y: -4) }
                .overlay(alignment: .topLeading) { flag.offset(x: -8, y: -4) }
            Text(slot.name.map(Self.shortName) ?? FantasyCategory(rawValue: slot.slot)?.name ?? slot.slot)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(slot.name == nil ? .secondary : .primary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            valueChip(color)
        }
        .padding(.top, 12)
        .padding(.bottom, 10)
        .padding(.horizontal, 8)
        .frame(width: 112)
        .glassEffect(.regular.tint(slot.incoming ? color.opacity(0.25) : .clear).interactive(), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .opacity(slot.faded ? 0.5 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibility)
    }

    @ViewBuilder private func portrait(_ color: Color) -> some View {
        if slot.name == nil {
            Circle()
                .strokeBorder(color.opacity(0.8), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                .background(Circle().fill(color.opacity(0.08)))
                .overlay(Image(systemName: "plus").font(.title3.weight(.bold)).foregroundStyle(color))
                .frame(width: 58, height: 58)
        } else {
            Text(initials)
                .font(.system(size: 19, weight: .black).width(.expanded))
                .foregroundStyle(.black.opacity(0.82))
                .frame(width: 58, height: 58)
                .background(Circle().fill(LinearGradient(colors: [color, color.opacity(0.55)], startPoint: .topLeading, endPoint: .bottomTrailing)))
                .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1))
                .padding(3)
                .overlay(Circle().strokeBorder(slot.captain ? Theme.brand : color.opacity(0.35), lineWidth: slot.captain ? 2.5 : 1.5))
                .shadow(color: color.opacity(slot.incoming ? 0.8 : 0.3), radius: slot.incoming ? 12 : 6, y: 3)
        }
    }

    private func valueChip(_ color: Color) -> some View {
        Text(slot.value ?? (slot.name == nil ? (editable ? "Přidat" : "—") : "—"))
            .font(.system(size: 13, weight: .heavy).width(.expanded))
            .monospacedDigit()
            .foregroundStyle(slot.valueHighlight ? .black : (slot.name == nil ? color : .white))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .contentTransition(.numericText())
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity)
            .background(slot.valueHighlight ? Theme.brand : color.opacity(slot.name == nil ? 0.12 : 0.22), in: Capsule())
    }

    private var initials: String {
        (slot.name ?? "").split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined()
    }

    @ViewBuilder private var badge: some View {
        if slot.captain {
            FantasyArmband(letter: "C")
        } else if slot.vice {
            FantasyArmband(letter: "V", filled: false).background(Color.black, in: Circle())
        }
    }

    @ViewBuilder private var flag: some View {
        if slot.warning {
            Image(systemName: "exclamationmark")
                .font(.system(size: 11, weight: .black))
                .foregroundStyle(.black)
                .frame(width: 20, height: 20)
                .background(Color.orange, in: Circle())
        } else if slot.incoming {
            Text("NOVÝ")
                .font(.system(size: 9, weight: .black))
                .foregroundStyle(.black)
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(.white, in: Capsule())
        } else if slot.role {
            Image(systemName: "bolt.fill")
                .font(.system(size: 10, weight: .black))
                .foregroundStyle(.black)
                .frame(width: 20, height: 20)
                .background(Theme.brand, in: Circle())
        }
    }

    /// „Michael van Gerwen“ → „M. van Gerwen“, krátká jména beze změny.
    static func shortName(_ name: String) -> String {
        let parts = name.split(separator: " ")
        guard parts.count > 1, name.count > 12, let first = parts.first?.first else { return name }
        return "\(first). " + parts.dropFirst().joined(separator: " ")
    }

    private var accessibility: String {
        let cat = FantasyCategory(rawValue: slot.slot)?.name ?? slot.slot
        guard let name = slot.name else { return "\(cat): volné místo" }
        var parts = [cat, name]
        if let v = slot.value { parts.append(v) }
        if slot.captain { parts.append("kapitán") }
        if slot.vice { parts.append("vicekapitán") }
        if slot.warning { parts.append("vyžaduje pozornost") }
        if slot.incoming { parts.append("nový, neuložený") }
        return parts.joined(separator: ", ")
    }
}

/// Šipkařský dres s krátkým rukávem a límečkem (jednotkový obrys 100 × 90).
struct FantasyShirt: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 100, sy = rect.height / 90
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy) }
        var path = Path()
        path.move(to: p(36, 4))
        path.addQuadCurve(to: p(64, 4), control: p(50, 16))
        path.addLine(to: p(84, 10))
        path.addLine(to: p(100, 30))
        path.addLine(to: p(88, 42))
        path.addLine(to: p(80, 36))
        path.addLine(to: p(81, 86))
        path.addQuadCurve(to: p(19, 86), control: p(50, 92))
        path.addLine(to: p(20, 36))
        path.addLine(to: p(12, 42))
        path.addLine(to: p(0, 30))
        path.addLine(to: p(16, 10))
        path.closeSubpath()
        return path
    }
}

/// Boční vzor dresu.
struct FantasyShirtFlame: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 100, sy = rect.height / 90
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy) }
        var path = Path()
        for mirror in [false, true] {
            let x: (CGFloat) -> CGFloat = { mirror ? 100 - $0 : $0 }
            path.move(to: p(x(0), 90))
            path.addLine(to: p(x(0), 40))
            path.addQuadCurve(to: p(x(30), 58), control: p(x(14), 52))
            path.addQuadCurve(to: p(x(22), 72), control: p(x(32), 66))
            path.addQuadCurve(to: p(x(36), 90), control: p(x(26), 84))
            path.closeSubpath()
        }
        return path
    }
}

/// Pozadí scény: tmavá aréna se světlem shora a terčem v perspektivě jako podlahou.
struct FantasyArena: View {
    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                Gradient(colors: [Color.white.opacity(0.06), Color.white.opacity(0.015)]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))

            // Terč: 20 výsečí, dvojité a trojité pole, bull. Zploštěný do perspektivy.
            let center = CGPoint(x: size.width / 2, y: size.height * 0.56)
            let r = min(size.width * 0.62, size.height * 0.95)
            var board = ctx
            board.translateBy(x: center.x, y: center.y)
            board.scaleBy(x: 1, y: 0.46)
            board.opacity = 0.55
            let dark = Color(white: 0.085), light = Color(white: 0.13)
            let red = Color(red: 0.55, green: 0.1, blue: 0.12), green = Color(red: 0.08, green: 0.4, blue: 0.22)
            let rings: [(CGFloat, CGFloat, Bool)] = [(0.62, 1.0, false), (0.58, 0.62, true), (0.12, 0.58, false), (0.08, 0.12, true)]
            for i in 0..<20 {
                let a0 = Angle.degrees(Double(i) * 18 - 99), a1 = Angle.degrees(Double(i + 1) * 18 - 99)
                for (inner, outer, scoring) in rings {
                    var seg = Path()
                    seg.addArc(center: .zero, radius: r * outer, startAngle: a0, endAngle: a1, clockwise: false)
                    seg.addArc(center: .zero, radius: r * inner, startAngle: a1, endAngle: a0, clockwise: true)
                    seg.closeSubpath()
                    let even = i % 2 == 0
                    board.fill(seg, with: .color(scoring ? (even ? red : green).opacity(0.55) : (even ? dark : light)))
                }
            }
            board.fill(Path(ellipseIn: CGRect(x: -r * 0.08, y: -r * 0.08, width: r * 0.16, height: r * 0.16)), with: .color(green.opacity(0.6)))
            board.fill(Path(ellipseIn: CGRect(x: -r * 0.035, y: -r * 0.035, width: r * 0.07, height: r * 0.07)), with: .color(red.opacity(0.8)))
            board.stroke(Path(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)), with: .color(Theme.brand.opacity(0.35)), lineWidth: 2)

            // Světlo reflektoru a odlesk
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .radialGradient(
                Gradient(colors: [Color.white.opacity(0.10), .clear]),
                center: CGPoint(x: size.width / 2, y: 0), startRadius: 0, endRadius: size.height * 0.75))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Výběr hráče (trh jako list)

/// Trh otevřený z hráče na scéně: rovnou na jeho kategorii; výběr přidá hráče do rozpracované sestavy a zavře se.
struct FantasyPickSheet: View {
    var category: FantasyCategory
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            FantasyMarketTab(initialCategory: category) { dismiss() }
                .navigationTitle("Výběr hráče")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Zavřít", systemImage: "xmark") { dismiss() }
                    }
                }
        }
        .environment(\.colorScheme, .dark)
    }
}
