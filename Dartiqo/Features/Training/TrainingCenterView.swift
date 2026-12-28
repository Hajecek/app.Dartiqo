import SwiftUI

func trainingDayCount(_ count: Int) -> String {
    switch count {
    case 1: return "1 den"
    case 2, 3, 4: return "\(count) dny"
    default: return "\(count) dní"
    }
}

/// Nahoře přehled progresu a doporučení ze statistik, pod tím kategorie se samostatnými hrami.
/// Hry se přidávají do `TrainingCatalog.shelves`.
struct TrainingCenterView: View {
    @EnvironmentObject private var store: AppStore
    @State private var launch: TrainingLaunch?
    @State private var infoGame: TrainingDefinition?
    @State private var suggestions: [TrainingSuggestion] = []
    @State private var page = PageShape.last

    private var wide: Bool { page == .wide }
    /// Vedle sebe stojí okraj stránky kolem sloupců, pod sebou ho drží každá karta zvlášť.
    private var edge: CGFloat { wide ? 0 : 20 }
    private var columns: [GridItem] {
        wide ? [GridItem(.adaptive(minimum: 221), spacing: 14)]
            : [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                MainAside(wide: wide, gap: 28, spacing: 0, asideFirst: true) {
                    progressCard
                        .padding(.horizontal, edge)
                        .padding(.top, 22)
                        .aside()
                    suggestionsSection
                        .aside()
                    ForEach(TrainingCatalog.shelves) { shelf in
                        shelfSection(shelf)
                    }
                }
            }
            .padding(.bottom, 40)
            .frame(maxWidth: wide ? MainAside.widest : 700)
            .padding(.horizontal, wide ? 24 : 0)
            .frame(maxWidth: .infinity)
        }
        .tracksPage($page)
        .scrollIndicators(.hidden)
        .background(Color.black.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink { XPInfoView() } label: {
                    Image(systemName: "bolt.fill")
                }
                .accessibilityLabel("Za co dostávám XP")
            }
        }
        .environment(\.colorScheme, .dark)
        .navigationDestination(item: $launch) { launch in
            TrainingSetupDestination(launch: launch)
        }
        .sheet(item: $infoGame) { game in
            TrainingInfoSheet(definition: game) {
                infoGame = nil
                launch = TrainingLaunch(gameID: game.id)
            }
        }
        .task(id: store.matches.count &+ store.trainingHistory.count) {
            suggestions = TrainingSuggestions.make(matches: store.matches, sessions: store.trainingHistory, profileID: store.profile?.id)
        }
    }

    private var header: some View {
        let games = TrainingCatalog.shelves.reduce(0) { $0 + $1.definitions.count }
        return VStack(alignment: .leading, spacing: 8) {
            Text("Trénink")
                .font(.system(size: 46, weight: .black).width(.expanded))
                .kerning(-1.4)
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Text(headerCaption(games: games, shelves: TrainingCatalog.shelves.count).uppercased())
                .font(.system(size: 13, weight: .semibold))
                .kerning(1.2)
                .foregroundStyle(.white.opacity(0.42))
        }
        .padding(.horizontal, wide ? 4 : 22)
        .padding(.top, 8)
    }

    private func headerCaption(games: Int, shelves: Int) -> String {
        let gameWord = games == 1 ? "hra" : (2...4).contains(games) ? "hry" : "her"
        let shelfWord = shelves == 1 ? "kategorie" : (2...4).contains(shelves) ? "kategorie" : "kategorií"
        return "\(games) \(gameWord) · \(shelves) \(shelfWord)"
    }

    // MARK: Doporučené

    private var suggestionsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader(title: "Doporučeno pro tebe", symbol: "sparkles", count: suggestions.count)
            if suggestions.isEmpty {
                placeholder(symbol: "chart.bar.xaxis", text: "Zatím málo dat. Odehraj pár zápasů X01 nebo tréninků a doporučení se objeví.")
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(suggestions.enumerated()), id: \.element.id) { index, item in
                        Button { launch = item.launch } label: {
                            suggestionRow(item, last: index == suggestions.count - 1)
                        }
                        .buttonStyle(TrainingRowPressStyle())
                    }
                }
                .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .padding(.horizontal, edge)
            }
        }
    }

    private func suggestionRow(_ item: TrainingSuggestion, last: Bool) -> some View {
        HStack(spacing: 14) {
            Image(systemName: item.symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.black)
                .frame(width: 40, height: 40)
                .background(Theme.brand, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                Text(item.reason)
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Image(systemName: "arrowtriangle.right.fill")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.55))
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) {
            if !last {
                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5).padding(.leading, 72)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    // MARK: Progres

    private var progressCard: some View {
        let accuracy = store.trainingAccuracy.map { "\(Int(($0 * 100).rounded())) %" } ?? "—"
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.brand)
                Text("SÉRIE")
                    .font(.system(size: 12, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(.white.opacity(0.6))
                Spacer(minLength: 8)
                Text("Level \(store.level)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.brand, in: Capsule())
            }

            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(store.trainingStreak)")
                    .font(.system(size: 64, weight: .black).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                Text(trainingDayCount(store.trainingStreak).split(separator: " ").last.map(String.init) ?? "")
                    .font(.system(size: 20, weight: .heavy).width(.expanded))
                    .foregroundStyle(.white.opacity(0.55))
            }
            .padding(.top, 10)
            Text(store.trainingStreak > 0 ? "tréninku v řadě" : "Začni sérii prvním tréninkem")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.5))

            HStack(spacing: 0) {
                stat(accuracy, "přesnost")
                divider
                VStack(alignment: .leading, spacing: 2) {
                    PlayTimeLabel(seconds: store.trainingPlayed, layout: .inline)
                        .foregroundStyle(.white)
                    Text("U TERČE")
                        .font(.system(size: 10, weight: .semibold))
                        .kerning(1)
                        .foregroundStyle(.white.opacity(0.42))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 14)
                divider
                stat("\(store.trainingWeekXP)", "XP / týden")
                    .padding(.leading, 14)
            }
            .padding(.top, 18)
            .overlay(alignment: .top) {
                Rectangle().fill(Color.white.opacity(0.07)).frame(height: 1).offset(y: 4)
            }
            .padding(.top, 4)
        }
        .padding(20)
        .background {
            ZStack(alignment: .topTrailing) {
                Color(white: 0.085)
                RadialGradient(colors: [Theme.brand.opacity(0.16), .clear], center: .topTrailing, startRadius: 0, endRadius: 260)
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.white.opacity(0.06), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private var divider: some View {
        Rectangle()
            .fill(.white.opacity(0.1))
            .frame(width: 1, height: 34)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 22, weight: .heavy).width(.expanded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(.white)
            Text(label.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .kerning(1)
                .foregroundStyle(.white.opacity(0.42))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Kategorie

    private func shelfSection(_ shelf: TrainingShelf) -> some View {
        let games = shelf.definitions
        return VStack(alignment: .leading, spacing: 0) {
            sectionHeader(title: shelf.title, symbol: shelf.symbol, count: games.count)
            if games.isEmpty {
                placeholder(symbol: "hourglass", text: "Hry se připravují. Přidáváme je postupně.")
            } else {
                LazyVGrid(columns: columns, spacing: wide ? 14 : 12) {
                    ForEach(games) { game in
                        Button { launch = TrainingLaunch(gameID: game.id) } label: {
                            TrainingGameTile(game: game, large: wide)
                        }
                        .buttonStyle(TrainingTilePressStyle())
                        .contextMenu {
                            Button("Pravidla", systemImage: "info.circle") { infoGame = game }
                        }
                    }
                }
                .padding(.horizontal, edge)
            }
        }
    }

    private func sectionHeader(title: String, symbol: String, count: Int) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.brand)
                .accessibilityHidden(true)
            Text(title.uppercased())
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 8)
            if count > 0 {
                Text("\(count)")
                    .monospacedDigit()
            }
        }
        .font(.system(size: 13, weight: .semibold))
        .kerning(1.2)
        .foregroundStyle(.white.opacity(0.42))
        .padding(.horizontal, edge + 5)
        .padding(.top, wide ? 28 : 34)
        .padding(.bottom, 12)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func placeholder(symbol: String, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white.opacity(0.5))
                .accessibilityHidden(true)
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.5))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), style: StrokeStyle(lineWidth: 1, dash: [6, 5]))
        )
        .padding(.horizontal, edge)
        .accessibilityElement(children: .combine)
    }
}

private struct TrainingRowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color.white.opacity(configuration.isPressed ? 0.07 : 0))
            .animation(.easeOut(duration: configuration.isPressed ? 0.05 : 0.25), value: configuration.isPressed)
    }
}

private struct TrainingTilePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}

/// Dlaždice jedné tréninkové hry: tmavá jako ostatní karty, barva kategorie jen v ikoně,
/// jemné záři a velké průsvitné ikoně v rohu.
private struct TrainingGameTile: View {
    var game: TrainingDefinition
    /// Větší dlaždice vedle přehledu na iPadu.
    var large = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        let colors = game.category.tileColors
        let tint = colors.first ?? Theme.brand
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: game.category.symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(
                    LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
                .accessibilityHidden(true)
            Spacer(minLength: 16)
            Text(game.title)
                .font(.system(size: large ? 20 : 17, weight: .heavy).width(.expanded))
                .kerning(-0.3)
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
            Text(game.summary)
                .font(.system(size: large ? 14 : 13))
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 5) {
                Image(systemName: "clock")
                Text("\(game.minutes) min".uppercased())
                    .kerning(0.8)
            }
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(tint)
            .padding(.top, 6)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: large ? 204 : 176, alignment: .topLeading)
        .background {
            ZStack(alignment: .bottomTrailing) {
                Color(white: 0.085)
                RadialGradient(colors: [tint.opacity(0.18), .clear], center: .topLeading, startRadius: 0, endRadius: 180)
                Image(systemName: game.category.symbol)
                    .font(.system(size: 96, weight: .bold))
                    .foregroundStyle(tint.opacity(0.08))
                    .rotationEffect(.degrees(-12))
                    .offset(x: 28, y: 28)
                    .accessibilityHidden(true)
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.white.opacity(0.06), lineWidth: 1))
        .contentShape(shape)
        .accessibilityElement(children: .combine)
    }
}

extension TrainingCategory {
    var tileColors: [Color] {
        switch self {
        case .accuracy: return [Color(red: 1.0, green: 0.72, blue: 0.20), Color(red: 0.95, green: 0.48, blue: 0.08)]
        case .doubles: return [Color(red: 1.0, green: 0.42, blue: 0.29), Color(red: 0.86, green: 0.20, blue: 0.20)]
        case .checkout: return [Color(red: 0.18, green: 0.78, blue: 0.48), Color(red: 0.05, green: 0.50, blue: 0.32)]
        case .scoring: return [Color(red: 0.18, green: 0.48, blue: 0.98), Color(red: 0.08, green: 0.22, blue: 0.72)]
        case .endurance: return [Color(red: 0.20, green: 0.74, blue: 0.86), Color(red: 0.06, green: 0.42, blue: 0.62)]
        case .original: return [Color(red: 0.58, green: 0.28, blue: 0.96), Color(red: 0.34, green: 0.12, blue: 0.70)]
        case .adaptive: return [Color(red: 0.96, green: 0.36, blue: 0.62), Color(red: 0.70, green: 0.14, blue: 0.42)]
        case .daily: return [Color(red: 0.36, green: 0.36, blue: 0.40), Color(red: 0.14, green: 0.14, blue: 0.16)]
        }
    }
}

struct TrainingDailyTask: Identifiable {
    var title: String
    var detail: String
    var symbol: String
    var gameID: String
    var done: Bool
    var id: String { gameID }
}

enum TrainingDaily {
    /// Trojice her podle dne a profilu. Stejný den drží stejné úkoly, zítra přijde nová sada.
    static func tasks(
        in sessions: [TrainingSession],
        profile: UUID? = nil,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [TrainingDailyTask] {
        let start = calendar.startOfDay(for: now)
        let today = sessions.filter { $0.status == .completed && ($0.finishedAt ?? $0.startedAt) >= start }
        return TrainingCoach.dailyGameIDs(on: now, profile: profile, calendar: calendar).compactMap { gameID in
            guard let game = TrainingCatalog.find(gameID) else { return nil }
            let done = today.contains { $0.definitionID == gameID && $0.result?.success == true }
            return TrainingDailyTask(
                title: game.title,
                detail: game.summary,
                symbol: game.category.symbol,
                gameID: gameID,
                done: done
            )
        }
    }
}

#if DEBUG
#Preview {
    NavigationStack { TrainingCenterView() }.dartiqoPreview(PreviewSupport.store(activeMatch: false))
}
#endif
