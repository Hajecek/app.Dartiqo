import SwiftUI

/// Kalendář turnajů: měsíc s tečkami podle typu šipek, pod ním turnaje vybraného dne.
struct TournamentCalendarTab: View {
    private let model = TournamentHubModel.shared
    @State private var month = Calendar.prague.dateInterval(of: .month, for: .now)!.start
    @State private var day: Date? = Calendar.prague.startOfDay(for: .now)
    @State private var type: TournamentDartType?
    @State private var items: [Tournament] = []
    @State private var error: String?
    @State private var loading = false

    private let calendar = Calendar.prague

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                TournamentTypePicker(type: $type)
                header
                grid
                if let error {
                    TournamentErrorCard(message: error) { Task { await load() } }
                }
                dayList
            }
            .padding(16)
        }
        .task(id: "\(month.timeIntervalSince1970)-\(type?.rawValue ?? "")") { await load() }
    }

    private var header: some View {
        HStack {
            Button("Předchozí měsíc", systemImage: "chevron.left") { shift(-1) }
                .labelStyle(.iconOnly)
                .disabled(month <= calendar.dateInterval(of: .month, for: .now)!.start)
            Spacer()
            Text(month.formatted(.dateTime.month(.wide).year().locale(Locale(identifier: "cs_CZ"))).capitalized)
                .font(.title3.weight(.bold))
            if loading { ProgressView().padding(.leading, 6) }
            Spacer()
            Button("Další měsíc", systemImage: "chevron.right") { shift(1) }
                .labelStyle(.iconOnly)
        }
        .font(.title3)
    }

    private var grid: some View {
        let days = monthDays()
        let byDay = Dictionary(grouping: items) { $0.startDate ?? "" }
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
        return LazyVGrid(columns: columns, spacing: 6) {
            ForEach(["Po", "Út", "St", "Čt", "Pá", "So", "Ne"], id: \.self) {
                Text($0).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
            }
            ForEach(days.indices, id: \.self) { i in
                if let date = days[i] {
                    let key = HubFormat.isoDay(date)
                    let list = byDay[key] ?? []
                    let selected = day.map { calendar.isDate($0, inSameDayAs: date) } ?? false
                    let past = date < calendar.startOfDay(for: .now)
                    Button { day = date } label: {
                        VStack(spacing: 3) {
                            Text("\(calendar.component(.day, from: date))")
                                .font(.callout.weight(calendar.isDateInToday(date) ? .heavy : .regular))
                                .foregroundStyle(selected ? Theme.onAccent : past ? .secondary : .primary)
                            HStack(spacing: 2) {
                                ForEach(Array(Set(list.map(\.dartType))).sorted { $0.rawValue < $1.rawValue }.prefix(3), id: \.self) { t in
                                    Circle().fill(t.color).frame(width: 5, height: 5)
                                }
                            }
                            .frame(height: 5)
                        }
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .background(selected ? AnyShapeStyle(Theme.accentFill) : AnyShapeStyle(Color.clear), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(date.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "cs_CZ")))), \(list.count) turnajů")
                } else {
                    Color.clear.frame(height: 42)
                }
            }
        }
        .padding(10)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder private var dayList: some View {
        if let day {
            let key = HubFormat.isoDay(day)
            let list = items.filter { t in
                guard let s = t.startDate else { return false }
                return s == key || (s < key && (t.endDate ?? s) >= key)
            }
            Text(HubFormat.longDay(day)).font(.headline)
            if list.isEmpty {
                Text("Ten den žádný turnaj neznáme.").font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(list) { t in
                NavigationLink { TournamentDetailView(id: t.id, preview: t) } label: {
                    TournamentRow(tournament: model.current(t))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func shift(_ by: Int) {
        guard let next = calendar.date(byAdding: .month, value: by, to: month) else { return }
        month = next
        day = calendar.isDate(next, equalTo: .now, toGranularity: .month) ? calendar.startOfDay(for: .now) : next
    }

    /// Dny měsíce zarovnané na pondělí (nil = prázdné políčko).
    private func monthDays() -> [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: month) else { return [] }
        let weekday = calendar.component(.weekday, from: month) // 1 = neděle
        let lead = (weekday + 5) % 7
        var out: [Date?] = Array(repeating: nil, count: lead)
        for d in range {
            out.append(calendar.date(byAdding: .day, value: d - 1, to: month))
        }
        return out
    }

    private func load() async {
        guard let api = model.api else { return }
        loading = true
        defer { loading = false }
        let end = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: month) ?? month
        var filter = TournamentFilter()
        filter.type = type
        do {
            items = try await api.calendar(from: HubFormat.isoDay(month), to: HubFormat.isoDay(end), filter: filter).items
            error = nil
        } catch is CancellationError {
        } catch {
            if (error as? URLError)?.code == .cancelled { return }
            self.error = error.localizedDescription
        }
    }
}

extension Calendar {
    /// Gregoriánský kalendář v pražském čase s pondělím jako prvním dnem.
    static let prague: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Prague")!
        c.firstWeekday = 2
        c.locale = Locale(identifier: "cs_CZ")
        return c
    }()
}
