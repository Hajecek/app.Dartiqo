import SwiftUI

/// Žebříčky kariéry (PDC Order of Merit, ProTour, …) k hernímu datu.
struct CareerRankingsView: View {
    @EnvironmentObject private var store: CareerStore
    @State private var system = "pdc_order_of_merit"
    @State private var page: CareerRankingPage?
    @State private var rows: [CareerRankingPage.Row] = []
    @State private var loadingMore = false
    @State private var error: String?

    var body: some View {
        List {
            if let page {
                if let user = page.user {
                    Section {
                        HStack(spacing: 14) {
                            Text(verbatim: "#\(user.position)")
                                .font(.system(size: 34, weight: .bold))
                                .monospacedDigit()
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Tvoje pozice").font(.subheadline.weight(.semibold))
                                Text(verbatim: "\(CareerText.money(user.amount)) · z \(page.total) hráčů")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            CareerMovement(value: user.previousPosition.map { $0 - user.position })
                        }
                        .padding(.vertical, 4)
                    }
                }
                Section {
                    ForEach(rows) { row in
                        NavigationLink(value: CareerRoute.player(row.player.id)) {
                            CareerRankingRow(row: row)
                        }
                        .listRowBackground(row.player.isMe ? Theme.accentFill.opacity(0.18) : nil)
                        .onAppear {
                            if row.id == rows.last?.id { Task { await loadMore() } }
                        }
                    }
                    if loadingMore {
                        ProgressView().frame(maxWidth: .infinity)
                    }
                } header: {
                    HStack {
                        Text("Pořadí")
                        Spacer()
                        Text("Prize money")
                    }
                } footer: {
                    footer(page)
                }
            } else if let error {
                ContentUnavailableView("Žebříček se nepodařilo načíst", systemImage: "exclamationmark.triangle", description: Text(error))
                    .listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .readableList()
        .navigationTitle(CareerText.system(system))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Žebříček", selection: $system) {
                        ForEach(page?.systems ?? [], id: \.code) { s in
                            Text(CareerText.system(s.code)).tag(s.code)
                        }
                    }
                } label: {
                    Label("Žebříček", systemImage: "line.3.horizontal.decrease.circle")
                }
            }
        }
        .overlay { if page == nil && error == nil { ProgressView() } }
        .refreshable {
            await store.reload()
            await load()
        }
        .task(id: "\(system)#\(store.revision)") { await load() }
    }

    private func footer(_ page: CareerRankingPage) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let asOf = page.asOf { Text("Stav k \(CareerText.date(asOf)).") }
            if let notes = page.rule?.notes { Text(notes) }
        }
    }

    private func load() async {
        guard let api = store.api else { return }
        do {
            let first = try await api.rankings(store.careerID, system: system)
            page = first
            rows = first.rows
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func loadMore() async {
        guard let api = store.api, let current = page, current.page < current.pages, !loadingMore else { return }
        loadingMore = true
        defer { loadingMore = false }
        if let next = try? await api.rankings(store.careerID, system: system, page: current.page + 1) {
            page = next
            rows += next.rows.filter { r in !rows.contains { $0.id == r.id } }
        }
    }
}

struct CareerRankingRow: View {
    let row: CareerRankingPage.Row

    var body: some View {
        HStack(spacing: 10) {
            Text(verbatim: "\(row.position)")
                .font(.headline)
                .monospacedDigit()
                .frame(width: 36, alignment: .trailing)
            CareerMovement(value: row.movement, compact: true)
                .frame(width: 26)
            row.player.avatar(size: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text(row.player.isMe ? "\(row.player.name) (ty)" : row.player.name)
                    .font(.subheadline.weight(row.player.isMe ? .bold : .regular))
                    .lineLimit(1)
                if let avg = row.average {
                    Text(verbatim: CareerText.flag(row.player.country) + " " + String(format: "Ø %.1f", avg) + ((row.titles ?? 0) > 0 ? " · \(row.titles!) \(row.titles! == 1 ? "titul" : "titulů")" : ""))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 4)
            Text(CareerText.compactMoney(row.amount))
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Posun v žebříčku: zelená šipka nahoru, červená dolů.
struct CareerMovement: View {
    let value: Int?
    var compact = false

    var body: some View {
        Group {
            if let value, value != 0 {
                HStack(spacing: 1) {
                    Image(systemName: value > 0 ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                        .font(.system(size: compact ? 7 : 9))
                    Text(verbatim: "\(abs(value))")
                        .font(compact ? .caption2.weight(.semibold) : .caption.weight(.semibold))
                        .monospacedDigit()
                }
                .foregroundStyle(value > 0 ? Theme.positive : .red)
                .accessibilityLabel(value > 0 ? "nahoru o \(value)" : "dolů o \(abs(value))")
            } else {
                Text("–").font(.caption2).foregroundStyle(.tertiary).accessibilityHidden(true)
            }
        }
    }
}
