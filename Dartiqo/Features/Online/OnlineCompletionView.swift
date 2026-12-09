import SwiftUI

/// Procento dokončených online zápasů v toolbaru lobby. Klepnutím se otevře detail.
struct OnlineCompletionBadge: View {
    var completion: MatchCompletionSnapshot?

    var body: some View {
        let percent = completion?.percent
        let tint = OnlineCompletion.color(percent)
        HStack(spacing: 7) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.15), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: CGFloat((percent ?? 0) / 100))
                    .stroke(tint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 16, height: 16)
            Text(percent.map { "\(Int($0.rounded())) %" } ?? "— %")
                .font(.system(size: 15, weight: .heavy).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(percent == nil ? .white.opacity(0.6) : tint)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 4)
        .animation(.smooth, value: percent)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(percent.map { "Dokončeno \(Int($0.rounded())) procent online zápasů" } ?? "Dokončené online zápasy zatím nejsou")
        .accessibilityHint("Otevře přehled online zápasů")
    }
}

/// Detail dokončenosti: bilance ze serveru a seznam online zápasů z historie.
struct OnlineCompletionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: AppStore
    var completion: MatchCompletionSnapshot?

    private var matches: [Match] { store.matches.filter { $0.playedOnline == true && $0.finished } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    summary
                    list
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
                .frame(maxWidth: 760, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Dokončené zápasy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Hotovo") { dismiss() }
                }
            }
            .navigationDestination(for: UUID.self) { id in
                if let match = store.matches.first(where: { $0.id == id }) {
                    MatchDetailView(match: match, profileID: store.profile?.id)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var summary: some View {
        let completed = completion?.completed ?? 0
        let abandoned = completion?.abandoned ?? 0
        let percent = completion?.percent
        let tint = OnlineCompletion.color(percent)
        return VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 22) {
                ZStack {
                    Circle().stroke(Color.white.opacity(0.08), lineWidth: 12)
                    Circle()
                        .trim(from: 0, to: CGFloat((percent ?? 0) / 100))
                        .stroke(tint, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(percent.map { "\(Int($0.rounded()))" } ?? "—")
                            .font(.system(size: 40, weight: .black).width(.expanded))
                            .monospacedDigit()
                            .foregroundStyle(tint)
                        if percent != nil {
                            Text("%")
                                .font(.system(size: 16, weight: .heavy))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 14)
                }
                .frame(width: 124, height: 124)

                VStack(alignment: .leading, spacing: 14) {
                    stat(completed, label: "dohráno", color: Theme.positive)
                    stat(abandoned, label: "opuštěno", color: abandoned > 0 ? .red : .white.opacity(0.35))
                }
                Spacer(minLength: 0)
            }
            Text("Soupeři v lobby vidí, kolik online zápasů dohráváš. Každý opuštěný zápas, i ten, kde ti vypadlo spojení, procento sníží.")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.55))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .modifier(LobbyPanel())
        .accessibilityElement(children: .combine)
    }

    private func stat(_ value: Int, label: String, color: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(value)")
                .font(.system(size: 28, weight: .heavy).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(.white)
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 7, height: 7)
                Text(label)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
    }

    @ViewBuilder
    private var list: some View {
        VStack(alignment: .leading, spacing: 12) {
            OnlineSectionHeader(title: "Online zápasy")
            if matches.isEmpty {
                Text("Zatím tu nic není. Každý dohraný nebo opuštěný online zápas se tu objeví.")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.55))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .modifier(LobbyPanel())
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(matches.enumerated()), id: \.element.id) { index, match in
                        NavigationLink(value: match.id) {
                            OnlineCompletionRow(match: match)
                        }
                        .buttonStyle(.plain)
                        .overlay(alignment: .bottom) {
                            if index < matches.count - 1 {
                                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5).padding(.leading, 74)
                            }
                        }
                    }
                }
                .modifier(LobbyPanel())
            }
        }
    }
}

private struct OnlineCompletionRow: View {
    @EnvironmentObject private var store: AppStore
    var match: Match

    private var me: Int? { match.players.firstIndex { $0.id == store.profile?.id } }
    private var rival: Player? { match.players.indices.first { $0 != me }.map { match.players[$0] } }

    /// Opuštěný je zápas bez vítěze, nebo ten, který soupeř vyhrál, protože hráč odešel.
    private var abandoned: Bool {
        guard match.onlineForfeit == true else { return false }
        return match.winner == nil || match.winner != me
    }

    private var result: String {
        if abandoned { return match.winner == nil ? "Vzdáno" : "Prohra" }
        if match.onlineForfeit == true { return "Výhra · soupeř odešel" }
        return match.winner == me ? "Výhra" : "Prohra"
    }

    var body: some View {
        HStack(spacing: 14) {
            Avatar(name: rival?.name ?? "?", size: 44, photo: rival.flatMap { store.photo(for: $0.id) })
            VStack(alignment: .leading, spacing: 3) {
                Text("vs \(rival?.name ?? "Soupeř")")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("\((match.completedAt ?? match.createdAt).formatted(.dateTime.day().month())) · \(match.config.mode.shortTitle)")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.5))
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                HStack(spacing: 5) {
                    Circle().fill(abandoned ? Color.red : Theme.positive).frame(width: 7, height: 7)
                    Text(abandoned ? "Opuštěno" : "Dohráno")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(abandoned ? Color.red : Theme.positive)
                }
                Text(result)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.3))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Otevře detail zápasu")
    }
}
