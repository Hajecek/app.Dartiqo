import SwiftUI

/// Převody skutečných dat appky na sdílený úspěch.
extension SocialAchievement {
    /// Odemčený tréninkový úspěch; datum je den odemčení.
    init(training unlock: AchievementUnlock) {
        self.init(source: .training, key: unlock.key, title: TrainingAchievements.title(unlock.key),
                  detail: nil, value: nil, date: Self.day(unlock.unlockedAt), careerId: nil)
    }

    /// Úspěch z kariéry; bez klíče (starší server) sdílet nejde. Název a popis server stejně vezme z DB.
    init?(career achievement: CareerAchievement, careerID: String) {
        guard let key = achievement.key, !key.isEmpty else { return nil }
        self.init(source: .career, key: key, title: String(achievement.title.prefix(80)),
                  detail: achievement.detail.map { String($0.prefix(160)) }, value: nil,
                  date: achievement.date.count >= 10 ? String(achievement.date.prefix(10)) : nil, careerId: careerID)
    }

    /// Osobní rekord: hodnota tak, jak ji ukazují statistiky, datum zápasu, pokud je známé.
    init(record: PlayerRecord) {
        self.init(source: .record, key: record.key, title: record.title,
                  detail: nil, value: record.display, date: record.date.map(Self.day), careerId: nil)
    }

    /// `YYYY-MM-DD` v místním kalendáři (den, jak ho hráč zažil).
    static func day(_ date: Date) -> String {
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}

/// Výběr úspěchu ve třech sekcích: Trénink, Kariéra a Rekordy.
struct SocialAchievementPicker: View {
    /// Úspěch, který je teď v konceptu (zvýrazní se).
    let selected: SocialAchievement?
    let onPick: (SocialAchievement) -> Void

    @EnvironmentObject private var store: AppStore
    @ObservedObject private var account = DartiqoAccount.shared

    private enum CareerState {
        case loading
        case noCareer
        case failed(String)
        case loaded([SocialAchievement])
    }

    @State private var career: CareerState = .loading
    /// Název kariéry podle veřejného id (štítek u kariérního úspěchu).
    @State private var careerNames: [String: String] = [:]

    /// Odemčené úspěchy přihlášeného profilu, nejnovější první.
    private var training: [SocialAchievement] {
        guard let owner = store.profile?.id else { return [] }
        return (store.data.achievementUnlocks ?? [])
            .filter { $0.owner == owner }
            .sorted { $0.unlockedAt > $1.unlockedAt }
            .map(SocialAchievement.init(training:))
    }

    /// Osobní rekordy profilu v X01 za celou dobu. Jen ty, které server přijme.
    private var records: [SocialAchievement] {
        guard let profile = store.profile else { return [] }
        return PlayerStats.make(matches: store.matches, playerID: profile.id, mode: .x01, range: nil)
            .records
            .filter(\.isShareable)
            .map(SocialAchievement.init(record:))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            section("Trénink")
            if training.isEmpty {
                SocialComposerEmptyHint(text: "Zatím žádné tréninkové úspěchy.")
            } else {
                rows(training)
            }

            section("Kariéra")
            careerSection

            section("Rekordy")
            if records.isEmpty {
                SocialComposerEmptyHint(text: "Zatím nemáš osobní rekord. Po zápase ho tu najdeš.")
            } else {
                rows(records)
            }
        }
        .task { await loadCareer() }
    }

    // MARK: Kariéra

    @ViewBuilder
    private var careerSection: some View {
        switch career {
        case .loading:
            ProgressView()
                .tint(.white)
                .frame(maxWidth: .infinity)
                .padding(16)
        case .noCareer:
            SocialComposerEmptyHint(text: "Kariéru jsi ještě nezačal.")
        case .failed(let message):
            VStack(alignment: .leading, spacing: 10) {
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.orange)
                Button {
                    Task { await loadCareer() }
                } label: {
                    Label("Zkusit znovu", systemImage: "arrow.clockwise")
                        .font(.system(size: 14, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(.white.opacity(0.1), in: Capsule())
                        .foregroundStyle(.white)
                }
                .buttonStyle(SocialTileStyle())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(SocialCardBackground())
        case .loaded(let items) where items.isEmpty:
            SocialComposerEmptyHint(text: "V kariéře zatím nemáš úspěchy.")
        case .loaded(let items):
            rows(items)
        }
    }

    /// Úspěchy ze všech aktivních kariér přihlášeného hráče, nejnovější první.
    /// Když některá kariéra selže, ukáže se, co se načetlo; chyba jen když selžou všechny.
    private func loadCareer() async {
        guard account.isSignedIn, let api = CareerAPI() else {
            career = .noCareer
            return
        }
        career = .loading
        let careers: [CareerSummary]
        do {
            careers = try await api.careers()
        } catch {
            career = .failed("Úspěchy z kariéry se nepodařilo načíst.")
            return
        }
        guard !careers.isEmpty else {
            career = .noCareer
            return
        }
        careerNames = Dictionary(careers.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        let results = await withTaskGroup(of: [SocialAchievement]?.self) { group in
            for summary in careers {
                group.addTask {
                    guard let items = try? await api.achievements(summary.id) else { return nil }
                    return items.compactMap { SocialAchievement(career: $0, careerID: summary.id) }
                }
            }
            var all: [[SocialAchievement]?] = []
            for await result in group { all.append(result) }
            return all
        }
        let loaded = results.compactMap { $0 }
        guard !loaded.isEmpty else {
            career = .failed("Úspěchy z kariéry se nepodařilo načíst.")
            return
        }
        // Datum je YYYY-MM-DD, takže stačí porovnat text; bez data na konec.
        career = .loaded(loaded.flatMap { $0 }.sorted { ($0.date ?? "") > ($1.date ?? "") })
    }

    // MARK: Řádky

    private func section(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .heavy))
            .kerning(0.6)
            .textCase(.uppercase)
            .foregroundStyle(.white.opacity(0.5))
            .padding(.top, 6)
            .accessibilityAddTraits(.isHeader)
    }

    private func rows(_ items: [SocialAchievement]) -> some View {
        LazyVStack(spacing: 10) {
            ForEach(items, id: \.self) { achievement in
                Button {
                    onPick(achievement)
                } label: {
                    row(achievement, selected: selected == achievement)
                }
                .buttonStyle(SocialTileStyle())
            }
        }
    }

    private func row(_ achievement: SocialAchievement, selected: Bool) -> some View {
        let accent = achievement.tints[0]
        let careerName = achievement.careerId.flatMap { careerNames[$0] }
        let meta = [careerName, achievement.formattedDate].compactMap { $0 }.joined(separator: " · ")
        return HStack(alignment: .top, spacing: 14) {
            Image(systemName: achievement.symbol)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(selected ? .black : accent)
                .frame(width: 50, height: 50)
                .background(selected ? accent : accent.opacity(0.16), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(achievement.title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                if let detail = achievement.detail, !detail.isEmpty {
                    Text(detail)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(3)
                }
                if !meta.isEmpty {
                    Text(meta)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.45))
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if let value = achievement.value, !value.isEmpty {
                Text(value)
                    .font(.system(size: 17, weight: .heavy).monospacedDigit())
                    .foregroundStyle(accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .padding(16)
        .background(SocialCardBackground())
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(accent, lineWidth: selected ? 1.5 : 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
