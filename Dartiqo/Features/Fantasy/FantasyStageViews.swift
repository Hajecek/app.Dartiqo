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

/// Grafická sestava: pět hráčů v dresech nad terčem ve formaci 1–2–2 (Superstar vpředu, pak Elite a Challenger,
/// vzadu Contender a Underdog). Prázdný slot je obrys dresu s plusem.
struct FantasyStage: View {
    var slots: [FantasyStageSlot]
    var editable = true
    var onTap: (FantasyStageSlot) -> Void

    private let rows: [[String]] = [["SUPERSTAR"], ["ELITE", "CHALLENGER"], ["CONTENDER", "UNDERDOG"]]

    var body: some View {
        VStack(spacing: 6) {
            ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                HStack(spacing: i == 0 ? 0 : 54) {
                    ForEach(row, id: \.self) { code in
                        let s = slots.first { $0.slot == code } ?? FantasyStageSlot(slot: code)
                        Button { onTap(s) } label: { FantasyStagePlayer(slot: s, editable: editable) }
                            .buttonStyle(FantasyPressStyle())
                            .disabled(!editable && s.playerId == nil)
                    }
                }
            }
        }
        .padding(.top, 22)
        .padding(.bottom, 26)
        .frame(maxWidth: .infinity)
        .background(FantasyArena())
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).strokeBorder(FantasyStyle.line))
        .padding(.horizontal, 14)
    }
}

/// Postava na scéně: dres v barvě kategorie, odznaky a jmenovka s hodnotou.
struct FantasyStagePlayer: View {
    var slot: FantasyStageSlot
    var editable: Bool

    var body: some View {
        let color = FantasyStyle.categoryColor(slot.slot)
        VStack(spacing: 0) {
            ZStack {
                if slot.name == nil {
                    FantasyShirt()
                        .stroke(color.opacity(0.75), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                        .background(FantasyShirt().fill(Color.black.opacity(0.35)))
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundStyle(color)
                        .offset(y: 6)
                } else {
                    FantasyShirt()
                        .fill(LinearGradient(colors: [color, color.opacity(0.62)], startPoint: .top, endPoint: .bottom))
                        .overlay {
                            // Boční „plameny“ typické pro šipkařské dresy
                            FantasyShirtFlame().fill(Color.black.opacity(0.22)).clipShape(FantasyShirt())
                        }
                        .overlay(FantasyShirt().stroke(Color.black.opacity(0.35), lineWidth: 1))
                        .shadow(color: color.opacity(slot.incoming ? 0.9 : 0.35), radius: slot.incoming ? 14 : 8, y: 4)
                    Text(initials)
                        .font(.system(size: 17, weight: .black).width(.expanded))
                        .foregroundStyle(.black.opacity(0.78))
                        .offset(y: 8)
                }
            }
            .frame(width: 74, height: 66)
            .overlay(alignment: .bottomTrailing) { badge.offset(x: 6, y: 2) }
            .overlay(alignment: .topLeading) { flag.offset(x: -4, y: -2) }
            .opacity(slot.faded ? 0.45 : 1)

            plate
                .padding(.top, 6)
        }
        .frame(width: 112)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibility)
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
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.black, .orange)
                .symbolRenderingMode(.palette)
                .frame(width: 22, height: 22)
                .background(Color.orange, in: Circle())
        } else if slot.incoming {
            Text("NOVÝ")
                .font(.system(size: 9, weight: .black))
                .foregroundStyle(.black)
                .padding(.horizontal, 5).padding(.vertical, 3)
                .background(.white, in: Capsule())
        } else if slot.role {
            Image(systemName: "bolt.fill")
                .font(.system(size: 11, weight: .black))
                .foregroundStyle(.black)
                .frame(width: 20, height: 20)
                .background(Theme.brand, in: Circle())
        }
    }

    private var plate: some View {
        VStack(spacing: 0) {
            Text(slot.name.map(Self.shortName) ?? FantasyCategory(rawValue: slot.slot)?.name ?? slot.slot)
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(slot.name == nil ? .white.opacity(0.7) : .black)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: 21)
                .background(slot.name == nil ? Color.white.opacity(0.1) : Color.white)
            Text(slot.value ?? (slot.name == nil ? (editable ? "Vybrat" : "—") : "—"))
                .font(.system(size: 12, weight: .heavy).width(.expanded))
                .foregroundStyle(slot.valueHighlight ? .black : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .contentTransition(.numericText())
                .frame(maxWidth: .infinity, minHeight: 20)
                .background(slot.valueHighlight ? Theme.brand : Color.black.opacity(0.85))
        }
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(alignment: .top) {
            Rectangle().fill(FantasyStyle.categoryColor(slot.slot)).frame(height: 2)
        }
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
    }

    /// „Michael van Gerwen“ → „M. van Gerwen“, krátká jména beze změny.
    static func shortName(_ name: String) -> String {
        let parts = name.split(separator: " ")
        guard parts.count > 1, name.count > 13, let first = parts.first?.first else { return name }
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
                Gradient(colors: [Color(red: 0.07, green: 0.08, blue: 0.09), Color(white: 0.02)]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))

            // Terč: 20 výsečí, dvojité a trojité pole, bull. Zploštěný do perspektivy.
            let center = CGPoint(x: size.width / 2, y: size.height * 0.56)
            let r = min(size.width * 0.62, size.height * 0.95)
            var board = ctx
            board.translateBy(x: center.x, y: center.y)
            board.scaleBy(x: 1, y: 0.46)
            board.opacity = 0.9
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
            // Čára odhodu (oche)
            var oche = Path()
            oche.move(to: CGPoint(x: size.width * 0.18, y: size.height - 12))
            oche.addLine(to: CGPoint(x: size.width * 0.82, y: size.height - 12))
            ctx.stroke(oche, with: .color(Theme.brand.opacity(0.55)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Spodní menu

/// Plovoucí spodní menu modulu Fantasy.
struct FantasyBottomBar: View {
    @Binding var tab: FantasyTab
    var badges: [FantasyTab: Int] = [:]
    var dots: Set<FantasyTab> = []
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 2) {
            ForEach(FantasyTab.allCases) { t in
                Button { tab = t } label: {
                    VStack(spacing: 3) {
                        Image(systemName: t.symbol)
                            .font(.system(size: 19, weight: .semibold))
                            .frame(height: 24)
                            .overlay(alignment: .topTrailing) {
                                if let n = badges[t], n > 0 {
                                    Text("\(min(n, 99))")
                                        .font(.system(size: 10, weight: .black))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 5).frame(minWidth: 17, minHeight: 17)
                                        .background(Color.red, in: Capsule())
                                        .offset(x: 12, y: -6)
                                } else if dots.contains(t) {
                                    Circle().fill(Theme.brand).frame(width: 8, height: 8).offset(x: 6, y: -2)
                                }
                            }
                        Text(t.title)
                            .font(.system(size: 10, weight: .bold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(t == tab ? Theme.brand : .white.opacity(0.62))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background {
                        if t == tab {
                            Capsule().fill(Color.white.opacity(0.1)).matchedGeometryEffect(id: "bar", in: ns)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t.title)
                .accessibilityAddTraits(t == tab ? .isSelected : [])
            }
        }
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
        .background(Color.black.opacity(0.45), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.12)))
        .shadow(color: .black.opacity(0.5), radius: 18, y: 6)
        .padding(.horizontal, 14)
        .padding(.bottom, 4)
        .animation(.snappy(duration: 0.25), value: tab)
    }
}

// MARK: - Výběr hráče (trh jako list)

/// Trh otevřený z hráče na scéně: rovnou na jeho kategorii; výběr přidá hráče do rozpracované sestavy a zavře se.
struct FantasyPickSheet: View {
    var category: FantasyCategory
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("VÝBĚR HRÁČE").font(.system(size: 11, weight: .heavy)).kerning(1.4).foregroundStyle(FantasyStyle.dim)
                    Text(category.name).font(FantasyStyle.display(22)).foregroundStyle(FantasyStyle.categoryColor(category.rawValue))
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(FantasyStyle.raised, in: Circle())
                }
                .accessibilityLabel("Zavřít")
            }
            .padding(.horizontal, 22)
            .padding(.top, 20)
            .padding(.bottom, 10)
            FantasyMarketTab(initialCategory: category) { dismiss() }
        }
        .environment(\.colorScheme, .dark)
    }
}
