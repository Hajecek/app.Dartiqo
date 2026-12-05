import SwiftUI

// MARK: - Zprávy v toolbaru

/// Zprávy z herního světa ve stylu Dartiqo: velký titulek, hlavní zpráva přes celou kartu s fotkou
/// a pod ní další články. Texty článků píše AI na serveru; bez ní se použijí šablony v aplikaci.
struct CareerNewsSheet: View {
    @EnvironmentObject private var store: CareerStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            CareerNewsFeed()
                .navigationDestination(for: CareerNewsItem.self) { CareerArticleView(item: $0) }
                .navigationDestination(for: CareerRoute.self) { route in
                    switch route {
                    case .tournament(let id): CareerTournamentView(tournamentID: id)
                    case .player(let id): CareerPlayerView(playerID: id)
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button { dismiss() } label: { Image(systemName: "xmark") }
                            .accessibilityLabel("Zavřít zprávy")
                    }
                }
        }
        .environment(\.colorScheme, .dark)
        .presentationBackground(.black)
        .presentationDragIndicator(.visible)
    }
}

private struct CareerNewsFeed: View {
    @EnvironmentObject private var store: CareerStore
    @State private var onlyMine = false
    /// Co bylo přečtené při otevření: nové zprávy zůstanou označené, dokud je hráč neopustí.
    @State private var seenAtOpen: Int?
    @State private var opened = false

    private var me: String? { store.state?.player.map { "\($0.firstName) \($0.lastName)" } }
    private var items: [CareerNewsItem] { store.news.filter { !onlyMine || $0.aboutUser } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                filters.padding(.top, 18).padding(.bottom, 16)

                if let lead = items.first {
                    NavigationLink(value: lead) {
                        LeadCard(item: lead, article: CareerArticle.display(lead, me: me), isNew: isNew(lead))
                    }
                    .buttonStyle(.plain)

                    if items.count > 1 {
                        NewsSectionLabel(text: "Další zprávy")
                            .padding(.top, 26).padding(.bottom, 10)
                        VStack(spacing: 0) {
                            ForEach(Array(items.dropFirst().enumerated()), id: \.element.id) { index, item in
                                if index > 0 { Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 112) }
                                NavigationLink(value: item) {
                                    StoryRow(item: item, article: CareerArticle.display(item, me: me), isNew: isNew(item))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    }
                } else {
                    ContentUnavailableView("Zatím žádné zprávy", systemImage: "newspaper",
                                           description: Text("Posuň herní čas a svět kolem tebe se začne hýbat."))
                        .padding(.top, 60)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(Color.black.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .refreshable { await store.loadNews() }
        .task(id: store.news.first?.id) { await store.prefetchArticles() }
        .onAppear {
            guard !opened else { return }
            opened = true
            seenAtOpen = store.lastSeenNewsID
            store.markNewsRead()
        }
    }

    private func isNew(_ item: CareerNewsItem) -> Bool {
        guard let seen = seenAtOpen else { return false }
        return item.id > seen
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Zprávy")
                .font(.system(size: 46, weight: .black).width(.expanded))
                .kerning(-1.4)
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            Text(("Dartiqo Sport · " + (store.state.map { CareerText.date($0.career.currentGameDate) } ?? "")).uppercased())
                .font(.system(size: 13, weight: .semibold))
                .kerning(1.2)
                .foregroundStyle(.white.opacity(0.42))
        }
        .padding(.horizontal, 6)
        .padding(.top, 4)
    }

    private var filters: some View {
        HStack(spacing: 8) {
            chip("Vše", selected: !onlyMine) { onlyMine = false }
            chip("O mně", selected: onlyMine) { onlyMine = true }
        }
    }

    private func chip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 16).padding(.vertical, 9)
                .foregroundStyle(selected ? Theme.onAccent : .white)
                .background(selected ? AnyShapeStyle(Theme.accentFill) : AnyShapeStyle(Color.white.opacity(0.08)), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .animation(.easeOut(duration: 0.15), value: selected)
    }
}

private struct NewsSectionLabel: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 13, weight: .semibold))
            .kerning(1.2)
            .foregroundStyle(.white.opacity(0.42))
            .padding(.horizontal, 6)
    }
}

/// Hlavní zpráva: fotka přes celou kartu, titulek dole na tmavém přechodu.
private struct LeadCard: View {
    let item: CareerNewsItem
    let article: CareerArticle
    let isNew: Bool

    var body: some View {
        NewsPhoto(article: article, seed: item.id, aspect: 4 / 5)
            .overlay {
                LinearGradient(stops: [.init(color: .clear, location: 0.25), .init(color: .black.opacity(0.75), location: 0.55), .init(color: .black.opacity(0.96), location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 10) {
                    KickerChip(text: article.kicker, isNew: isNew)
                    Text(article.headline)
                        .font(.system(size: 26, weight: .heavy).width(.expanded))
                        .kerning(-0.6)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                        .lineLimit(4)
                        .minimumScaleFactor(0.8)
                    Text(article.lede)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.72))
                        .lineLimit(2)
                    Text(CareerText.date(item.date, year: false) + " · \(article.readMinutes) min čtení")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.45))
                }
                .padding(20)
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.08), lineWidth: 0.5))
            .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

private struct StoryRow: View {
    let item: CareerNewsItem
    let article: CareerArticle
    let isNew: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            NewsPhoto(article: article, seed: item.id, compact: true)
                .frame(width: 82, height: 82)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    if isNew { Circle().fill(Theme.accentFill).frame(width: 7, height: 7).accessibilityLabel("Nové") }
                    Text(article.kicker.uppercased())
                        .font(.system(size: 11, weight: .bold))
                        .kerning(1)
                        .foregroundStyle(Theme.brand)
                }
                Text(article.headline)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                Text(CareerText.date(item.date, year: false))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.42))
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .contentShape(Rectangle())
    }
}

private struct KickerChip: View {
    let text: String
    var isNew = false

    var body: some View {
        HStack(spacing: 6) {
            Text(text.uppercased())
                .font(.system(size: 11, weight: .heavy))
                .kerning(1)
                .padding(.horizontal, 9).padding(.vertical, 5)
                .background(Theme.accentFill, in: Capsule())
                .foregroundStyle(Theme.onAccent)
            if isNew {
                Text("NOVÉ")
                    .font(.system(size: 11, weight: .heavy))
                    .kerning(1)
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(.white.opacity(0.16), in: Capsule())
                    .foregroundStyle(.white)
            }
        }
    }
}

// MARK: - Článek

struct CareerArticleView: View {
    let item: CareerNewsItem
    @EnvironmentObject private var store: CareerStore
    @EnvironmentObject private var appStore: AppStore
    @State private var subject: CareerPlayersPage.Row?
    @State private var ai: CareerNewsArticle?
    @State private var loading = false

    private var me: String? { store.state?.player.map { "\($0.firstName) \($0.lastName)" } }
    private var article: CareerArticle { CareerArticle.display(item, me: me, full: ai ?? store.articles[item.id]) }
    /// Text píše AI a ještě není hotový: místo šablony se ukáže, že redakce píše.
    private var writing: Bool { loading && ai == nil && store.articles[item.id] == nil }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                NewsPhoto(article: article, seed: item.id, aspect: 1, onSubject: { subject = $0 })
                    .overlay {
                        LinearGradient(stops: [.init(color: .black.opacity(0.35), location: 0), .init(color: .clear, location: 0.3),
                                               .init(color: .clear, location: 0.6), .init(color: .black, location: 1)],
                                       startPoint: .top, endPoint: .bottom)
                    }
                    .overlay(alignment: .bottomLeading) {
                        Text(caption)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.55))
                            .padding(.horizontal, 20).padding(.bottom, 6)
                            .lineLimit(2)
                    }

                VStack(alignment: .leading, spacing: 14) {
                    KickerChip(text: article.kicker)
                    Text(article.headline)
                        .font(.system(size: 30, weight: .heavy).width(.expanded))
                        .kerning(-0.8)
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(article.lede)
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(.white.opacity(0.72))
                        .fixedSize(horizontal: false, vertical: true)
                    byline
                    Divider().overlay(Color.white.opacity(0.1)).padding(.vertical, 4)

                    if writing {
                        WritingPlaceholder()
                    } else {
                        ForEach(Array(article.paragraphs.enumerated()), id: \.offset) { index, text in
                            Text(text)
                                .font(.system(size: 17))
                                .lineSpacing(6)
                                .foregroundStyle(.white.opacity(0.88))
                                .fixedSize(horizontal: false, vertical: true)
                            if index == 0, let quote = article.quote {
                                QuoteBlock(text: quote.text, by: quote.by).padding(.vertical, 6)
                            }
                        }
                    }

                    if let subject {
                        NavigationLink(value: CareerRoute.player(subject.id)) {
                            HStack(spacing: 12) {
                                CareerAvatar(name: subject.name, photo: subject.photo, isUser: subject.isUser == true, size: 48)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(subject.name).font(.headline).foregroundStyle(.white)
                                    Text(subjectLine(subject)).font(.caption).foregroundStyle(.white.opacity(0.5))
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.35))
                            }
                            .padding(14)
                            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 8)
                    }

                    Text("Herní zpráva z tvé kariéry. Článek je napsaný podle dění ve hře, nejde o skutečné zpravodajství.")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.3))
                        .padding(.top, 8)
                    related
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)
            }
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .ignoresSafeArea(edges: .top)
        .background(Color.black.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .animation(.easeOut(duration: 0.3), value: writing)
        .task(id: item.id) {
            if let done = store.articles[item.id] { ai = done; return }
            loading = true
            ai = await store.article(for: item.id)
            loading = false
        }
    }

    private var byline: some View {
        HStack(spacing: 10) {
            Image(systemName: "newspaper.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Theme.onAccent)
                .frame(width: 34, height: 34)
                .background(Theme.accentFill, in: Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text(article.author + " · Dartiqo Sport").font(.footnote.weight(.semibold)).foregroundStyle(.white)
                Text(CareerText.date(item.date) + " · \(article.readMinutes) min čtení")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.45))
            }
        }
    }

    private var caption: String {
        if article.subjectIsUser, appStore.profile?.photoJPEG != nil {
            let text = article.caption.replacingOccurrences(of: "Ilustrační snímek.", with: "").trimmingCharacters(in: .whitespaces)
            return (text.isEmpty ? "" : text + " ") + "Foto: tvůj profil Dartiqo."
        }
        if let subject, subject.photo != nil, subject.isUser != true {
            return article.caption + " Foto: Wikimedia Commons (volná licence), autor v profilu hráče."
        }
        return article.caption.contains("Ilustrační") ? article.caption : article.caption + " Ilustrační snímek."
    }

    private func subjectLine(_ p: CareerPlayersPage.Row) -> String {
        var parts: [String] = []
        if let oom = p.oom { parts.append("\(oom). v Order of Merit") }
        if let avg = p.average { parts.append(String(format: "průměr %.1f", avg)) }
        if let titles = p.titles, titles > 0 { parts.append("tituly \(titles)") }
        return parts.isEmpty ? "Profil hráče" : parts.joined(separator: " · ")
    }

    @ViewBuilder private var related: some View {
        let others = Array(store.news.filter { $0.id != item.id }.prefix(3))
        if !others.isEmpty {
            NewsSectionLabel(text: "Čtěte také").padding(.top, 24).padding(.horizontal, -6)
            VStack(spacing: 0) {
                ForEach(Array(others.enumerated()), id: \.element.id) { index, other in
                    if index > 0 { Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 112) }
                    NavigationLink(value: other) {
                        StoryRow(item: other, article: CareerArticle.display(other, me: me), isNew: false)
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }
}

/// Zatímco AI píše článek: pulzující řádky textu a popisek.
private struct WritingPlaceholder: View {
    @State private var pulse = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Redakce dopisuje článek…", systemImage: "pencil.and.scribble")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.brand)
                .symbolEffect(.pulse)
                .padding(.bottom, 6)
            ForEach(0..<9, id: \.self) { i in
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.white.opacity(pulse ? 0.12 : 0.06))
                    .frame(height: 13)
                    .frame(maxWidth: i % 4 == 3 ? 220 : .infinity, alignment: .leading)
                    .padding(.bottom, i % 4 == 3 ? 12 : 0)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = true }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct QuoteBlock: View {
    let text: String
    let by: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "quote.opening")
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.brand)
            Text(text)
                .font(.system(size: 21, weight: .bold).width(.expanded))
                .kerning(-0.4)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            Text(by.uppercased())
                .font(.system(size: 12, weight: .semibold))
                .kerning(1.1)
                .foregroundStyle(.white.opacity(0.45))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Fotka

/// Fotka ke zprávě. Skutečný hráč = jeho fotka z Wikimedia Commons, ty = fotka z profilu Dartiqo,
/// jinak ilustrační snímek z haly nakreslený přímo v aplikaci (žádné vymyšlené obličeje).
struct NewsPhoto: View {
    let article: CareerArticle
    let seed: Int
    var compact = false
    var aspect: CGFloat? = nil
    var onSubject: ((CareerPlayersPage.Row) -> Void)? = nil

    @EnvironmentObject private var store: CareerStore
    @EnvironmentObject private var appStore: AppStore
    @State private var subject: CareerPlayersPage.Row?

    var body: some View {
        Color.clear
            .aspectRatio(aspect ?? (compact ? 1 : 16 / 10), contentMode: .fit)
            .overlay { content }
            .clipped()
            .accessibilityHidden(true)
            .task(id: article.subject) {
                guard let name = article.subject else { return }
                if let found = await NewsSubjects.shared.lookup(name, store: store) {
                    subject = found
                    onSubject?(found)
                }
            }
    }

    @ViewBuilder private var content: some View {
        if article.subjectIsUser, let data = appStore.profile?.photoJPEG, let image = UIImage(data: data) {
            portrait(Image(uiImage: image))
        } else if let photo = subject?.photo, let url = URL(string: photo) {
            AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.25))) { phase in
                if let image = phase.image {
                    portrait(image)
                } else {
                    ArenaScene(scene: article.scene, seed: seed, compact: compact)
                }
            }
        } else {
            ArenaScene(scene: article.scene, seed: seed, compact: compact)
        }
    }

    /// Portrét do haly: fotka hráče, pod ní světla a tmavý přechod jako na sportovním webu.
    private func portrait(_ image: Image) -> some View {
        GeometryReader { geo in
            ZStack {
                ArenaScene(scene: .arena, seed: seed, compact: compact, prop: false)
                if compact || geo.size.width <= geo.size.height * 1.1 {
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                        .clipped()
                } else {
                    // Na šířku: portrét uprostřed haly, do stran se ztrácí do tmy.
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.height * 0.95, height: geo.size.height, alignment: .top)
                        .clipped()
                        .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.2),
                                                     .init(color: .black, location: 0.8), .init(color: .clear, location: 1)],
                                             startPoint: .leading, endPoint: .trailing))
                }
                LinearGradient(colors: [.clear, .black.opacity(0.35)], startPoint: .center, endPoint: .bottom)
            }
        }
    }
}

/// Dohledá hráče ze zprávy v databázi kariéry (fotka, profil). Výsledky drží v paměti.
@MainActor
final class NewsSubjects {
    static let shared = NewsSubjects()
    private var cache: [String: CareerPlayersPage.Row?] = [:]

    func lookup(_ name: String, store: CareerStore) async -> CareerPlayersPage.Row? {
        let key = store.careerID + "|" + name
        if let hit = cache[key] { return hit }
        guard let api = store.api,
              let page = try? await api.players(store.careerID, search: name, filter: "all") else { return nil }
        let row = page.rows.first { $0.name.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
        cache[key] = row
        return row
    }
}

/// Ilustrační snímek z haly: světla reflektorů, publikum v neostrosti a v popředí motiv zprávy.
private struct ArenaScene: View {
    let scene: CareerArticle.Scene
    let seed: Int
    var compact = false
    var prop = true

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack {
                LinearGradient(colors: [palette.top, palette.bottom], startPoint: .top, endPoint: .bottom)
                // Publikum v neostrosti
                Canvas { ctx, size in
                    var rng = SeededRandom(seed: UInt64(seed) &* 7919)
                    for _ in 0..<(compact ? 26 : 70) {
                        let x = Double.random(in: 0...size.width, using: &rng)
                        let y = Double.random(in: size.height * 0.35...size.height, using: &rng)
                        let r = Double.random(in: 2...max(3, size.width / 26), using: &rng)
                        let warm = Bool.random(using: &rng)
                        let color = warm ? Color(hue: 0.11, saturation: 0.6, brightness: 1) : palette.light
                        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                 with: .color(color.opacity(Double.random(in: 0.12...0.45, using: &rng))))
                    }
                }
                .blur(radius: compact ? 2 : 4)
                // Reflektory
                Canvas { ctx, size in
                    var rng = SeededRandom(seed: UInt64(seed) &+ 17)
                    for i in 0..<3 {
                        let top = size.width * (0.2 + 0.3 * Double(i)) + Double.random(in: -20...20, using: &rng)
                        let spread = size.width * Double.random(in: 0.12...0.22, using: &rng)
                        let bottom = size.width * 0.5 + Double.random(in: -size.width * 0.2...size.width * 0.2, using: &rng)
                        var p = Path()
                        p.move(to: CGPoint(x: top - 6, y: 0))
                        p.addLine(to: CGPoint(x: top + 6, y: 0))
                        p.addLine(to: CGPoint(x: bottom + spread, y: size.height))
                        p.addLine(to: CGPoint(x: bottom - spread, y: size.height))
                        p.closeSubpath()
                        ctx.fill(p, with: .linearGradient(Gradient(colors: [.white.opacity(0.32), .white.opacity(0)]),
                                                          startPoint: CGPoint(x: top, y: 0), endPoint: CGPoint(x: bottom, y: size.height)))
                    }
                }
                .blur(radius: compact ? 4 : 10)
                .blendMode(.screen)

                if prop { motif(size) }

                RadialGradient(colors: [.clear, .black.opacity(0.75)], center: .center,
                               startRadius: min(size.width, size.height) * 0.35, endRadius: max(size.width, size.height) * 0.8)
                // Zrno
                Canvas { ctx, size in
                    var rng = SeededRandom(seed: UInt64(seed) &+ 3)
                    for _ in 0..<Int(size.width * size.height / 90) {
                        let x = Double.random(in: 0...size.width, using: &rng)
                        let y = Double.random(in: 0...size.height, using: &rng)
                        ctx.fill(Path(CGRect(x: x, y: y, width: 1, height: 1)),
                                 with: .color(.white.opacity(Double.random(in: 0...0.08, using: &rng))))
                    }
                }
            }
        }
    }

    @ViewBuilder private func motif(_ size: CGSize) -> some View {
        let side = min(size.width, size.height)
        switch scene {
        case .arena, .board:
            Dartboard()
                .frame(width: side * 0.62, height: side * 0.62)
                .shadow(color: .black.opacity(0.6), radius: side * 0.06, y: side * 0.03)
                .shadow(color: palette.light.opacity(0.35), radius: side * 0.12)
        case .trophy, .sponsor, .card, .season:
            ZStack {
                Ellipse()
                    .fill(palette.light.opacity(0.35))
                    .frame(width: side * 0.8, height: side * 0.14)
                    .blur(radius: side * 0.05)
                    .offset(y: side * 0.3)
                Image(systemName: symbol)
                    .font(.system(size: side * 0.42, weight: .regular))
                    .foregroundStyle(symbolStyle)
                    .shadow(color: palette.light.opacity(0.7), radius: side * 0.1)
            }
        }
    }

    private var symbol: String {
        switch scene {
        case .trophy: "trophy.fill"
        case .sponsor: "signature"
        case .card: "creditcard.fill"
        case .season: "flag.checkered"
        default: "target"
        }
    }

    private var symbolStyle: LinearGradient {
        switch scene {
        case .trophy: LinearGradient(colors: [Color(red: 1, green: 0.9, blue: 0.5), Color(red: 0.75, green: 0.52, blue: 0.1)], startPoint: .top, endPoint: .bottom)
        case .card: LinearGradient(colors: [Theme.brand, Color(red: 0.75, green: 0.7, blue: 0)], startPoint: .topLeading, endPoint: .bottomTrailing)
        default: LinearGradient(colors: [.white, .white.opacity(0.75)], startPoint: .top, endPoint: .bottom)
        }
    }

    /// Barvy haly: každý turnaj má trochu jinou scénu, podle čísla zprávy.
    private var palette: (top: Color, bottom: Color, light: Color) {
        let hues: [Double] = [0.6, 0.0, 0.75, 0.52, 0.08, 0.92]
        let hue = hues[abs(seed) % hues.count]
        return (Color(hue: hue, saturation: 0.7, brightness: 0.32),
                Color(hue: hue, saturation: 0.8, brightness: 0.08),
                Color(hue: hue, saturation: 0.45, brightness: 1))
    }
}

/// Terč se segmenty, dvojitým a trojitým kruhem.
private struct Dartboard: View {
    var body: some View {
        Canvas { ctx, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let r = min(size.width, size.height) / 2
            let dark = Color(white: 0.08)
            let cream = Color(red: 0.93, green: 0.88, blue: 0.74)
            let red = Color(red: 0.8, green: 0.12, blue: 0.12)
            let green = Color(red: 0.05, green: 0.52, blue: 0.25)

            ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(dark))
            func ring(_ from: Double, _ to: Double, _ colors: (Int) -> Color) {
                for i in 0..<20 {
                    let start = Angle.degrees(Double(i) * 18 - 99)
                    let end = Angle.degrees(Double(i) * 18 - 81)
                    var p = Path()
                    p.addArc(center: c, radius: r * to, startAngle: start, endAngle: end, clockwise: false)
                    p.addArc(center: c, radius: r * from, startAngle: end, endAngle: start, clockwise: true)
                    p.closeSubpath()
                    ctx.fill(p, with: .color(colors(i)))
                }
            }
            ring(0.66, 0.74, { $0 % 2 == 0 ? red : green })      // double
            ring(0.44, 0.66, { $0 % 2 == 0 ? dark : cream })
            ring(0.38, 0.44, { $0 % 2 == 0 ? red : green })      // treble
            ring(0.08, 0.38, { $0 % 2 == 0 ? dark : cream })
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.08, y: c.y - r * 0.08, width: r * 0.16, height: r * 0.16)), with: .color(green))
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.035, y: c.y - r * 0.035, width: r * 0.07, height: r * 0.07)), with: .color(red))
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r * 0.74, y: c.y - r * 0.74, width: r * 1.48, height: r * 1.48)),
                       with: .color(Color(white: 0.75).opacity(0.6)), lineWidth: max(0.5, r * 0.006))

            // Tři šipky v trojité dvacítce
            for (dx, tilt) in [(-0.05, -0.12), (0.0, 0.02), (0.05, 0.15)] {
                let tip = CGPoint(x: c.x + r * dx, y: c.y - r * 0.41)
                let tail = CGPoint(x: tip.x + r * (0.32 + tilt), y: tip.y - r * 0.38)
                var shaft = Path()
                shaft.move(to: tip)
                shaft.addLine(to: tail)
                ctx.stroke(shaft, with: .color(Color(white: 0.85)), lineWidth: max(1, r * 0.022))
                var flight = Path()
                flight.move(to: tail)
                flight.addLine(to: CGPoint(x: tail.x + r * 0.12, y: tail.y - r * 0.02))
                flight.addLine(to: CGPoint(x: tail.x + r * 0.02, y: tail.y - r * 0.12))
                flight.closeSubpath()
                ctx.fill(flight, with: .color(Theme.brand))
            }
        }
    }
}

// MARK: - Generátor článků

/// Článek ke zprávě ze hry. Text se skládá ze šablon podle typu zprávy; volba šablon závisí
/// na čísle zprávy, takže stejná zpráva má vždy stejný článek.
struct CareerArticle {
    enum Scene: String { case arena, board, trophy, sponsor, card, season }

    static let authors = ["Tomáš Vrba", "Jana Kordová", "Petr Šindelář", "Lucie Malá", "Martin Hrubý", "Eva Konečná", "Ondřej Sýkora"]

    /// Co ukázat: celý článek od AI, jinak šablona s titulkem a motivem od AI (je-li), jinak jen šablona.
    static func display(_ item: CareerNewsItem, me: String?, full: CareerNewsArticle? = nil) -> CareerArticle {
        var a = CareerArticle(item, me: me)
        if let full {
            a.paragraphs = full.paragraphs.isEmpty ? a.paragraphs : full.paragraphs
            a.quote = full.quote.map { ($0.text, $0.by) }
            if let caption = full.caption, !caption.isEmpty { a.caption = caption }
        }
        if let s = full?.summary ?? item.article {
            a.kicker = s.kicker
            a.headline = s.headline
            a.lede = s.lede.isEmpty ? a.lede : s.lede
            a.scene = Scene(rawValue: s.scene) ?? a.scene
            let subject = s.subject?.trimmingCharacters(in: .whitespaces)
            a.subject = subject?.isEmpty == false ? subject : nil
            a.subjectIsUser = a.subject != nil && a.subject == me
        }
        return a
    }

    var kicker: String
    var headline: String
    var lede: String
    var paragraphs: [String]
    var quote: (text: String, by: String)?
    var author: String
    var scene: Scene
    var caption: String
    /// Jméno hráče, jehož fotku a profil článek ukáže.
    var subject: String?
    var subjectIsUser = false

    var readMinutes: Int {
        let words = ([lede] + paragraphs + [quote?.text ?? ""]).joined(separator: " ").split(separator: " ").count
        return max(1, Int((Double(words) / 180).rounded(.up)))
    }

    init(_ item: CareerNewsItem, me rawMe: String?) {
        var rng = SeededRandom(seed: UInt64(item.id) &* 2654435761)
        let me = rawMe ?? "Hráč"
        let title = item.title
        let body = item.body?.trimmingCharacters(in: .whitespaces).nilIfEmpty
        let season = String(item.date.prefix(4))
        func pick(_ options: [String]) -> String { options.randomElement(using: &rng) ?? "" }

        author = Self.authors[abs(item.id) % Self.authors.count]
        kicker = "Zprávy"
        headline = title
        lede = body ?? title + "."
        paragraphs = []
        quote = nil
        scene = .arena
        caption = "Ilustrační snímek z haly."
        subject = nil

        switch item.type {
        case "result":
            if let night = title.range(of: ". večer: ") {
                // „X vyhrál 3. večer: T“ nebo „Vyhrál jsi 3. večer: T“
                let t = String(title[night.upperBound...])
                let mine = title.hasPrefix("Vyhrál jsi")
                let winner = mine ? me : String(title.components(separatedBy: " vyhrál ").first ?? "")
                kicker = "Ligový večer"
                lede = mine ? "\(me) ovládl další kolo turnaje \(t) a sbírá cenné body do tabulky."
                            : "\(winner) byl nejlepší z hráčů, kteří se v hale sešli na další večer turnaje \(t)."
                paragraphs = [
                    pick(["Večer měl od začátku spád. Hráči se střídali u terče v rychlém tempu a publikum hlasitě reagovalo na každé maximum.",
                          "Hala byla zaplněná do posledního místa a atmosféra připomínala spíš velké finále než jedno z ligových kol."]),
                    "\(winner) zvládl tři zápasy za sebou a v rozhodujících chvílích trefoval double, na který soupeři čekali marně. Za vítězství večera bere bonusové body do celkového pořadí.",
                    pick(["Do konce ligové fáze zbývá ještě několik večerů a pořadí v tabulce je zatím velmi těsné.",
                          "Každý večer teď může zamíchat tabulkou. Na postup do play-off budou potřeba body i z dalších kol."])
                ]
                quote = (pick(["Takové večery mám nejradši. Plná hala a tlak od prvního legu.",
                               "Bylo to náročné, ale ruka držela. Beru body a jdu dál."]), winner)
                scene = .trophy
                caption = "Vítěz večera přebírá trofej. Ilustrační snímek."
                subject = winner
                subjectIsUser = mine
            } else if let split = title.range(of: " vyhrál ") {
                let winner = String(title[..<split.lowerBound])
                let t = String(title[split.upperBound...])
                let mine = winner == me
                var runnerUp: String?
                var score: String?
                if let body, body.hasPrefix("Ve finále porazil ") {
                    var rest = String(body.dropFirst("Ve finále porazil ".count))
                    if rest.hasSuffix(".") { rest.removeLast() }
                    var parts = rest.split(separator: " ").map(String.init)
                    if let last = parts.last, last.contains(":") { score = parts.removeLast() }
                    runnerUp = parts.joined(separator: " ").nilIfEmpty
                }
                let final = runnerUp.map { ru in "Ve finále porazil \(ru)" + (score.map { " \($0)" } ?? "") + "." } ?? ""
                kicker = mine ? "Titul!" : (item.importance ?? 1 >= 3 ? "Major" : "Výsledky")
                headline = mine ? "\(me) je vítězem turnaje \(t)!" : title
                lede = mine ? "Velký den kariéry: \(me) zvedl nad hlavu trofej pro vítěze turnaje \(t). " + final
                            : "\(winner) ovládl \(t) a připsal si další titul. " + final
                if mine {
                    paragraphs = [
                        pick(["Od prvního kola bylo vidět, že \(me) přijel s jasným cílem. Průměry šly s každým zápasem nahoru a sebevědomí u terče rostlo.",
                              "Cesta turnajem nebyla jednoduchá, ale \(me) zvládl i zápasy, ve kterých musel dotahovat ztrátu."]),
                        runnerUp.map { ru in "Finále proti hráči \(ru) mělo dramatický průběh. " + (score.map { "Konečné skóre \($0) ale" } ?? "Konečný výsledek ale") + " ukazuje, kdo měl ve větších chvílích pevnější ruku." }
                            ?? "Ve finále předvedl nejlepší výkon celého turnaje a soupeř neměl odpověď.",
                        "Kromě trofeje si odnáší i prize money a body do žebříčku, které se projeví v pořadí Order of Merit a v nasazení na dalších turnajích sezóny \(season).",
                        pick(["Teď ho čeká krátký odpočinek. Pak se okruh přesouvá dál a od vítěze se bude čekat víc.",
                              "Po takovém výsledku už ho ostatní nebudou brát jako outsidera."])
                    ]
                    quote = (pick(["Tohle je pro všechny, kdo mi věřili. Na tenhle moment jsem trénoval stovky hodin.",
                                   "Ještě mi to nedochází. Při posledním doublu se mi třásla ruka, ale padl.",
                                   "Je to obrovský pocit. Ale chci víc, tohle je teprve začátek."]), me)
                    scene = .trophy
                    caption = "\(me) s trofejí pro vítěze turnaje \(t)."
                    subjectIsUser = true
                    subject = me
                } else {
                    paragraphs = [
                        pick(["\(winner) zvládl rozhodující chvíle turnaje \(t) s chladnou hlavou. Po celý den držel vysoké tempo a soupeřům nedal mnoho šancí.",
                              "\(winner) přijel do \(t) v dobré formě a potvrdil ji. V každém kole působil klidně a svoje legy dotahoval bez zaváhání."]),
                        runnerUp.map { ru in "Ve finále narazil na hráče \(ru). " + (score.map { "Zápas skončil \($0) a" } ?? "Zápas") + " rozhodly hlavně koncovky: \(winner) trefoval double v klíčových momentech, zatímco soupeř několikrát zaváhal." }
                            ?? "Rozhodující zápas měl jasný průběh a vítěz si šel pro trofej s přehledem.",
                        "Titul znamená cenný zisk do žebříčku. \(winner) se posune v pořadí a před dalšími turnaji sezóny \(season) bude patřit k hráčům, na které si ostatní musí dávat pozor.",
                        pick(["Pro tebe je to připomínka, jaká úroveň na okruhu panuje. Kdo chce vyhrávat, musí držet podobné průměry.",
                              "Okruh se teď přesouvá dál a hráči mají jen pár dní na regeneraci."])
                    ]
                    quote = (pick(["Dneska to padalo. Od prvního legu jsem se cítil dobře u terče a věřil jsem si na double.",
                                   "Finále bylo těžké, ale na takové večery trénujete celý rok.",
                                   "Nejsem tu proto, abych vyhrál jeden turnaj. Chci jich mít víc."]), winner)
                    scene = .trophy
                    caption = "\(winner) slaví vítězství v turnaji \(t)."
                    subject = winner
                }
            } else if let colon = title.range(of: ": ", options: .backwards) {
                // „T: čtvrtfinále“
                let t = String(title[..<colon.lowerBound])
                let label = String(title[colon.upperBound...])
                let deep = ["finále", "semifinále", "čtvrtfinále"].contains(label)
                kicker = "Tvůj turnaj"
                let place = label.hasPrefix("posledních ") ? "v kole " + label : ["finále": "až ve finále", "semifinále": "v semifinále", "čtvrtfinále": "ve čtvrtfinále"][label] ?? "(\(label))"
                headline = label == "finále" ? "\(me) prohrál až ve finále turnaje \(t)"
                         : deep ? "\(me) došel na turnaji \(t) až do: \(label)" : "\(me) končí na turnaji \(t) \(place)"
                lede = deep ? "Silný týden. \(me) se na turnaji \(t) probojoval mezi nejlepší a odváží si body i prize money."
                            : "Turnaj \(t) je pro hráče \(me) u konce \(place)."
                paragraphs = [
                    deep ? pick(["\(me) prošel úvodními koly bez větších problémů a postupně zvyšoval průměr. Ve vyřazovací fázi ukázal, že patří mezi hráče, se kterými se musí počítat.",
                                 "Takový výsledek se nerodí náhodou. \(me) hrál vyrovnaně a v těsných legách měl pevnější nervy než soupeři."])
                         : pick(["Tentokrát to na hlubší postup nestačilo. Soupeři byli v klíčových chvílích přesnější a \(me) nedokázal využít všechny šance na double.",
                                 "Turnaj ukázal, na čem je potřeba zapracovat. Scoring byl v pořádku, ale koncovky ještě nemají potřebnou jistotu."]),
                    "Výsledek se propíše do žebříčků a ovlivní nasazení na dalších turnajích. V kalendáři sezóny \(season) je ale stále dost příležitostí body dohnat.",
                    pick(["Další zastávka okruhu je za dveřmi. Mezitím je čas na trénink a odpočinek.",
                          "Teď je důležité udržet formu a nenechat se rozhodit."])
                ]
                quote = deep ? (pick(["Cítím, že jsem blízko. Ještě kousek a můžu sahat po titulu.", "Jsem spokojený, ale nechci se zastavit tady."]), me)
                             : (pick(["Bolí to, ale poučím se. Příště to bude jiné.", "Nebyl to můj den. Hlavu nahoru a jde se trénovat."]), me)
                scene = deep ? .trophy : .board
                caption = "\(me) během turnaje \(t). Ilustrační snímek."
                subject = me
                subjectIsUser = true
            }

        case "match":
            let won = title.hasPrefix("Výhra")
            let afterWord = title.drop { $0 != " " }.dropFirst()
            let parts = afterWord.components(separatedBy: ": ")
            let score = parts.first ?? ""
            let t = parts.dropFirst().joined(separator: ": ")
            let round = body?.replacingOccurrences(of: " (simulováno).", with: "").replacingOccurrences(of: ".", with: "") ?? "zápas"
            kicker = won ? "Výhra" : "Prohra"
            headline = won ? "\(me) slaví výhru \(score) na turnaji \(t)" : "\(me) padá \(score) na turnaji \(t)"
            lede = "\(round): " + (won ? "\(me) zvládl zápas a postupuje dál." : "\(me) tentokrát na soupeře nestačil.")
            paragraphs = [
                won ? pick(["Zápas začal opatrně, ale jakmile \(me) poprvé brejkl soupeřův leg, převzal kontrolu a už ji nepustil.",
                            "\(me) od začátku tlačil vysokým scoringem a soupeře nutil hrát pod tlakem."])
                    : pick(["Soupeř hrál od prvních šipek velmi přesně a \(me) se marně snažil najít rytmus.",
                            "Zápas byl dlouho vyrovnaný, rozhodlo ale několik nepovedených pokusů na double v klíčových legách."]),
                won ? "Výsledek \(score) znamená postup do dalšího kola. Tam už čeká silnější soupeř a bude potřeba přidat."
                    : "Prohra \(score) znamená konec v této fázi turnaje. Zápas se ale dá rozebrat a vzít si z něj ponaučení.",
                "Kompletní statistiky zápasu najdeš v detailu turnaje \(t)."
            ]
            quote = won ? (pick(["Dneska to šlo. Hlavně jsem nepustil soupeře do hry.", "Výhra je výhra. Jdeme dál."]), me)
                        : (pick(["Soupeř byl lepší, to musím uznat.", "Měl jsem šance, ale double nepadal."]), me)
            scene = .board
            caption = "Souboj u terče na turnaji \(t). Ilustrační snímek."
            subject = me
            subjectIsUser = true

        case "tournament":
            if title.hasPrefix("Začíná ") {
                let t = String(title.dropFirst("Začíná ".count))
                kicker = "Před turnajem"
                headline = "Startuje \(t). \(me) je u toho"
                lede = (body ?? "") + " Do turnaje \(t) vstupuje i \(me)."
                paragraphs = [
                    pick(["Hala je připravená, terče nainstalované a hráči si v rozcvičovací zóně dolaďují poslední detaily.",
                          "Organizátoři hlásí plné hlediště a těší se na kvalitní darts od prvního kola."]),
                    "\(me) bude chtít navázat na předchozí výkony a posbírat body do žebříčku. Klíčem bude zvládnout úvodní kola bez zbytečných zaváhání.",
                    "Los a pavouka turnaje najdeš v detailu turnaje. Rozpis zápasů se postupně doplňuje s každým odehraným kolem."
                ]
                quote = (pick(["Jdu zápas od zápasu. Nechci se dívat moc daleko dopředu.", "Cítím se dobře, trénink šel podle plánu."]), me)
                caption = "Hala před startem turnaje \(t). Ilustrační snímek."
            } else if title.hasSuffix(" se nekoná") {
                let t = String(title.dropLast(" se nekoná".count))
                kicker = "Kalendář"
                headline = "Turnaj \(t) se letos neuskuteční"
                paragraphs = [
                    "Pořadatelé oznámili, že turnaj \(t) se kvůli nedostatku přihlášených hráčů neuskuteční.",
                    "Pro hráče to znamená volný týden v kalendáři. Někteří ho využijí k tréninku, jiní k odpočinku před dalšími akcemi sezóny \(season)."
                ]
                scene = .season
                caption = "Prázdná hala. Ilustrační snímek."
            } else {
                let parts = title.components(separatedBy: ": ")
                let stage = parts.first ?? ""
                let t = parts.dropFirst().joined(separator: ": ")
                let out = stage == "Konec v první fázi"
                kicker = out ? "Tvůj turnaj" : "Postup"
                headline = out ? "\(me) končí v první fázi turnaje \(t)" : "\(me) na turnaji \(t): \(stage.lowercased())"
                lede = out ? "Pro hráče \(me) turnaj \(t) skončil dřív, než by si přál." : "\(me) zvládl další fázi turnaje \(t) a pokračuje dál."
                paragraphs = [
                    out ? "Do další fáze postoupili jiní. Výsledky ze skupiny ale ukazují, kde jsou rezervy, a to je pro další turnaje cenná informace."
                        : "Postup je zasloužený. \(me) hrál vyrovnaně a soupeřům nedával zbytečné šance.",
                    "Průběžné výsledky a tabulky najdeš v detailu turnaje."
                ]
                scene = out ? .board : .trophy
                caption = "Z dějiště turnaje \(t). Ilustrační snímek."
                subject = me
                subjectIsUser = true
            }

        case "invitation":
            let t = title.components(separatedBy: " na ").dropFirst().joined(separator: " na ")
            kicker = "Kvalifikace"
            headline = title.hasPrefix("Pozvánka") ? "\(me) dostal pozvánku na \(t)" : "\(me) se kvalifikoval na \(t)"
            paragraphs = [
                "Postavení v žebříčcích otevřelo hráči \(me) dveře na turnaj \(t). Pro každého hráče na okruhu je takové místo potvrzením, že se jeho práce vyplácí.",
                pick(["Pole bude silné a každé kolo přinese těžkého soupeře. Na druhou stranu jde o velkou příležitost ukázat se před plnou halou.",
                      "Turnaje na pozvánku mají vlastní atmosféru. Hraje se o velké peníze a sleduje je mnohem víc fanoušků."])
            ]
            quote = (pick(["Na takové turnaje se hráč těší celou sezónu.", "Je to odměna za celou sezónu. Chci si to užít a zahrát dobře."]), me)
            scene = .card
            caption = "Pozvánka na \(t). Ilustrační snímek."

        case "tour_card":
            let good = title.hasPrefix("Máš") || title.hasPrefix("Získal")
            let bad = title.hasPrefix("Přišel") || title.contains("nevyšla")
            kicker = "Tour Card"
            if good {
                headline = "\(me) má Tour Card! Otevírá se profesionální okruh"
                paragraphs = [
                    "Splnil se cíl, za kterým jde každý hráč na nižších úrovních. \(me) získal Tour Card a může startovat na turnajích profesionálního okruhu.",
                    "Tour Card platí dvě sezóny. Během nich bude potřeba sbírat body do Order of Merit, aby si ji \(me) udržel i do dalších let.",
                    "Přichází silnější soupeři, větší haly i vyšší prize money. Kalendář se tím výrazně rozšíří."
                ]
                quote = (pick(["Tohle je sen. Teď začíná ta pravá práce.", "Nemám slov. Tolik let jsem na to čekal."]), me)
            } else if bad {
                headline = bad && title.hasPrefix("Přišel") ? "\(me) přichází o Tour Card" : "Tour Card tentokrát nevyšla"
                paragraphs = [
                    "Body v žebříčku nestačily a \(me) se musí s profesionálním okruhem na čas rozloučit.",
                    "Cesta zpátky ale existuje. Q-School a Challenge Tour dávají každý rok šanci těm, kteří se nevzdají."
                ]
                quote = (pick(["Je to rána, ale vrátím se.", "Teď to bolí. Ale za rok tu jsem znovu."]), me)
            } else {
                paragraphs = [
                    lede,
                    "Noví držitelé Tour Card se od příští sezóny objeví na turnajích profesionálního okruhu a seznam soupeřů se tak promíchá."
                ]
            }
            scene = .card
            caption = "Tour Card, vstupenka na profesionální okruh. Ilustrační snímek."
            if good || bad { subject = me; subjectIsUser = true }

        case "sponsor":
            kicker = "Byznys"
            paragraphs = [
                title.hasPrefix("Nabídka") ? "Na stole je nová sponzorská nabídka. Pro hráče je stabilní příjem mimo prize money důležitý, pokrývá cestování, vybavení i trénink."
                    : title.hasPrefix("Podepsal") ? "Smlouva je podepsaná. Logo nového partnera se objeví na dresu a příjem pomůže financovat celou sezónu."
                    : "Spolupráce se sponzorem vypršela. Teď bude potřeba hledat nového partnera, který pomůže pokrýt náklady na sezónu.",
                "Přehled příjmů a smluv najdeš v záložce Peníze."
            ]
            scene = .sponsor
            caption = "Podpis smlouvy. Ilustrační snímek."

        case "season":
            kicker = "Sezóna"
            headline = title + ". Svět darts se připravuje na další rok"
            paragraphs = [
                pick(["Poslední šipky sezóny dolétly. Hráči bilancují a týmy plánují, co dál.",
                      "Sezóna je u konce a s ní přichází čas na bilancování."]),
                body.map { "Čísla roku: " + $0 } ?? "Žebříčky se uzavírají a rozdělují se karty na příští rok.",
                "\(me) má teď chvíli na odpočinek. Přehled celé sezóny najdeš v profilu hráče."
            ]
            scene = .season
            caption = "Konec sezóny \(season). Ilustrační snímek."

        case "achievement":
            kicker = "Milník"
            headline = "\(me): " + (title.hasPrefix("Nový úspěch: ") ? String(title.dropFirst("Nový úspěch: ".count)) : title)
            paragraphs = [
                "Další zápis do historie kariéry. Takové milníky ukazují, jak velký kus cesty už \(me) urazil.",
                "Všechny úspěchy jsou v profilu hráče."
            ]
            quote = (pick(["Je hezké se na chvíli zastavit a ohlédnout se.", "Takové věci potěší. Ale chci jich sbírat víc."]), me)
            scene = .trophy
            caption = "Ilustrační snímek."
            subject = me
            subjectIsUser = true

        case "career":
            kicker = "Kariéra"
            paragraphs = [
                title.hasPrefix("Začíná") ? "Rodí se nový příběh. \(me) vstupuje do světa šipek s cílem dostat se mezi profesionály a jednou hrát o největší tituly."
                    : "Kariéra se nastavila podle skutečných výkonů. Soupeři teď odpovídají tomu, jak \(me) opravdu hází.",
                pick(["Cesta vede přes regionální turnaje, Q-School a Challenge Tour až na profesionální okruh.",
                      "Každý zápas, který dohraješ šipku po šipce, se počítá."])
            ]
            quote = (pick(["Těším se na každý zápas.", "Mám jasný cíl a jdu si za ním."]), me)
            scene = .arena
            caption = "Ilustrační snímek."
            subject = me
            subjectIsUser = true

        case "retirement":
            let name = title.replacingOccurrences(of: " končí kariéru", with: "")
            kicker = "Loučení"
            lede = "\(name) oznámil konec profesionální kariéry."
            paragraphs = [
                "Po letech na okruhu \(name) pověsil šipky na hřebík. Fanoušci ho budou mít v paměti díky řadě nezapomenutelných zápasů.",
                "Okruh tím ztrácí známou tvář a místo pro další generaci hráčů se o kousek uvolňuje."
            ]
            quote = (pick(["Bylo to krásných pár let. Děkuju fanouškům za všechno.", "Je čas uvolnit místo mladším."]), name)
            scene = .arena
            caption = "Ilustrační snímek."
            subject = name

        default:
            paragraphs = [body ?? title]
        }

        if paragraphs.isEmpty { paragraphs = [body ?? title] }
        if !subjectIsUser, subject == me { subjectIsUser = true }
    }
}

/// Deterministický generátor (SplitMix64), aby měl článek i fotka pokaždé stejnou podobu.
struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
