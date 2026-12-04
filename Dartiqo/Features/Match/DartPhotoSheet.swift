import SwiftUI
import simd

/// Oprava hodu. Nahoře předvolby: pole nejblíž místu dopadu, jedno klepnutí hod přepíše. Pod nimi fotka terče:
/// křížek uprostřed stojí a hráč pod ním posouvá fotku, dokud nemíří na hrot šipky. U křížku je pole, které
/// z toho vyjde. Když pole nesedí ani pak, nebo k hodu fotka není, vybere ho na kresleném terči.
struct DartPhotoSheet: View {
    var title: String
    /// Fotka terče se šipkou. Nil = k hodu žádná není a pole se vybírá rovnou na kresleném terči.
    var shot: DartShot?
    /// Hrot, který za hod platí teď (deska). Nil = hrot známý není a fotka ukáže celý terč.
    var start: SIMD2<Double>?
    /// Pole, které je za hod zapsané. Nil = šipka se teprve přidává.
    var current: Dart?
    /// Pole, na která se hod nejspíš opraví, nejbližší první (`BoardGeometry.likelyFixes`).
    var presets: [Dart] = []
    /// Hráč označil hrot: bod na desce a pole, které k němu dala mapa.
    var onTip: (SIMD2<Double>, Dart) -> Void
    /// Hráč vybral pole sám. Bod je hrot na desce, když ho předtím na fotce označil.
    var onField: (Dart, SIMD2<Double>?) -> Void
    var onCancel: () -> Void

    /// Bod fotky pod křížkem (0…1).
    @State private var aim: SIMD2<Double>
    @State private var zoom: Double
    /// Hráč fotkou pohnul: křížek je tam, kam ho dal on, ne kamera.
    @State private var moved = false
    @State private var manual = false
    @State private var picture: CGImage?

    private static let canvas = Color(red: 0.055, green: 0.10, blue: 0.08)

    init(
        title: String, shot: DartShot?, start: SIMD2<Double>? = nil, current: Dart? = nil, presets: [Dart] = [],
        onTip: @escaping (SIMD2<Double>, Dart) -> Void, onField: @escaping (Dart, SIMD2<Double>?) -> Void, onCancel: @escaping () -> Void
    ) {
        self.title = title
        self.shot = shot
        self.start = start
        self.current = current
        self.presets = presets
        self.onTip = onTip
        self.onField = onField
        self.onCancel = onCancel
        _aim = State(initialValue: start.map(DartShot.unit) ?? SIMD2(0.5, 0.5))
        _zoom = State(initialValue: start == nil ? 1 : 3.5)
        _manual = State(initialValue: shot == nil)
    }

    /// Opravuje se zapsaný hod: nahoře jsou předvolby a mezi nimi i „mimo", pokud hod mimo není.
    private var offersMiss: Bool { current != nil && current != .miss }
    private var showsPresets: Bool { current != nil && (!presets.isEmpty || offersMiss) }

    var body: some View {
        let mapper = shot.flatMap { DartShot.mapper(learned: $0.learned) }
        let aimed = mapper?.dart(at: NormPoint(x: aim.x, y: aim.y)) ?? .miss
        return VStack(spacing: 14) {
            header(aimed)
            if showsPresets {
                DartFixChips(presets: presets, offersMiss: offersMiss) { onField($0, tip) }
            }
            if manual {
                manualBoard
            } else if let shot {
                photo(shot, mapper: mapper, aimed: aimed)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Self.canvas.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationCornerRadius(28)
        .presentationBackground(Self.canvas)
        // Tažení patří fotce, ne zavírání okna.
        .interactiveDismissDisabled()
        .sensoryFeedback(.selection, trigger: aimed.label)
        .onAppear {
            if picture == nil, let shot { picture = DartShot.picture(shot.image) }
        }
    }

    private func header(_ aimed: Dart) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(current.map { "\(title) · zapsáno \(Self.name($0))" } ?? title)
                    .textCase(.uppercase)
                    .font(AppFont.caption(11, weight: .heavy))
                    .tracking(1.0)
                    .foregroundStyle(.white.opacity(0.5))
                Text(manual ? "Vyber pole" : Self.name(aimed))
                    .font(AppFont.display(28, weight: .bold))
                    .foregroundStyle(!manual && moved ? Theme.brand : .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .contentTransition(.numericText())
            }
            Spacer(minLength: 8)
            Button(action: onCancel) {
                Image(systemName: "xmark")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: Circle())
            .accessibilityLabel("Zrušit")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    @ViewBuilder
    private func photo(_ shot: DartShot, mapper: BoardMapper?, aimed: Dart) -> some View {
        if let picture {
            DartPhotoPicker(
                picture: picture,
                mapper: mapper,
                found: shot.found.map { DartShot.unit($0.board) },
                label: Self.name(aimed),
                aim: $aim,
                zoom: $zoom,
                onMove: { moved = true }
            )
        } else {
            RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.black).aspectRatio(1, contentMode: .fit)
        }
        Text(showsPresets
             ? "Nebo posuň fotku, ať křížek míří přesně na hrot šipky. Klepnutím na místo skočíš, dvěma prsty přiblížíš."
             : "Posuň fotku, ať křížek míří přesně na hrot šipky. Klepnutím na místo skočíš, dvěma prsty přiblížíš.")
            .font(AppFont.caption(13))
            .foregroundStyle(.white.opacity(0.6))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        Button {
            onTip(DartShot.board(unit: aim), aimed)
        } label: {
            Text(current == nil ? "Přidat \(Self.name(aimed))" : "Uložit \(Self.name(aimed))")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
        .tint(Theme.brand)
        .foregroundStyle(.black)
        .disabled(!moved)
        // Spodní lišta jako na iOS: vlevo jiný způsob výběru, vpravo přiblížení fotky.
        HStack(spacing: 10) {
            toolButton("Na terči", systemImage: "target") { manual = true }
                .accessibilityLabel("Vybrat pole na terči")
                .accessibilityHint("Vybereš pole na kresleném terči.")
            // Při opravě je „mimo" mezi předvolbami nahoře.
            if current == nil {
                toolButton("Mimo", systemImage: "xmark.circle") { onField(.miss, nil) }
                    .accessibilityLabel("Mimo terč")
            }
            Spacer(minLength: 0)
            PhotoZoomControl(zoom: $zoom)
        }
    }

    /// Tlačítko spodní lišty: ikona s popisem ve skle, jako v systémových lištách.
    private func toolButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.body.weight(.semibold))
                .labelStyle(.titleAndIcon)
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: Capsule())
    }

    @ViewBuilder
    private var manualBoard: some View {
        Text(moved
             ? "Hrot je označený. Klepni na pole, do kterého patří, mapa se podle toho doladí."
             : showsPresets
                ? "Nebo klepni na pole, kam šipka opravdu dopadla. Podržením si místo přiblížíš."
                : "Klepni na pole, kam šipka opravdu dopadla. Podržením si místo přiblížíš.")
            .font(AppFont.caption(13))
            .foregroundStyle(.white.opacity(0.6))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        // Nejpravděpodobnější pole je na terči rozsvícené, zapsaný hod má značku.
        TouchDartboard(marks: current.map { [$0] } ?? [], interactive: true, showMarkNumbers: false, suggestion: presets.first) { dart in
            onField(dart, tip)
        }
        .frame(maxWidth: 420)
        HStack(spacing: 10) {
            if shot != nil {
                toolButton("Fotka", systemImage: "photo") { manual = false }
                    .accessibilityLabel("Zpět na fotku")
            }
            if current == nil {
                toolButton("Mimo", systemImage: "xmark.circle") { onField(.miss, nil) }
                    .accessibilityLabel("Mimo terč")
            }
            Spacer(minLength: 0)
        }
    }

    /// Hrot na desce, když ho hráč na fotce označil sám.
    private var tip: SIMD2<Double>? { moved ? DartShot.board(unit: aim) : nil }

    private static func name(_ dart: Dart) -> String { dart.segment == 0 ? "Mimo" : dart.label }
}

/// Předvolby opravy: pole nejblíž místu dopadu a „mimo". Jedno klepnutí hod přepíše. První pole je
/// nejpravděpodobnější, proto je zvýrazněné.
struct DartFixChips: View {
    var presets: [Dart]
    /// Nabídne i „Mimo". Nedává smysl, když je hod mimo už zapsaný nebo ho jde zadat jinde.
    var offersMiss: Bool
    var onPick: (Dart) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Nejspíš to bylo")
                .textCase(.uppercase)
                .font(AppFont.caption(11, weight: .heavy))
                .tracking(1.0)
                .foregroundStyle(.white.opacity(0.5))
                .padding(.leading, 4)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 8) {
                ForEach(Array(presets.enumerated()), id: \.offset) { index, dart in
                    chip(dart, lead: index == 0)
                }
                if offersMiss { chip(.miss, lead: false) }
            }
        }
    }

    private func chip(_ dart: Dart, lead: Bool) -> some View {
        let miss = dart.segment == 0
        return Button { onPick(dart) } label: {
            VStack(spacing: 1) {
                Text(miss ? "Mimo" : dart.label)
                    .font(AppFont.display(20, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("\(dart.score)")
                    .font(AppFont.caption(11, weight: .semibold))
                    .monospacedDigit()
                    .opacity(0.6)
            }
            .foregroundStyle(lead ? .black : .white)
            .frame(maxWidth: .infinity, minHeight: 54)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .glassEffect(
            lead ? .regular.tint(Theme.brand).interactive() : .regular.interactive(),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .accessibilityLabel(miss ? "Opravit na mimo terč" : "Opravit na \(dart.label)")
        .accessibilityHint(lead ? "Nejpravděpodobnější pole" : "")
    }
}

/// Fotka terče s křížkem uprostřed. Tažením se fotka pod křížkem posouvá, klepnutím místo skočí pod křížek,
/// dvěma prsty se přibližuje (tlačítka jsou ve spodní liště okna, `PhotoZoomControl`). Dráty se kreslí podle mapy: kde nesedí na drátech terče, nesedí mapa.
struct DartPhotoPicker: View {
    var picture: CGImage
    var mapper: BoardMapper?
    /// Kde hrot určila kamera (fotka 0…1).
    var found: SIMD2<Double>?
    /// Pole pod křížkem.
    var label: String
    @Binding var aim: SIMD2<Double>
    @Binding var zoom: Double
    var onMove: () -> Void

    @State private var dragStart: SIMD2<Double>?
    @State private var zoomStart: Double?
    /// Během tohoto tažení se i přibližovalo: jeho konec není klepnutí.
    @State private var pinched = false

    static let zoomRange = 1.0...10.0
    /// Tažení kratší než tolik bodů je klepnutí.
    private static let tapTravel = 4.0

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            ZStack {
                Canvas { context, size in draw(&context, size: size) }
                Text(label)
                    .font(AppFont.body(14, weight: .bold))
                    .monospacedDigit()
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.65), in: Capsule())
                    .foregroundStyle(.white)
                    .offset(y: -46)
                    .allowsHitTesting(false)
            }
            .frame(width: side, height: side)
            .contentShape(Rectangle())
            .gesture(pan(side: side).simultaneously(with: pinch))
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Fotka terče se šipkou")
        .accessibilityValue("Křížek míří na \(label)")
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize) {
        let span = size.width * zoom
        func place(_ unit: SIMD2<Double>) -> CGPoint {
            CGPoint(x: (unit.x - aim.x) * span + size.width / 2, y: (unit.y - aim.y) * span + size.height / 2)
        }
        func place(_ point: NormPoint) -> CGPoint { place(SIMD2(point.x, point.y)) }
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black))
        context.draw(Image(decorative: picture, scale: 1), in: CGRect(origin: place(SIMD2<Double>.zero), size: CGSize(width: span, height: span)))

        if let mapper {
            let wire = GraphicsContext.Shading.color(.white.opacity(0.45))
            let rings = [1, BoardGeometry.doubleInner, BoardGeometry.tripleOuter, BoardGeometry.tripleInner, BoardGeometry.outerBull, BoardGeometry.innerBull]
            for radius in rings {
                var path = Path()
                path.addLines(mapper.circle(radius: radius, samples: 120).map { place($0) })
                path.closeSubpath()
                context.stroke(path, with: wire, lineWidth: 1)
            }
            for index in 0..<20 {
                guard let line = mapper.wire(at: index) else { continue }
                var path = Path()
                path.move(to: place(line.inner))
                path.addLine(to: place(line.outer))
                context.stroke(path, with: wire, lineWidth: 1)
            }
        }

        // Kde hrot určila kamera.
        if let found {
            let point = place(found)
            let ring = Path(ellipseIn: CGRect(x: point.x - 8, y: point.y - 8, width: 16, height: 16))
            context.stroke(ring, with: .color(.black.opacity(0.7)), lineWidth: 4)
            context.stroke(ring, with: .color(.orange), lineWidth: 2)
        }

        // Křížek: střed zůstává volný, ať je hrot pod ním vidět.
        let middle = CGPoint(x: size.width / 2, y: size.height / 2)
        var ticks = Path()
        for (dx, dy) in [(1.0, 0.0), (-1.0, 0.0), (0.0, 1.0), (0.0, -1.0)] {
            ticks.move(to: CGPoint(x: middle.x + dx * 7, y: middle.y + dy * 7))
            ticks.addLine(to: CGPoint(x: middle.x + dx * 26, y: middle.y + dy * 26))
        }
        context.stroke(ticks, with: .color(.black.opacity(0.75)), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
        context.stroke(ticks, with: .color(.white), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        let dot = Path(ellipseIn: CGRect(x: middle.x - 2, y: middle.y - 2, width: 4, height: 4))
        context.stroke(dot, with: .color(.black.opacity(0.8)), lineWidth: 2)
        context.fill(dot, with: .color(Theme.brand))
    }

    private func setZoom(_ next: Double) {
        zoom = min(max(next, Self.zoomRange.lowerBound), Self.zoomRange.upperBound)
    }

    private func pan(side: Double) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                if dragStart == nil {
                    dragStart = aim
                    pinched = false
                }
                guard let start = dragStart else { return }
                let travel = SIMD2(Double(value.translation.width), Double(value.translation.height))
                guard simd_length(travel) > Self.tapTravel else { return }
                aim = Self.inside(start - travel / (side * zoom))
                onMove()
            }
            .onEnded { value in
                defer { dragStart = nil }
                guard let start = dragStart, !pinched,
                      hypot(value.translation.width, value.translation.height) <= Self.tapTravel else { return }
                // Klepnutí: místo pod prstem skočí pod křížek. Z celého terče se rovnou přiblíží.
                let offset = SIMD2(Double(value.startLocation.x) - side / 2, Double(value.startLocation.y) - side / 2) / (side * zoom)
                aim = Self.inside(start + offset)
                if zoom < 2.5 { zoom = 3.5 }
                onMove()
            }
    }

    private var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                if zoomStart == nil { zoomStart = zoom }
                pinched = true
                setZoom((zoomStart ?? zoom) * value.magnification)
            }
            .onEnded { _ in zoomStart = nil }
    }

    /// Křížek nesmí mimo fotku.
    static func inside(_ unit: SIMD2<Double>) -> SIMD2<Double> {
        simd_clamp(unit, SIMD2(repeating: 0), SIMD2(repeating: 1))
    }
}

/// Přiblížení fotky ve spodní liště okna opravy: oddálit a přiblížit v jedné skleněné kapsli.
struct PhotoZoomControl: View {
    @Binding var zoom: Double

    var body: some View {
        HStack(spacing: 0) {
            step("minus.magnifyingglass", "Oddálit", enabled: zoom > DartPhotoPicker.zoomRange.lowerBound + 0.01) { set(zoom / 1.6) }
            step("plus.magnifyingglass", "Přiblížit", enabled: zoom < DartPhotoPicker.zoomRange.upperBound - 0.01) { set(zoom * 1.6) }
        }
        .padding(.horizontal, 4)
        .frame(minHeight: 48)
        .glassEffect(.regular, in: Capsule())
    }

    private func step(_ symbol: String, _ label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(enabled ? Color.white : Color.white.opacity(0.3))
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private func set(_ next: Double) {
        withAnimation(.snappy(duration: 0.2)) {
            zoom = min(max(next, DartPhotoPicker.zoomRange.lowerBound), DartPhotoPicker.zoomRange.upperBound)
        }
    }
}
