import SwiftUI
import MapKit

/// Výběr místa k příspěvku: hledání přes MapKit (bez polohy telefonu).
struct SocialLocationPicker: View {
    let onPick: (SocialLocation) -> Void
    let onClose: () -> Void
    /// Vnořený do cizí navigace (výběr nálepky Story): bez vlastní `NavigationStack`,
    /// tlačítka Zavřít a nastavení sheetu; zpět vede šipka té navigace.
    let embedded: Bool

    init(embedded: Bool = false, onPick: @escaping (SocialLocation) -> Void, onClose: @escaping () -> Void = {}) {
        self.embedded = embedded
        self.onPick = onPick
        self.onClose = onClose
    }

    private struct Place: Identifiable {
        let id = UUID()
        let name: String
        let subtitle: String
        let lat: Double
        let lng: Double
    }

    @State private var query = ""
    @State private var places: [Place] = []
    @State private var searching = false
    @State private var failed = false
    @FocusState private var focused: Bool

    /// Server bere název nejvýš 120 znaků.
    static let nameLimit = 120

    var body: some View {
        if embedded {
            search
        } else {
            NavigationStack {
                search
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Zavřít", systemImage: "xmark", action: onClose)
                        }
                    }
            }
            .preferredColorScheme(.dark)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color(white: 0.06))
        }
    }

    private var search: some View {
        List {
            if failed {
                Text("Hledání se nepovedlo. Zkus to znovu.")
                    .foregroundStyle(.white.opacity(0.6))
            } else if !query.trimmingCharacters(in: .whitespaces).isEmpty, places.isEmpty, !searching {
                Text("Nic jsme nenašli.")
                    .foregroundStyle(.white.opacity(0.6))
            }
            ForEach(places) { place in
                Button {
                    onPick(SocialLocation(name: String(place.name.prefix(Self.nameLimit)), lat: place.lat, lng: place.lng))
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(Theme.brand)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(place.name)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                            if !place.subtitle.isEmpty {
                                Text(place.subtitle)
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.55))
                                    .lineLimit(2)
                            }
                        }
                    }
                }
                .listRowBackground(Color.white.opacity(0.05))
            }
        }
        .scrollContentBackground(.hidden)
        .overlay {
            if searching && places.isEmpty { ProgressView().tint(.white) }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Hledat místo")
        .searchFocused($focused)
        .navigationTitle("Přidat místo")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: query) { await runSearch() }
        .onAppear { focused = true }
    }

    /// Hledá 300 ms po posledním znaku; nový dotaz předchozí zruší.
    private func runSearch() async {
        let text = query.trimmingCharacters(in: .whitespaces)
        failed = false
        guard !text.isEmpty else {
            places = []
            searching = false
            return
        }
        do {
            try await Task.sleep(for: .milliseconds(300))
        } catch {
            return
        }
        searching = true
        defer { if !Task.isCancelled { searching = false } }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = text
        request.resultTypes = [.address, .pointOfInterest]
        do {
            let response = try await MKLocalSearch(request: request).start()
            guard !Task.isCancelled else { return }
            places = response.mapItems.compactMap { item in
                guard let name = item.name, !name.isEmpty else { return nil }
                let coordinate = item.location.coordinate
                let subtitle = item.address?.shortAddress ?? item.address?.fullAddress ?? ""
                return Place(name: name, subtitle: subtitle == name ? "" : subtitle, lat: coordinate.latitude, lng: coordinate.longitude)
            }
        } catch {
            guard !Task.isCancelled else { return }
            places = []
            failed = true
        }
    }
}
