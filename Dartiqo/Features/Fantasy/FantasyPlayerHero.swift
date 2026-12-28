import SwiftUI

// MARK: - Hlavička detailu hráče

/// Plakát hráče přes celou šířku listu: fotka (nebo velký dres) na ploše v barvě pozice, která se dole ztrácí do černé,
/// a na ní jméno velkým písmem. Stejná v detailu sestavy i na trhu.
struct FantasyPlayerHero: View {
    var name: String
    var photo: FantasyPhoto?
    var slot: String
    var country: String?
    var worldRank: Int?
    var badges: [String] = []
    /// Proč hráč nebude bodovat nebo to není jisté.
    var warning: String?

    private var color: Color { FantasyStyle.categoryColor(slot) }
    private static let height: CGFloat = 400

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Group {
                if photo != nil {
                    portrait
                } else {
                    jersey
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: Self.height)
            .mask { LinearGradient(stops: [.init(color: .black, location: 0.5), .init(color: .clear, location: 0.97)], startPoint: .top, endPoint: .bottom) }
            VStack(alignment: .leading, spacing: 8) {
                FantasyCategoryTag(code: slot)
                Text(name)
                    .font(FantasyStyle.display(38)).kerning(-1.8)
                    .lineLimit(2).minimumScaleFactor(0.6)
                    .shadow(color: .black.opacity(0.5), radius: 12)
                if let line = [country, worldRank.map { "\($0). na světě" }].compactMap({ $0 }).joined(separator: " · ").nonEmpty {
                    Text(line).font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.7))
                }
                if let warning {
                    Label(warning, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote.weight(.bold)).foregroundStyle(.black)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Color.orange, in: Capsule())
                        .padding(.top, 2)
                }
                if !badges.isEmpty {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(badges, id: \.self) { code in
                                let b = FantasyTacticalText.badge(code)
                                Label(b.name, systemImage: b.symbol)
                                    .labelStyle(FantasyCompactLabel())
                                    .font(.footnote.weight(.bold))
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(.white.opacity(0.16), in: Capsule())
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .scrollClipDisabled()
                    .padding(.top, 2)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 6)
        }
        .foregroundStyle(.white)
        .frame(height: Self.height)
        .frame(maxWidth: .infinity)
        .background {
            // Plocha sahá i nad okraj, ať při přetažení dolů nevykoukne černá
            LinearGradient(stops: [.init(color: color.opacity(0.95), location: 0), .init(color: color.opacity(0.5), location: 0.5), .init(color: .clear, location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .overlay(alignment: .top) { color.opacity(0.95).frame(height: 500).offset(y: -500) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// Na telefonu je výřez skoro čtvercový. V širokém okně iPadu by z fotky zbylo jen čelo, proto drží stejný
    /// poměr uprostřed a po stranách se ztrácí do barvy pozice.
    @ViewBuilder private var portrait: some View {
        if WideLayout.usesColumns {
            GeometryReader { geo in
                let wide = geo.size.width > Self.height * 1.15
                FantasyPhotoFill(photo: photo) { jersey }
                    .frame(width: wide ? Self.height * 1.05 : geo.size.width)
                    .mask {
                        let edge = Color.black.opacity(wide ? 0 : 1)
                        LinearGradient(stops: [.init(color: edge, location: 0), .init(color: .black, location: 0.16),
                                               .init(color: .black, location: 0.84), .init(color: edge, location: 1)],
                                       startPoint: .leading, endPoint: .trailing)
                    }
                    .frame(maxWidth: .infinity)
            }
        } else {
            FantasyPhotoFill(photo: photo) { jersey }
        }
    }

    private var jersey: some View {
        FantasyJersey(name: name, shirt: .black.opacity(0.82), ink: color, width: 250)
            .shadow(color: .black.opacity(0.35), radius: 24, y: 14)
            .padding(.top, 56)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

/// Tři čísla, podle kterých se rozhoduje: očekávané body na pozici, vhodnost a cena.
struct FantasyPlayerNumbers: View {
    var tactical: FantasyTactical?
    var slot: String
    var price: FantasyMoney?

    var body: some View {
        let here = tactical?.positions[slot]
        let change = tactical?.priceChange.flatMap { $0.amount == 0 ? nil : $0 }
        HStack(alignment: .top, spacing: 12) {
            cell("Očekávané body", here?.expectedPoints.map { FantasyText.points($0.rounded()) } ?? "—",
                 here?.averagePoints.map { "průměr \(FantasyText.points($0.rounded()))" } ?? "bez dat", tint: FantasyStyle.categoryColor(slot))
            cell("Vhodnost", here?.fit.map(String.init) ?? "—",
                 tactical?.bestPosition.map { $0 == slot ? "nejlepší pozice" : "lepší \(FantasySlot.name($0))" } ?? "bez dat")
            cell("Cena", price?.display ?? "—",
                 change.map { "\($0.amount > 0 ? "↑" : "↓") \($0.unsigned)" } ?? "beze změny",
                 note: change.map { $0.amount > 0 ? Theme.positive : .red })
        }
        .padding(.horizontal, 20)
    }

    private func cell(_ label: String, _ value: String, _ sub: String, tint: Color = .white, note: Color? = nil) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.6))
            Text(value).font(FantasyStyle.display(28)).kerning(-1.2).monospacedDigit().foregroundStyle(tint)
            Text(sub).font(.caption.weight(.semibold)).foregroundStyle(note ?? .white.opacity(0.6))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}
