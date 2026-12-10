import SwiftUI
import AVKit

/// Galerie Moments. Kostra jako Head-to-Head: záře značky nahoře, velký nadpis, skleněný panel s čísly
/// a pod ním zápasy, každý jako tmavá karta s klipy.
struct MomentsView: View {
    @ObservedObject private var store = MomentStore.shared

    private struct MatchGroup: Identifiable {
        var id: UUID
        var title: String
        var date: Date
        var moments: [Moment]
    }

    private var groups: [MatchGroup] {
        var order: [UUID] = []
        var byMatch: [UUID: [Moment]] = [:]
        for moment in store.moments {
            if byMatch[moment.matchID] == nil { order.append(moment.matchID) }
            byMatch[moment.matchID, default: []].append(moment)
        }
        return order.compactMap { id in
            guard let list = byMatch[id], let first = list.first else { return nil }
            return MatchGroup(id: id, title: first.matchTitle, date: first.matchStartedAt, moments: list.sorted { $0.createdAt < $1.createdAt })
        }
    }

    private let columns = [GridItem(.flexible(), spacing: 12, alignment: .top), GridItem(.flexible(), spacing: 12, alignment: .top)]

    var body: some View {
        let groups = groups
        ScrollView {
            VStack(spacing: 18) {
                hero(matches: groups.count)
                if groups.isEmpty {
                    OverviewSection(title: "Klipy", symbol: "film.stack") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Zatím žádný Moment")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("Zahraj zápas se zápisem Kamera. Dartiqo samo nahraje 180, velká kola, vysoká zavření, vyhrané legy a občas i náhodné kolo.")
                                .font(.system(size: 15))
                                .foregroundStyle(.white.opacity(0.5))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(18)
                    }
                } else {
                    ForEach(groups) { group in
                        OverviewSection(title: sectionTitle(group), symbol: "sportscourt.fill") {
                            VStack(alignment: .leading, spacing: 14) {
                                HStack(alignment: .firstTextBaseline) {
                                    Text(group.title)
                                        .font(.system(size: 17, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Spacer(minLength: 8)
                                    Text("\(group.moments.count)")
                                        .font(.system(size: 17, weight: .heavy).width(.expanded))
                                        .monospacedDigit()
                                        .foregroundStyle(Theme.brand)
                                }
                                LazyVGrid(columns: columns, spacing: 16) {
                                    ForEach(group.moments) { moment in
                                        NavigationLink {
                                            MomentDetailView(momentID: moment.id)
                                        } label: {
                                            MomentTile(moment: moment)
                                        }
                                        .buttonStyle(MomentPressStyle())
                                    }
                                }
                            }
                            .padding(14)
                        }
                    }
                    Text("S přihlášeným účtem se klipy ukládají i na tvůj Dartiqo účet, takže o ně nepřijdeš ani po přeinstalaci. Vidíš je jen ty.")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.42))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 9)
                }
            }
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
            .background(alignment: .top) {
                HomeHeroBackground()
                    .offset(y: -HomeHeroBackground.overhang)
            }
        }
        .scrollIndicators(.hidden)
        .background(Color.black.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .navigationTitle("Moments")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .toolbarBackground(.hidden, for: .navigationBar)
    }

    private func sectionTitle(_ group: MatchGroup) -> String {
        group.date.formatted(.dateTime.day().month(.wide).hour().minute())
    }

    // MARK: Hlavička

    private func hero(matches: Int) -> some View {
        let moments = store.moments
        let maxima = moments.filter { $0.kind == .oneEighty }.count
        let checkouts = moments.filter { $0.kind == .highCheckout }.map(\.credited).max()
        let wins = moments.filter { $0.kind == .legWin || $0.kind == .matchWin }.count
        return VStack(spacing: 0) {
            ZStack {
                HomeDots()
                    .frame(height: 230)
                    .mask(
                        RadialGradient(colors: [.black, .black.opacity(0.6), .clear], center: .center, startRadius: 20, endRadius: 210)
                    )
                VStack(spacing: 10) {
                    Image(systemName: "film.stack.fill")
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(Theme.brandBlack)
                        .frame(width: 96, height: 96)
                        .background(Theme.brand, in: Circle())
                        .overlay(Circle().strokeBorder(.black.opacity(0.15), lineWidth: 3))
                        .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
                        .accessibilityHidden(true)
                    Text("MOMENTS")
                        .font(.system(size: 30, weight: .black).width(.expanded))
                        .kerning(-1)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(ProfileChrome.gradient)
                        .shadow(color: .black.opacity(0.45), radius: 8, y: 4)
                        .accessibilityAddTraits(.isHeader)
                    Text(momentCount(moments.count, "klip", "klipy", "klipů") + "  ·  " + momentCount(matches, "zápas", "zápasy", "zápasů"))
                        .font(.system(size: 15, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.75))
                }
                .padding(.vertical, 14)
            }

            HStack(spacing: 0) {
                panelStat(value: "\(maxima)", label: "180", accent: true)
                panelDivider
                panelStat(value: checkouts.map { "\($0)" } ?? "—", label: "NEJVYŠŠÍ ZAVŘENÍ")
                panelDivider
                panelStat(value: "\(wins)", label: "VÝHRY")
            }
            .padding(.vertical, 16)
            .glassEffect(.regular.tint(Color.black.opacity(0.25)), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .accessibilityElement(children: .combine)
        }
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private func panelStat(value: String, label: String, accent: Bool = false) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 28, weight: .black).width(.expanded))
                .kerning(-0.8)
                .monospacedDigit()
                .foregroundStyle(accent ? Theme.brand : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            MomentPanelLabel(text: label)
        }
        .frame(maxWidth: .infinity)
    }

    private var panelDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.12))
            .frame(width: 1, height: 44)
    }
}

private func momentCount(_ count: Int, _ one: String, _ few: String, _ many: String) -> String {
    let word = count == 1 ? one : (2...4).contains(count) ? few : many
    return "\(count) \(word)"
}

/// Popisek ve skleněném panelu.
private struct MomentPanelLabel: View {
    var text: String
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .kerning(1)
            .foregroundStyle(.white.opacity(0.5))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

private struct MomentPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

/// Klip v mřížce: náhled se štítkem a délkou, pod ním komentář a kdy v zápase vznikl.
private struct MomentTile: View {
    var moment: Moment

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Color(white: 0.14)
                .aspectRatio(3 / 4, contentMode: .fit)
                .overlay {
                    if let image = MomentStore.shared.thumbnail(moment) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    }
                }
                .overlay {
                    LinearGradient(colors: [.black.opacity(0.35), .clear, .clear, .black.opacity(0.55)], startPoint: .top, endPoint: .bottom)
                }
                .overlay(alignment: .topLeading) {
                    MomentBadge(kind: moment.kind)
                        .padding(8)
                }
                .overlay {
                    Image(systemName: "play.fill")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .glassEffect(.regular.tint(Color.black.opacity(0.2)), in: Circle())
                }
                .overlay(alignment: .bottomTrailing) {
                    Text(Duration.seconds(moment.duration.rounded()).formatted(.time(pattern: .minuteSecond)))
                        .font(.system(size: 12, weight: .heavy).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.black.opacity(0.55), in: Capsule())
                        .padding(8)
                }
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                )
            VStack(alignment: .leading, spacing: 3) {
                Text(moment.comment)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(moment.whenInMatch)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.45))
                    .lineLimit(1)
            }
            .padding(.horizontal, 2)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Přehraje klip")
    }
}

/// Žlutý štítek s druhem Momentu.
struct MomentBadge: View {
    var kind: MomentKind
    var large = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: kind.symbol)
            Text(kind.title.uppercased())
                .kerning(0.6)
        }
        .font(.system(size: large ? 12 : 10, weight: .heavy))
        .foregroundStyle(Theme.brandBlack)
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .padding(.horizontal, large ? 10 : 8)
        .padding(.vertical, large ? 6 : 5)
        .background(Theme.brand, in: Capsule())
    }
}

/// Jeden Moment: klip dokola, pod ním velký nadpis, panel s koly a body a podrobnosti jako sekce.
struct MomentDetailView: View {
    @ObservedObject private var store = MomentStore.shared
    @Environment(\.dismiss) private var dismiss
    var momentID: UUID
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?
    @State private var comment = ""
    @State private var confirmDelete = false
    @FocusState private var editing: Bool

    private var moment: Moment? { store.moments.first { $0.id == momentID } }

    var body: some View {
        ScrollView {
            if let moment {
                VStack(spacing: 18) {
                    video(moment)
                    heading(moment)
                    panel(moment)
                    OverviewSection(title: "Komentář", symbol: "text.bubble.fill") {
                        HStack(alignment: .top, spacing: 12) {
                            TextField("Napiš, co se stalo", text: $comment, axis: .vertical)
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.white)
                                .tint(Theme.brand)
                                .focused($editing)
                                .submitLabel(.done)
                                .onSubmit { editing = false }
                                .onChange(of: editing) { _, focused in
                                    if !focused { saveComment() }
                                }
                            Image(systemName: editing ? "checkmark.circle.fill" : "pencil")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Theme.brand)
                                .frame(width: 28, height: 28)
                                .contentShape(Rectangle())
                                .onTapGesture { editing.toggle() }
                                .accessibilityLabel(editing ? "Hotovo" : "Upravit komentář")
                        }
                        .padding(18)
                    }
                    OverviewSection(title: "Zápas", symbol: "sportscourt.fill") {
                        VStack(spacing: 0) {
                            row("calendar", "Datum", moment.createdAt.formatted(.dateTime.day().month(.wide).year().hour().minute()))
                            divider
                            row("sportscourt.fill", "Zápas", moment.matchTitle)
                            divider
                            row("clock.fill", "Kdy", moment.whenInMatch)
                            divider
                            row("person.fill", "Hráč", moment.playerName)
                            if !moment.darts.isEmpty {
                                divider
                                dartsRow(moment.darts)
                            }
                        }
                    }
                    actions(moment)
                }
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
                .background(alignment: .top) {
                    HomeHeroBackground()
                        .offset(y: -HomeHeroBackground.overhang)
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(Color.black.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .navigationTitle(moment?.kind.title ?? "Moment")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear {
            guard let moment, player == nil else { return }
            comment = moment.comment
            let queue = AVQueuePlayer()
            looper = AVPlayerLooper(player: queue, templateItem: AVPlayerItem(url: store.videoURL(moment)))
            player = queue
            queue.play()
        }
        .onDisappear {
            player?.pause()
            if editing { saveComment() }
        }
        .confirmationDialog("Smazat tenhle Moment?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Smazat", role: .destructive) {
                if let moment { store.delete(moment) }
                dismiss()
            }
        } message: {
            Text("Video se smaže z telefonu i z tvého účtu a nejde vrátit.")
        }
    }

    private func saveComment() {
        store.updateComment(momentID, to: comment.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private func video(_ moment: Moment) -> some View {
        VideoPlayer(player: player)
            .aspectRatio(3 / 4, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .background(Color.black)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.45), radius: 18, y: 10)
    }

    private func heading(_ moment: Moment) -> some View {
        VStack(spacing: 8) {
            MomentBadge(kind: moment.kind, large: true)
            Text(headline(moment))
                .font(.system(size: 30, weight: .black).width(.expanded))
                .kerning(-1)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(ProfileChrome.gradient)
                .shadow(color: .black.opacity(0.45), radius: 8, y: 4)
                .accessibilityAddTraits(.isHeader)
            Text(moment.playerName + "  ·  " + moment.whenInMatch)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white.opacity(0.75))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    /// Velký nadpis: u 180 a výher stačí slovo, jinak body kola.
    private func headline(_ moment: Moment) -> String {
        switch moment.kind {
        case .oneEighty: return "MAXIMUM"
        case .matchWin: return "VÍTĚZSTVÍ"
        case .legWin: return "LEG \(moment.leg)"
        default: return moment.credited > 0 ? "\(moment.credited)" : moment.kind.title.uppercased()
        }
    }

    private func panel(_ moment: Moment) -> some View {
        HStack(spacing: 0) {
            stat(value: "\(moment.credited)", label: "BODY ZA KOLO", accent: true)
            Rectangle().fill(Color.white.opacity(0.12)).frame(width: 1, height: 44)
            stat(value: "\(moment.remaining)", label: "ZBÝVÁ")
            Rectangle().fill(Color.white.opacity(0.12)).frame(width: 1, height: 44)
            stat(value: scoreValue(moment.score), label: scoreLabel(moment.score))
        }
        .padding(.vertical, 16)
        .glassEffect(.regular.tint(Color.black.opacity(0.25)), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    /// „Sety 1 : 0 · Legy 2 : 1“ → v panelu jen legy, ať se číslo vejde.
    private func scoreValue(_ score: String) -> String {
        let legs = score.components(separatedBy: "Legy ").last ?? score
        return legs.replacingOccurrences(of: " : ", with: ":")
    }

    private func scoreLabel(_ score: String) -> String { "LEGY" }

    private func stat(value: String, label: String, accent: Bool = false) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 26, weight: .black).width(.expanded))
                .kerning(-0.8)
                .monospacedDigit()
                .foregroundStyle(accent ? Theme.brand : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            MomentPanelLabel(text: label)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 6)
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.08))
            .frame(height: 1)
            .padding(.leading, 56)
    }

    private func row(_ symbol: String, _ title: String, _ value: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.brand)
                .frame(width: 24)
            Text(title)
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.55))
            Spacer(minLength: 12)
            Text(value)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
    }

    private func dartsRow(_ darts: [String]) -> some View {
        HStack(spacing: 14) {
            Image(systemName: "target")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.brand)
                .frame(width: 24)
            Text("Šipky")
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.55))
            Spacer(minLength: 12)
            HStack(spacing: 6) {
                ForEach(Array(darts.enumerated()), id: \.offset) { _, dart in
                    Text(dart)
                        .font(.system(size: 13, weight: .heavy).width(.expanded))
                        .foregroundStyle(dart.hasPrefix("T") || dart == "BULL" ? Theme.brandBlack : .white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(dart.hasPrefix("T") || dart == "BULL" ? Theme.brand : Color.white.opacity(0.12), in: Capsule())
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }

    private func actions(_ moment: Moment) -> some View {
        HStack(spacing: 12) {
            ShareLink(item: store.videoURL(moment)) {
                Label("Sdílet", systemImage: "square.and.arrow.up")
                    .font(.system(size: 17, weight: .heavy).width(.expanded))
                    .foregroundStyle(Theme.brandBlack)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Theme.brand, in: Capsule())
            }
            .buttonStyle(MomentPressStyle())
            Button {
                confirmDelete = true
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Color(red: 1, green: 0.36, blue: 0.33))
                    .frame(width: 56, height: 56)
                    .background(Color(white: 0.12), in: Circle())
            }
            .buttonStyle(MomentPressStyle())
            .accessibilityLabel("Smazat Moment")
        }
        .padding(.top, 4)
    }
}

/// Krátké oznámení v zápase, že se uložil Moment.
struct MomentSavedToast: View {
    @ObservedObject private var store = MomentStore.shared
    @State private var shown: Moment?

    var body: some View {
        ZStack {
            if let shown {
                HStack(spacing: 10) {
                    Image(systemName: "film.stack.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.brandBlack)
                        .frame(width: 28, height: 28)
                        .background(Theme.brand, in: Circle())
                    VStack(alignment: .leading, spacing: 1) {
                        Text("MOMENT ULOŽEN")
                            .font(.system(size: 10, weight: .heavy))
                            .kerning(1)
                            .foregroundStyle(.white.opacity(0.55))
                        Text(shown.kind.title)
                            .font(.system(size: 15, weight: .heavy).width(.expanded))
                            .foregroundStyle(.white)
                    }
                }
                .padding(.leading, 8)
                .padding(.trailing, 16)
                .padding(.vertical, 8)
                .glassEffect(.regular.tint(Color.black.opacity(0.35)), in: Capsule())
                .environment(\.colorScheme, .dark)
                .transition(.move(edge: .top).combined(with: .opacity))
                .accessibilityElement(children: .combine)
            }
        }
        .animation(.snappy, value: shown?.id)
        .allowsHitTesting(false)
        .onChange(of: store.justSaved?.id) { _, id in
            guard id != nil, let saved = store.justSaved else { return }
            store.justSaved = nil
            shown = saved
            Task {
                try? await Task.sleep(for: .seconds(2.2))
                if shown?.id == saved.id { shown = nil }
            }
        }
    }
}
