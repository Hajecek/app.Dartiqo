import SwiftUI

// MARK: - Seskupení podle času

/// Seznam turnajů v Hubu seskupený podle času: Dnes, Tento týden, Tento víkend, Příští týden, pak měsíce.
/// Turnaj bez data je na konci („Termín bude upřesněn“). Pořadí uvnitř skupiny drží pořadí ze serveru.
enum TournamentTimeline {
    struct Group: Identifiable {
        let id: String
        let title: String
        fileprivate let rank: Int
        var items: [Tournament]
    }

    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Prague") ?? .current
        c.locale = Locale(identifier: "cs_CZ")
        c.firstWeekday = 2
        return c
    }()

    private static let monthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.locale = Locale(identifier: "cs_CZ")
        f.dateFormat = "LLLL"
        return f
    }()

    static func groups(_ items: [Tournament], now: Date) -> [Group] {
        var groups: [String: Group] = [:]
        for t in items {
            let (id, title, rank) = bucket(t.start, now: now)
            groups[id, default: Group(id: id, title: title, rank: rank, items: [])].items.append(t)
        }
        return groups.values.sorted { $0.rank < $1.rank }
    }

    private static func bucket(_ start: Date?, now: Date) -> (String, String, Int) {
        guard let start else { return ("tbd", "Termín bude upřesněn", .max) }
        let cal = calendar
        let today = cal.startOfDay(for: now)
        let day = cal.startOfDay(for: start)
        if day <= today { return ("today", "Dnes", 0) }
        let weekStart = cal.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        let nextWeek = cal.date(byAdding: .day, value: 7, to: weekStart) ?? today
        let afterNext = cal.date(byAdding: .day, value: 14, to: weekStart) ?? today
        if day < nextWeek {
            return cal.isDateInWeekend(day) ? ("weekend", "Tento víkend", 2) : ("week", "Tento týden", 1)
        }
        if day < afterNext { return ("next", "Příští týden", 3) }
        let c = cal.dateComponents([.year, .month], from: day)
        let year = c.year ?? 0, month = c.month ?? 0
        let name = monthFormatter.string(from: day)
        let title = name.prefix(1).uppercased() + name.dropFirst() + (year != cal.component(.year, from: today) ? " \(year)" : "")
        return ("m\(year)-\(month)", title, 100 + year * 12 + month)
    }
}

// MARK: - Styl

/// Společný vzhled Hubu podle Domů: tmavé karty, popisky verzálkami, široké nadpisy.
enum TournamentStyle {
    static let radius: CGFloat = 22
    static let cell = Theme.card

    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .black).width(.expanded) }
}

/// Nadpis sekce verzálkami s prostrkáním, volitelně s počtem vpravo.
struct TournamentSectionHeader: View {
    var title: String
    var trailing: String? = nil
    var body: some View {
        HStack {
            Text(title.uppercased())
                .font(.system(size: 12, weight: .semibold))
                .kerning(1.2)
                .foregroundStyle(.secondary)
            Spacer()
            if let trailing {
                Text(trailing).font(.caption).foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 4)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Karta se skupinou řádků oddělených čarou (jako seznam na Domů). Ve dvou sloupcích má každý řádek svou kartu.
/// Řádky zůstávají tytéž pohledy, takže změna okna nezavře otevřený detail.
struct TournamentGroupCard<Content: View>: View {
    var columns = 1
    @ViewBuilder var content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: TournamentStyle.radius, style: .continuous)
        let apart = columns > 1
        TournamentGrid(columns: columns) {
            Group(subviews: content) { subviews in
                ForEach(Array(subviews.enumerated()), id: \.offset) { index, view in
                    VStack(spacing: 0) {
                        view.frame(maxHeight: apart ? .infinity : nil)
                        if index < subviews.count - 1, !apart {
                            Rectangle()
                                .fill(Theme.stroke)
                                .frame(height: 0.5)
                                .padding(.leading, 16)
                        }
                    }
                    .background(apart ? TournamentStyle.cell : .clear, in: shape)
                    .clipShape(apart ? AnyShape(shape) : AnyShape(Rectangle()))
                }
            }
        }
        .background(apart ? .clear : TournamentStyle.cell, in: shape)
        .clipShape(apart ? AnyShape(Rectangle()) : AnyShape(shape))
    }
}

/// Řádky po sloupcích zleva doprava. Karty v jednom řádku jsou stejně vysoké, lichá poslední zůstane na své půlce.
struct TournamentGrid: Layout {
    var columns: Int
    static let gap: CGFloat = 12

    private struct Row {
        var y: CGFloat
        var height: CGFloat
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 402
        let last = rows(width: width, subviews: subviews).last
        return CGSize(width: width, height: last.map { $0.y + $0.height } ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = rows(width: bounds.width, subviews: subviews)
        let cell = cell(bounds.width)
        for (index, view) in subviews.enumerated() {
            let row = rows[index / columns]
            view.place(
                at: CGPoint(x: bounds.minX + CGFloat(index % columns) * (cell + Self.gap), y: bounds.minY + row.y),
                proposal: ProposedViewSize(width: cell, height: columns > 1 ? row.height : nil)
            )
        }
    }

    private func cell(_ width: CGFloat) -> CGFloat {
        max(0, (width - CGFloat(columns - 1) * Self.gap) / CGFloat(columns))
    }

    private func rows(width: CGFloat, subviews: Subviews) -> [Row] {
        let offer = ProposedViewSize(width: cell(width), height: nil)
        var out: [Row] = []
        for start in stride(from: 0, to: subviews.count, by: columns) {
            let height = subviews[start ..< min(start + columns, subviews.count)].map { $0.sizeThatFits(offer).height }.max() ?? 0
            let y = out.last.map { $0.y + $0.height + (columns > 1 ? Self.gap : 0) } ?? 0
            out.append(Row(y: y, height: height))
        }
        return out
    }
}

/// Zmáčknutí řádku v kartě: jemné podsvícení.
struct TournamentRowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .background(Color.primary.opacity(configuration.isPressed ? 0.06 : 0))
    }
}

// MARK: - Štítky

/// Štítek typu šipek (STEEL modrá, SOFT růžová, oba fialová).
struct TournamentTypeBadge: View {
    var type: TournamentDartType
    var body: some View {
        Text(type == .unknown ? "?" : type.title)
            .font(.system(size: 11, weight: .heavy))
            .kerning(0.6)
            .foregroundStyle(type == .unknown ? Color.secondary : Color.white)
            .padding(.horizontal, 7)
            .frame(height: 20)
            .background(type == .unknown ? Color.secondary.opacity(0.15) : type.color, in: Capsule())
            .accessibilityLabel(type == .unknown ? "Typ šipek neuveden" : type.title)
    }
}

/// Malý štítek stavu (NOVÉ, ZRUŠENO, ODLOŽENO, ZMĚNA).
struct TournamentStatusTag: View {
    var text: String
    var color: Color
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .heavy))
            .kerning(0.5)
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .frame(height: 18)
            .background(color.opacity(0.15), in: Capsule())
    }
}

/// Datum v řádku: den v týdnu v barvě typu, velké číslo, měsíc.
struct TournamentDateBadge: View {
    var date: Date?
    var tint: Color
    var body: some View {
        VStack(spacing: 1) {
            if let date {
                Text(date.formatted(.dateTime.weekday(.abbreviated).locale(Locale(identifier: "cs_CZ"))).uppercased())
                    .font(.system(size: 11, weight: .bold))
                    .kerning(0.6)
                    .foregroundStyle(tint)
                Text("\(TournamentTimeline.calendar.component(.day, from: date))")
                    .font(TournamentStyle.display(24))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(date.formatted(.dateTime.month(.abbreviated).locale(Locale(identifier: "cs_CZ"))))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
            } else {
                Image(systemName: "calendar.badge.questionmark")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 46)
        .accessibilityHidden(true)
    }
}

// MARK: - Řádek turnaje

/// Řádek turnaje v kartě: datum, proužek typu, název, místo a čas, štítky.
struct TournamentRow: View {
    var tournament: Tournament
    /// Další turnaj téhož dne v seznamu: datum se neopakuje.
    var showsDate = true

    var body: some View {
        let t = tournament
        let tint = t.dartType.color
        HStack(spacing: 12) {
            TournamentDateBadge(date: t.start, tint: tint)
                .opacity(showsDate ? 1 : 0)
            Capsule()
                .fill(tint)
                .frame(width: 3)
                .frame(maxHeight: 52)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(t.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.primary)
                    .strikethrough(t.isCancelled)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(placeAndTime(t))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                tags(t)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            TournamentDisclosure()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .opacity(t.isCancelled ? 0.65 : 1)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Otevře detail turnaje")
    }

    private func placeAndTime(_ t: Tournament) -> String {
        [t.city ?? t.venueName, t.startTime ?? "Čas bude upřesněn"].compactMap { $0 }.joined(separator: " · ")
    }

    private func tags(_ t: Tournament) -> some View {
        HStack(spacing: 8) {
            if t.dartType != .unknown {
                Text(t.dartType == .both ? "STEEL + SOFT" : t.dartType.title)
                    .font(.system(size: 11, weight: .heavy))
                    .kerning(0.6)
                    .foregroundStyle(t.dartType.color)
            }
            if let badge = t.statusBadge {
                TournamentStatusTag(text: badge.text, color: badge.color)
            }
            if let km = t.distanceKm {
                Label(HubFormat.distance(km), systemImage: "location")
            }
            if let going = t.goingCount, going > 0 {
                Label("\(going)", systemImage: "person.2.fill")
                    .accessibilityLabel(going == 1 ? "1 jde" : "\(going) jdou")
            }
            if t.saved == true {
                Image(systemName: "bookmark.fill")
                    .foregroundStyle(Theme.accent)
                    .accessibilityLabel("Uloženo")
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .labelStyle(TightLabelStyle())
        .lineLimit(1)
    }
}

/// Šipka řádku jako na Domů (▶).
struct TournamentDisclosure: View {
    var body: some View {
        Image(systemName: "arrowtriangle.right.fill")
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
    }
}

/// Ve skupině se datum ukáže jen u prvního turnaje daného dne.
extension Array where Element == Tournament {
    func showsDate(at index: Int) -> Bool {
        index == 0 || self[index].startDate != self[index - 1].startDate
    }
}

private struct TightLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 3) {
            configuration.icon.imageScale(.small)
            configuration.title
        }
    }
}

// MARK: - Čipy filtrů

/// Kapsle filtru; aktivní je žlutá.
struct TournamentChipLabel: View {
    var title: String
    var icon: String?
    var active = false
    var dot: Color? = nil
    var menu = true

    var body: some View {
        HStack(spacing: 5) {
            if let dot {
                Circle().fill(dot).frame(width: 8, height: 8)
            } else if let icon {
                Image(systemName: icon).imageScale(.small)
            }
            Text(title).lineLimit(1)
            if menu {
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .heavy))
                    .opacity(0.55)
            }
        }
        .font(.footnote.weight(.semibold))
        .padding(.horizontal, 12)
        .frame(height: 36)
        .foregroundStyle(active ? Theme.onAccent : .primary)
        .glassEffect(active ? .regular.tint(Theme.accentFill).interactive() : .regular.interactive(), in: Capsule())
        .contentShape(Capsule())
    }
}

/// Čip termínu: Kdykoli / Tento víkend / Tento týden / Tento měsíc / Nově přidané.
struct TournamentWhenMenu: View {
    @Binding var when: TournamentFilter.When
    var body: some View {
        Menu {
            Picker("Kdy", selection: $when) {
                ForEach(TournamentFilter.When.allCases) { Text($0.title).tag($0) }
            }
        } label: {
            TournamentChipLabel(title: when == .any ? "Kdykoli" : when.title, icon: "calendar", active: when != .any)
        }
        .accessibilityLabel("Kdy")
        .accessibilityValue(when.title)
    }
}

/// Čip typu šipek: Vše / STEEL / SOFT.
struct TournamentTypeMenu: View {
    @Binding var type: TournamentDartType?
    var body: some View {
        Menu {
            Picker("Typ šipek", selection: $type) {
                Text("Všechny typy").tag(TournamentDartType?.none)
                Text("STEEL").tag(TournamentDartType?.some(.steel))
                Text("SOFT").tag(TournamentDartType?.some(.soft))
            }
        } label: {
            TournamentChipLabel(title: type?.title ?? "Typ", icon: "target", active: type != nil, dot: type?.color)
        }
        .accessibilityLabel("Typ šipek")
        .accessibilityValue(type?.title ?? "všechny")
    }
}

/// Čip okruhu kolem mě. Výběr okruhu si vyžádá polohu.
struct TournamentRadiusMenu: View {
    @Binding var radius: Int?
    private let model = TournamentHubModel.shared
    @Environment(\.openURL) private var openURL

    var body: some View {
        Menu {
            Picker("Okruh", selection: Binding(get: { radius }, set: { pick($0) })) {
                Text("Kdekoli").tag(Int?.none)
                ForEach(TournamentFilter.radii.compactMap { $0 }, id: \.self) { r in
                    Text("Do \(r) km").tag(Int?.some(r))
                }
            }
            if model.location.denied {
                Button("Povolit polohu v Nastavení", systemImage: "location.slash") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            }
        } label: {
            TournamentChipLabel(title: label, icon: radius == nil ? "location" : "location.fill", active: radius != nil)
        }
        .accessibilityLabel("Okruh")
        .accessibilityValue(label)
    }

    private var label: String {
        guard let radius else { return "Kdekoli" }
        return model.location.coordinate == nil ? "Hledám polohu…" : "Do \(radius) km"
    }

    private func pick(_ value: Int?) {
        radius = value
        if value != nil, model.location.coordinate == nil { model.location.request() }
    }
}

// MARK: - Sdílení a odkazy

/// Tournament Message Card: turnaj sdílený ve zprávách, feedu nebo Story.
struct TournamentShareCard: View {
    var share: SocialTournamentShare
    var compact = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "flag.2.crossed.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.brand)
                Text("TURNAJ")
                    .font(.system(size: 11, weight: .heavy))
                    .kerning(1)
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                TournamentTypeBadge(type: share.dartType)
            }
            Text(share.title)
                .font(.headline)
                .foregroundStyle(.white)
                .lineLimit(2)
                .strikethrough(share.status == "cancelled")
            Label(share.whenText, systemImage: "calendar")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
            Label(share.placeText, systemImage: "mappin.and.ellipse")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(1)
            if let status = share.statusText {
                Text(status)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(share.status == "cancelled" || share.isUnavailable ? Theme.negative : Theme.warning)
            } else if !compact {
                Text("Otevřít v Tournament Hubu")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.brand)
            }
        }
        .padding(14)
        .frame(maxWidth: compact ? 280 : .infinity, alignment: .leading)
        .background(HeroCardBackground(cornerRadius: 18, glow: share.dartType.color))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Turnaj \(share.title), \(share.whenText), \(share.placeText)\(share.statusText.map { ", \($0)" } ?? "")")
    }
}

/// Načte turnaj podle id a ukáže detail (z karty ve zprávě, feedu, pushe nebo odkazu).
struct TournamentLinkView: View {
    var id: String
    var body: some View {
        TournamentDetailView(id: id)
    }
}

/// Otevření turnaje odkudkoli (push, odkaz): detail se ukáže v listu nad aplikací.
@MainActor @Observable final class TournamentDeepLink {
    static let shared = TournamentDeepLink()
    struct Target: Identifiable, Equatable { let id: String }
    var target: Target?

    func open(_ id: String) {
        guard id.range(of: "^[0-9a-f-]{36}$", options: .regularExpression) != nil else { return }
        target = Target(id: id)
    }
}

private struct TournamentDeepLinkModifier: ViewModifier {
    @State private var link = TournamentDeepLink.shared

    func body(content: Content) -> some View {
        content.sheet(item: $link.target) { target in
            NavigationStack {
                TournamentLinkView(id: target.id)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { link.target = nil } }
                    }
            }
        }
    }
}

extension View {
    func tournamentDeepLinks() -> some View { modifier(TournamentDeepLinkModifier()) }
}
