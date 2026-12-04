import SwiftUI
import simd

/// Oprava hodu přímo na fotce terče. Křížek uprostřed stojí a hráč pod ním posouvá fotku, dokud nemíří
/// na hrot šipky. U křížku je pole, které z toho vyjde. Když pole nesedí ani pak, vybere ho na kresleném terči.
struct DartPhotoSheet: View {
    var title: String
    var shot: DartShot
    /// Hrot, který za hod platí teď (deska). Nil = šipka se teprve přidává a fotka ukáže celý terč.
    var start: SIMD2<Double>?
    /// Pole, které je za hod zapsané.
    var current: Dart?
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
        title: String, shot: DartShot, start: SIMD2<Double>? = nil, current: Dart? = nil,
        onTip: @escaping (SIMD2<Double>, Dart) -> Void, onField: @escaping (Dart, SIMD2<Double>?) -> Void, onCancel: @escaping () -> Void
    ) {
        self.title = title
        self.shot = shot
        self.start = start
        self.current = current
        self.onTip = onTip
        self.onField = onField
        self.onCancel = onCancel
        _aim = State(initialValue: start.map(DartShot.unit) ?? SIMD2(0.5, 0.5))
        _zoom = State(initialValue: start == nil ? 1 : 3.5)
    }

    var body: some View {
        let mapper = DartShot.mapper(learned: shot.learned)
        let aimed = mapper?.dart(at: NormPoint(x: aim.x, y: aim.y)) ?? .miss
        return VStack(spacing: 14) {
            header(aimed)
            if manual {
                manualBoard
            } else {
                photo(mapper: mapper, aimed: aimed)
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
            if picture == nil { picture = DartShot.picture(shot.image) }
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
    private func photo(mapper: BoardMapper?, aimed: Dart) -> some View {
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
        Text("Posuň fotku, ať křížek míří přesně na hrot šipky. Klepnutím na místo skočíš, dvěma prsty přiblížíš.")
            .font(AppFont.caption(13))
            .foregroundStyle(.white.opacity(0.6))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        Button {
            onTip(DartShot.board(unit: aim), aimed)
        } label: {
            Text(start == nil ? "Přidat \(Self.name(aimed))" : "Uložit \(Self.name(aimed))")
                .font(AppFont.body(17, weight: .bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.glassProminent)
        .tint(Theme.brand)
        .foregroundStyle(.black)
        .disabled(!moved)
        HStack(spacing: 10) {
            Button("Pole nesedí") { manual = true }
                .accessibilityHint("Vybereš pole na kresleném terči.")
            Button("Mimo terč") { onField(.miss, nil) }
        }
        .buttonStyle(.glass)
    }

    @ViewBuilder
    private var manualBoard: some View {
        Text(moved
             ? "Hrot je označený. Klepni na pole, do kterého patří, mapa se podle toho doladí."
             : "Klepni na pole, kam šipka opravdu dopadla.")
            .font(AppFont.caption(13))
            .foregroundStyle(.white.opacity(0.6))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        TouchDartboard(marks: current.map { [$0] } ?? [], interactive: true) { dart in
            onField(dart, tip)
        }
        .frame(maxWidth: 420)
        HStack(spacing: 10) {
            Button("Zpět na fotku") { manual = false }
            Button("Mimo terč") { onField(.miss, nil) }
        }
        .buttonStyle(.glass)
    }

    /// Hrot na desce, když ho hráč na fotce označil sám.
    private var tip: SIMD2<Double>? { moved ? DartShot.board(unit: aim) : nil }

    private static func name(_ dart: Dart) -> String { dart.segment == 0 ? "Mimo" : dart.label }
}

/// Fotka terče s křížkem uprostřed. Tažením se fotka pod křížkem posouvá, klepnutím místo skočí pod křížek,
/// dvěma prsty nebo tlačítky se přibližuje. Dráty se kreslí podle mapy: kde nesedí na drátech terče, nesedí mapa.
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
            .overlay(alignment: .topTrailing) { zoomButtons.padding(10) }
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

    private var zoomButtons: some View {
        VStack(spacing: 6) {
            zoomButton("plus.magnifyingglass", "Přiblížit", enabled: zoom < Self.zoomRange.upperBound - 0.01) { setZoom(zoom * 1.6) }
            zoomButton("minus.magnifyingglass", "Oddálit", enabled: zoom > Self.zoomRange.lowerBound + 0.01) { setZoom(zoom / 1.6) }
        }
    }

    private func zoomButton(_ symbol: String, _ name: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 40, height: 40)
        }
        .buttonStyle(.glass)
        .disabled(!enabled)
        .accessibilityLabel(name)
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
