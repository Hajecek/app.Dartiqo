import SwiftUI
import MapKit

/// Mapa turnajů: piny podle typu šipek (STEEL modrá, SOFT růžová, oba fialová), shlukování,
/// okruh kolem mě (10–250 km nebo bez omezení). Mapa jde přes celou obrazovku pod navigaci a lištu
/// s filtry (stejné filtry jako seznam). Turnaje se načítají podle výřezu mapy.
struct TournamentMapTab: View {
    var page = PageShape.phone
    private let model = TournamentHubModel.shared
    private var type: TournamentDartType? { model.filter.type }
    private var radius: Int? { model.filter.radius }
    @State private var items: [Tournament] = []
    @State private var withoutLocation = 0
    @State private var box: TournamentBox?
    @State private var selected: Tournament?
    @State private var error: String?
    @State private var loading = false
    @State private var recenter = 0
    @State private var open: Tournament?

    var body: some View {
        ZStack(alignment: .top) {
            TournamentMKMap(items: items, center: model.location.coordinate, radiusKm: radius, recenter: recenter,
                            onRegion: { box = $0 }, onSelect: { selected = $0 })
                .scrollEdgeEffectHidden(true, for: .all)
                .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    legend
                    Spacer(minLength: 0)
                    if loading {
                        ProgressView()
                            .frame(width: 32, height: 32)
                            .glassEffect(.regular, in: Circle())
                    }
                }
                if let error {
                    Text(error)
                        .font(.caption)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .glassEffect(.regular, in: Capsule())
                }
            }
            .tournamentPage(page, phone: 12)
            .padding(.top, 4)
        }
        .overlay(alignment: .bottomTrailing) {
            Button {
                if model.location.coordinate == nil { model.location.request() }
                recenter += 1
            } label: {
                Image(systemName: "location.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 50, height: 50)
                    .glassEffect(.regular.interactive(), in: Circle())
            }
            .accessibilityLabel("Moje poloha")
            .padding(16)
            .padding(.bottom, selected == nil ? 0 : 150)
        }
        .overlay(alignment: .bottom) {
            if let t = selected {
                Button { open = t } label: {
                    TournamentRow(tournament: model.current(t))
                        .padding(.trailing, 20)
                        .background(TournamentStyle.cell, in: RoundedRectangle(cornerRadius: TournamentStyle.radius, style: .continuous))
                        .overlay(alignment: .topTrailing) {
                            Button("Zavřít", systemImage: "xmark.circle.fill") { selected = nil }
                                .labelStyle(.iconOnly)
                                .foregroundStyle(.secondary)
                                .padding(8)
                        }
                }
                .buttonStyle(.plain)
                .padding(12)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .navigationDestination(item: $open) { t in TournamentDetailView(id: t.id, preview: t) }
        .task(id: TaskKey(box: box, filter: mapFilter, here: model.location.coordinate)) {
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            await load()
        }
        .animation(.snappy, value: selected?.id)
    }

    private struct TaskKey: Equatable {
        var box: TournamentBox?
        var filter: TournamentFilter
        var here: TournamentCoordinate?
    }

    /// Filtry seznamu bez textu hledání; okruh platí jen se známou polohou.
    private var mapFilter: TournamentFilter {
        var f = model.filter
        f.text = ""
        if let here = model.location.coordinate, f.radius != nil {
            f.near = here
        } else {
            f.radius = nil
        }
        return f
    }

    private var legend: some View {
        HStack(spacing: 10) {
            ForEach([TournamentDartType.steel, .soft, .both], id: \.self) { t in
                HStack(spacing: 4) {
                    Circle().fill(t.color).frame(width: 9, height: 9)
                    Text(t == .both ? "Oba" : t.title).font(.caption2.weight(.semibold))
                }
            }
            if withoutLocation > 0 {
                Text("+\(withoutLocation) dalších, přibliž mapu").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .glassEffect(.regular, in: Capsule())
        .accessibilityElement(children: .combine)
    }

    private func load() async {
        guard let api = model.api, let box else { return }
        loading = true
        defer { loading = false }
        do {
            let page = try await api.map(box: box, filter: mapFilter)
            items = page.items
            withoutLocation = page.withoutLocation
            error = nil
        } catch is CancellationError {
        } catch {
            if (error as? URLError)?.code == .cancelled { return }
            self.error = error.localizedDescription
        }
    }
}

/// MKMapView s nativním shlukováním pinů.
struct TournamentMKMap: UIViewRepresentable {
    var items: [Tournament]
    var center: TournamentCoordinate?
    var radiusKm: Int?
    var recenter: Int
    var onRegion: (TournamentBox) -> Void
    var onSelect: (Tournament?) -> Void

    final class Pin: NSObject, MKAnnotation {
        let tournament: Tournament
        let coordinate: CLLocationCoordinate2D
        var title: String? { tournament.title }
        var subtitle: String? { [tournament.start.map(HubFormat.shortDay), tournament.city].compactMap { $0 }.joined(separator: " · ") }
        init(_ t: Tournament, _ c: CLLocationCoordinate2D) { tournament = t; coordinate = c }
    }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.showsUserLocation = true
        map.pointOfInterestFilter = .excludingAll
        map.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "pin")
        map.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: MKMapViewDefaultClusterAnnotationViewReuseIdentifier)
        // Výchozí výřez: Česko a Slovensko.
        map.setRegion(MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 49.4, longitude: 17.0),
                                         span: MKCoordinateSpan(latitudeDelta: 4.2, longitudeDelta: 9.5)), animated: false)
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        context.coordinator.parent = self
        let c = context.coordinator
        // Piny: přidat nové, odebrat zmizelé, zbytek nechat (shluky se nepřestavují zbytečně).
        let existing = map.annotations.compactMap { $0 as? Pin }
        let wanted = Dictionary(items.compactMap { t in t.coordinate.map { (t.id, (t, $0)) } }, uniquingKeysWith: { a, _ in a })
        let stale = existing.filter { wanted[$0.tournament.id] == nil || $0.tournament != wanted[$0.tournament.id]!.0 }
        map.removeAnnotations(stale)
        let kept = Set(existing.filter { !stale.contains($0) }.map(\.tournament.id))
        map.addAnnotations(wanted.values.filter { !kept.contains($0.0.id) }.map {
            Pin($0.0, CLLocationCoordinate2D(latitude: $0.1.lat, longitude: $0.1.lng))
        })

        // Okruh kolem mě.
        map.removeOverlays(map.overlays)
        if let center, let radiusKm {
            let point = CLLocationCoordinate2D(latitude: center.lat, longitude: center.lng)
            map.addOverlay(MKCircle(center: point, radius: CLLocationDistance(radiusKm * 1000)))
        }
        if c.lastRadius != radiusKm || c.lastRecenter != recenter, let center {
            c.lastRadius = radiusKm
            c.lastRecenter = recenter
            let point = CLLocationCoordinate2D(latitude: center.lat, longitude: center.lng)
            let meters = CLLocationDistance((radiusKm ?? 150) * 2200)
            map.setRegion(MKCoordinateRegion(center: point, latitudinalMeters: meters, longitudinalMeters: meters), animated: true)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var parent: TournamentMKMap
        var lastRadius: Int?
        var lastRecenter = 0
        init(parent: TournamentMKMap) { self.parent = parent }

        func mapView(_ map: MKMapView, regionDidChangeAnimated animated: Bool) {
            let r = map.region
            let box = TournamentBox(minLat: r.center.latitude - r.span.latitudeDelta / 2, minLng: r.center.longitude - r.span.longitudeDelta / 2,
                                    maxLat: r.center.latitude + r.span.latitudeDelta / 2, maxLng: r.center.longitude + r.span.longitudeDelta / 2)
            parent.onRegion(box)
        }

        func mapView(_ map: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if let cluster = annotation as? MKClusterAnnotation {
                let view = map.dequeueReusableAnnotationView(withIdentifier: MKMapViewDefaultClusterAnnotationViewReuseIdentifier, for: cluster) as! MKMarkerAnnotationView
                let types = Set(cluster.memberAnnotations.compactMap { ($0 as? Pin)?.tournament.dartType })
                view.markerTintColor = UIColor(types.count == 1 ? types.first!.color : TournamentDartType.both.color)
                view.glyphText = "\(cluster.memberAnnotations.count)"
                view.displayPriority = .required
                return view
            }
            guard let pin = annotation as? Pin else { return nil }
            let view = map.dequeueReusableAnnotationView(withIdentifier: "pin", for: pin) as! MKMarkerAnnotationView
            view.clusteringIdentifier = "tournament"
            view.markerTintColor = UIColor(pin.tournament.dartType.color)
            view.glyphImage = UIImage(systemName: "target")
            view.alpha = pin.tournament.isCancelled ? 0.5 : 1
            view.displayPriority = .defaultHigh
            view.canShowCallout = false
            return view
        }

        func mapView(_ map: MKMapView, didSelect annotation: MKAnnotation) {
            if let cluster = annotation as? MKClusterAnnotation {
                map.showAnnotations(cluster.memberAnnotations, animated: true)
                map.deselectAnnotation(cluster, animated: false)
            } else if let pin = annotation as? Pin {
                parent.onSelect(pin.tournament)
            }
        }

        func mapView(_ map: MKMapView, didDeselect annotation: MKAnnotation) {
            if annotation is Pin { parent.onSelect(nil) }
        }

        func mapView(_ map: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            let r = MKCircleRenderer(overlay: overlay)
            r.fillColor = UIColor(Theme.accent).withAlphaComponent(0.08)
            r.strokeColor = UIColor(Theme.accent).withAlphaComponent(0.6)
            r.lineWidth = 1.5
            return r
        }
    }
}
