import SwiftUI
import simd

/// Hod zapsaný kamerou nebo tlačítky pod ní v rozehraném kole.
struct CameraHit {
    var dart: Dart
    /// Kde kamera hod viděla (obraz kamery 0…1). Jen u hrotu, kterým si je síť jistá: podle něj se učí mapa.
    var point: SIMD2<Double>?
    /// Hráč hod opravil nebo ho přidal sám.
    var corrected = false
    /// Hrot na desce, který za hod platí: z kamery, nebo označený hráčem.
    var tip: SIMD2<Double>?
    /// Snímky hodu. S nimi jde hod opravit přímo na fotce.
    var shot: DartShot?
}

/// Značka zapsaného hodu v obrazu kamery.
struct CameraMark: Equatable {
    /// Kolikátý hod v kole to je.
    var index: Int
    /// Hrot na desce.
    var board: SIMD2<Double>
    var label: String
}

/// Živá kamera v zápase. Uloženou mapu terče přepočítá na velikost tohoto náhledu a novou šipku zapíše, jakmile chvíli drží na místě.
struct CameraScoreView: View {
    var calibration: BoardCalibration?
    var labels: [String]
    var dartCount: Int
    /// Hody tohoto kola, které mají v obrazu kamery značku. Nil = kamera si značky vede sama podle toho,
    /// co zapsala (trénink, kde se hody z kamery neopravují).
    var marks: [CameraMark]? = nil
    var onDart: (CameraHit) -> Bool
    /// Klepnutí na hod z kamery otevře opravu.
    var onCorrect: ((Int) -> Void)? = nil

    @EnvironmentObject private var store: AppStore
    @StateObject private var camera = CameraSession()
    @State private var watch = DartWatch()
    /// Mapa dorovnaná podle živého obrazu, když se telefon trochu pohne.
    @State private var liveCamera: [Double]?
    /// Přiblížení nastavené v zápase. Nil = podle kalibrace.
    @State private var zoom: Double?
    /// Posledních pár snímků: 2 = mapa dorovnaná podle drátů a bullu, 1 = jen hrubě z barev, 0 = terč nenalezen.
    @State private var mapHistory: [Int] = []
    @State private var calibrating = false
    /// Jak se našel hrot poslední zapsané šipky.
    @State private var lastPick: DartFusion.Pick?
    /// Barevný obraz prázdného terče pro síť. Bere se ze stejného snímku jako prázdný terč ve `watch`.
    @State private var board = BoardReference()
    /// Hráč přidává šipku, kterou kamera nezaznamenala: čeká se na nejbližší snímek.
    @State private var wantsShot = false
    /// Snímek, na kterém hráč označuje hrot přidávané šipky. Dokud je otevřený, hlídání terče stojí.
    @State private var adding: DartShot?

    private var usable: BoardCalibration? {
        guard let calibration, calibration.isCalibrated, calibration.isCameraMapped else { return nil }
        return calibration
    }

    var body: some View {
        Group {
            if let usable, !calibrating {
                live(calibration: usable)
            } else {
                missing
            }
        }
        .sheet(isPresented: $calibrating) {
            NavigationStack { BoardCalibrationView() }
        }
        .sheet(item: $adding) { shot in
            DartPhotoSheet(
                title: "Přidat šipku",
                shot: shot,
                onTip: { tip, dart in add(dart, at: tip, chosen: false, shot: shot) },
                onField: { dart, tip in add(dart, at: tip, chosen: true, shot: shot) },
                onCancel: { adding = nil }
            )
        }
        .onChange(of: calibrating) { _, open in
            if open { camera.stop() }
        }
        .onChange(of: dartCount) { old, new in
            guard new < old else { return }
            let extra = watch.known.count - new
            if extra > 0 { watch.undo(steps: extra) }
        }
        .onChange(of: watch.phaseIsSettling) { _, settling in
            camera.holdExposure(!settling)
        }
    }

    private func live(calibration: BoardCalibration) -> some View {
        GeometryReader { proxy in
            let fitted = current(calibration).fitted(previewWidth: proxy.size.width, previewHeight: proxy.size.height)
            let frame = VisionFrame(
                bufferWidth: calibration.cameraAspect ?? 1, bufferHeight: 1,
                previewWidth: proxy.size.width, previewHeight: proxy.size.height
            )
            let spots = spots(calibration, fitted: fitted, frame: frame)
            ZStack(alignment: .bottom) {
                CameraPreview(
                    session: camera.session,
                    device: camera.device,
                    onLayout: { camera.notePreviewSize($0) },
                    onCaptureAngle: { camera.setCaptureRotation($0) }
                )
                // Dráty a čísla polí podle mapy: musí ležet přesně na drátech a nápisech terče, jinak mapa nesedí.
                BoardFitCanvas(
                    calibration: fitted, readiness: .aligned, marks: spots.map { ($0.point, $0.label) },
                    showsTwenty: false, showsWires: true
                )
                // Klepnutí na značku hodu otevře jeho opravu, stejně jako štítek dole.
                if let onCorrect {
                    ForEach(spots, id: \.index) { spot in
                        Button { onCorrect(spot.index) } label: {
                            Color.clear.frame(width: 44, height: 44).contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .position(x: spot.point.x * proxy.size.width, y: spot.point.y * proxy.size.height)
                        .accessibilityLabel("\(spot.index + 1). šipka \(spot.label)")
                        .accessibilityHint("Opravit na fotce")
                    }
                }
                zoomControls(calibration)
                    .padding(12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                VStack(alignment: .leading, spacing: 6) {
                    mapBadge
                    if DartTipModel.shared.isAvailable { tipBadge }
                }
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                VStack(spacing: 10) {
                    Text(watch.status)
                        .font(AppFont.caption(13, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.black.opacity(0.55), in: Capsule())
                    if !labels.isEmpty {
                        CameraHitChips(labels: labels, onCorrect: onCorrect)
                        if onCorrect != nil {
                            Text("Nesedí? Klepni na hod a oprav ho.")
                                .font(AppFont.caption(11, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.85))
                                .shadow(color: .black.opacity(0.8), radius: 2)
                        }
                    }
                    HStack(spacing: 10) {
                        Button("Mimo") {
                            // Šipka mimo může trčet v okraji terče: po zápisu se bere nový prázdný terč i s ní.
                            if onDart(CameraHit(dart: .miss)) { watch.rebase() }
                        }
                        .buttonStyle(.glass)
                        .disabled(dartCount >= 3)
                        if DartTipModel.shared.isAvailable {
                            Button { requestShot() } label: { Label("Přidat šipku", systemImage: "plus") }
                                .buttonStyle(.glass)
                                .disabled(dartCount >= 3 || wantsShot)
                                .accessibilityHint("Když kamera šipku nezapsala, označíš ji na fotce.")
                        }
                    }
                }
                .padding(.bottom, 12)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .task {
            camera.noteMode(.score)
            camera.setScoringWindow(nil)
            camera.setBoardAnchor(current(calibration).camera, zoom: current(calibration).zoom ?? 1)
            camera.onPacket = { packet in consume(packet, calibration: calibration) }
            await camera.prepare()
            camera.setZoom(current(calibration).zoom ?? 1)
        }
        .onDisappear {
            camera.stop()
            persist(calibration)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Kamera, \(watch.status)")
    }

    /// Značky hodů v náhledu (0…1): hrot z desky přes živou mapu, s polem, které je za hod zapsané.
    private func spots(_ calibration: BoardCalibration, fitted: BoardCalibration, frame: VisionFrame) -> [(index: Int, point: NormPoint, label: String)] {
        guard let map = current(calibration).camera else { return [] }
        func preview(_ board: SIMD2<Double>) -> NormPoint? {
            PlaneFit.project(map, board).map { frame.previewPoint(NormPoint(x: $0.x, y: $0.y)) }
        }
        if let marks {
            return marks.compactMap { mark in preview(mark.board).map { (mark.index, $0, mark.label) } }
        }
        let mapper = BoardMapper(calibration: fitted)
        return watch.known.enumerated().compactMap { index, grid in
            preview(BoardGrid.board(grid)).map { (index, $0, mapper.dart(at: $0).label) }
        }
    }

    private var missing: some View {
        let stale = calibration?.isCalibrated == true
        return VStack(spacing: 14) {
            Image(systemName: "camera.viewfinder").font(.system(size: 36)).foregroundStyle(Theme.brand)
            Text(stale ? "Nastav terč ještě jednou." : "Kamera potřebuje nastavený terč.")
                .font(AppFont.title(20))
                .multilineTextAlignment(.center)
            Text(stale
                 ? "Nová kalibrace si mapu uloží vůči kameře, takže pak sedí i v tomhle okně."
                 : "Sama najde terč podle barev segmentů a podle mapy pak pozná hod.")
                .font(AppFont.body(15))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Nastavit terč") { calibrating = true }
                .buttonStyle(.glassProminent)
                .tint(Theme.brand)
                .foregroundStyle(.black)
        }
        .foregroundStyle(.white)
        .padding(24)
        .frame(maxWidth: .infinity, minHeight: 280)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    /// Snímek z kamery: jas je už narovnaný do mřížky terče podle mapy, kterou kamera právě sleduje.
    /// Že přibyla šipka, pozná rozdíl proti prázdnému terči ve stejné mřížce, takže pohyb kamery ji nerozhodí.
    /// Kde vězí její hrot, řekne síť z obrazu terče před šipkou a po ní. Letka a tělo šipky trčí nad terčem
    /// a z boku leží v obraze jinde než hrot, proto se dopad nikdy nebere podle nich. Jen když síť hrot
    /// nenajde, zbude odhad z tvaru skvrny.
    private func consume(_ packet: VisionPacket, calibration: BoardCalibration) {
        noteMap(packet)
        guard let map = packet.lumaBoard, packet.lumaWidth == BoardGrid.size, packet.lumaHeight == BoardGrid.size else { return }
        follow(map, base: current(calibration))
        // Hráč přidává šipku sám: vezme se k tomu tenhle snímek a hlídání terče stojí, ať ji nezapíše podruhé.
        if wantsShot {
            capture(packet, map: map, calibration: calibration)
            return
        }
        guard adding == nil, dartCount < 3 else { return }
        let live = current(calibration)
        guard let space = live.cameraSpace, BoardMapper(calibration: space).isReady else { return }
        let aspect = live.cameraAspect ?? 0.5625
        // Přiblížení podle skutečného snímku, ne podle tlačítek: kamera ho mění až o chvilku později.
        let found = watch.ingest(
            luma: packet.luma,
            width: packet.lumaWidth,
            height: packet.lumaHeight,
            center: NormPoint(x: 0.5, y: 0.5),
            region: BoardGrid.mask,
            tolerant: true,
            toward: BoardGrid.towardTip(camera: map, aspect: aspect, zoom: packet.zoom, droop: DartDroop.value),
            hiddenTip: BoardGrid.hiddenTip(camera: map, aspect: aspect, zoom: packet.zoom),
            map: map,
            accept: { simd_length(BoardGrid.board($0)) <= BoardGrid.watched }
        )
        let serial = watch.referenceSerial
        let reference = board
        // `watch` si právě vzal nový prázdný terč: ze stejného snímku se narovná barevný obraz pro síť.
        if reference.requested != serial, packet.frame != nil {
            reference.request(serial)
            Task.detached(priority: .userInitiated) {
                if let frame = packet.frame { reference.render(frame, camera: map, serial: serial) }
            }
        }
        guard let grid = found else { return }
        let shape = BoardGrid.board(grid)
        let zoom = packet.zoom
        guard packet.frame != nil, DartTipModel.shared.isAvailable, reference.requested == serial else {
            record(DartFusion.Pick(board: shape, source: .shape, confidence: 0), waiting: grid, map: map, calibration: calibration, zoom: zoom, shot: nil)
            return
        }
        let cells = Double(BoardGrid.size)
        let blob = watch.latchedMembers.map { cell in
            BoardGrid.board(NormPoint(x: (Double(cell % BoardGrid.size) + 0.5) / cells, y: (Double(cell / BoardGrid.size) + 0.5) / cells))
        }
        // Síť počítá mimo hlavní vlákno. Šipka mezitím čeká zamčená v `watch`, další snímky ji nezapíšou znovu.
        Task.detached(priority: .userInitiated) {
            // Narovnaný terč se šipkou: v něm síť hledá hrot a na něm pak hráč může hod opravit.
            let image = packet.frame.flatMap { BoardImage.pixelBuffer(from: $0, camera: map) }
            let before = reference.image(for: serial)
            var candidates: [TipCandidate] = []
            if let image, let before {
                candidates = DartTipModel.shared.tips(inBoardImage: image, reference: before) ?? []
            }
            let pick = DartFusion.pick(shape: shape, blob: blob, candidates: candidates)
            let shot = image.map { DartShot(image: $0, reference: before, camera: map, found: pick, zoom: zoom) }
            await MainActor.run {
                record(pick, waiting: grid, map: map, calibration: calibration, zoom: zoom, shot: shot)
            }
        }
    }

    /// Zapíše šipku s hrotem `pick`. `waiting` je šipka, která v `watch` čekala, když se hrot začal hledat.
    private func record(
        _ pick: DartFusion.Pick, waiting grid: NormPoint, map: [Double], calibration: BoardCalibration, zoom: Double, shot: DartShot?
    ) {
        // Hráč mezitím hod vrátil nebo se terč bral znovu: tahle šipka už nečeká.
        guard watch.latched == grid else { return }
        let live = current(calibration)
        guard dartCount < 3, let space = live.cameraSpace, let seen = PlaneFit.project(map, pick.board) else {
            watch.reject()
            return
        }
        // Bod v obrazu kamery podle stejné mapy, podle které je mřížka. Mapper k němu přidá naučenou korekci.
        let dart = BoardMapper(calibration: space).dart(at: NormPoint(x: seen.x, y: seen.y))
        var shot = shot
        shot?.learned = space.learned
        // Mapa se z oprav učí jen na hrotech, kterými si je síť jistá. Odhad z tvaru bývá vedle o centimetry
        // a oprava takového hodu o mapě nic neříká.
        let hit = CameraHit(dart: dart, point: pick.sure ? SIMD2(seen.x, seen.y) : nil, tip: pick.board, shot: shot)
        guard onDart(hit) else {
            watch.reject()
            return
        }
        let axis = watch.latchedAxis
        let tip = BoardGrid.grid(pick.board)
        watch.confirm(at: tip)
        lastPick = pick
        // Šipka s jistě určeným hrotem ukáže, jak hráčovy šipky v terči visí. Podle toho se určí hrot i tam,
        // kde síť hrot nenajde a zbude jen tvar skvrny.
        if let axis, pick.sure {
            let cell = SIMD2(tip.x, tip.y) * Double(BoardGrid.size)
            if let angle = BoardGrid.droop(fitting: axis, at: cell, camera: map, aspect: live.cameraAspect ?? 0.5625, zoom: zoom) {
                DartDroop.learn(angle)
            }
        }
    }

    // MARK: Šipka, kterou kamera nezaznamenala

    private func requestShot() {
        // Šipka, která právě čeká na zápis, se zapíše sama.
        guard watch.latched == nil, adding == nil else { return }
        wantsShot = true
    }

    /// Narovná aktuální snímek a otevře na něm označení hrotu.
    private func capture(_ packet: VisionPacket, map: [Double], calibration: BoardCalibration) {
        wantsShot = false
        guard let frame = packet.frame else { return }
        let learned = current(calibration).learned
        let reference = board, serial = watch.referenceSerial, zoom = packet.zoom
        Task.detached(priority: .userInitiated) {
            guard let image = BoardImage.pixelBuffer(from: frame, camera: map) else { return }
            let shot = DartShot(image: image, reference: reference.image(for: serial), camera: map, learned: learned, zoom: zoom)
            await MainActor.run { adding = shot }
        }
    }

    /// Zapíše šipku, kterou hráč označil sám. `board` je hrot na fotce, `chosen` říká, že pole vybral ručně.
    private func add(_ dart: Dart, at board: SIMD2<Double>?, chosen: Bool, shot: DartShot) {
        adding = nil
        guard dartCount < 3 else { return }
        // Bez označeného hrotu aspoň střed pole, ať má hod v obraze značku.
        let spot = board ?? BoardGeometry.marker(for: Dart(dart.segment, dart.multiplier)).map { SIMD2($0.x, $0.y) }
        guard onDart(CameraHit(dart: dart, corrected: true, tip: spot, shot: shot)) else { return }
        if let board { store.rememberTip(shot, tip: board, dart: dart, kind: .added, chosen: chosen) }
        // Šipka v terči už je: nový prázdný terč se vezme i s ní.
        if let spot { watch.add(at: BoardGrid.grid(spot)) } else { watch.rebase() }
    }

    private func current(_ calibration: BoardCalibration) -> BoardCalibration {
        var copy = calibration
        if let liveCamera { copy.camera = liveCamera }
        if let zoom { copy.zoom = zoom }
        return copy
    }

    /// Uloží sledovanou mapu a přiblížení do nejnovější kalibrace (ať se nepřepíše, co se mezitím naučilo z oprav).
    private func persist(_ calibration: BoardCalibration) {
        let live = current(calibration)
        guard var latest = store.boardCalibration, latest.calibratedAt == calibration.calibratedAt else { return }
        guard latest.camera != live.camera || latest.zoom != live.zoom else { return }
        latest.camera = live.camera
        latest.zoom = live.zoom
        store.saveBoardCalibration(latest)
    }

    // MARK: Stav mapy

    private func noteMap(_ packet: VisionPacket) {
        let state = packet.detection.map { $0.tracked ? 2 : ($0.homography != nil ? 1 : 0) } ?? (packet.lumaBoard == nil ? 0 : 1)
        mapHistory = Array((mapHistory + [state]).suffix(16))
    }

    /// Jak drží mapa terče: dorovnaná podle drátů a bullu (přesná), jen hrubě, nebo vůbec.
    private var mapBadge: some View {
        let tracked = mapHistory.filter { $0 == 2 }.count
        let rough = mapHistory.filter { $0 == 1 }.count
        let (text, color): (String, Color) = mapHistory.isEmpty ? ("Mapa…", .gray)
            : tracked * 2 >= mapHistory.count ? ("Mapa sedí", .green)
            : rough > 0 || tracked > 0 ? ("Mapa hrubě", .orange)
            : ("Hledám terč", .red)
        return HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text).font(AppFont.caption(12, weight: .bold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.black.opacity(0.55), in: Capsule())
        .accessibilityElement(children: .combine)
    }

    /// Hroty hledá síť. Po zapsané šipce ukáže, jestli její hrot našla síť (a jak jistě), nebo jen tvar skvrny.
    private var tipBadge: some View {
        let (text, color): (String, Color) = switch lastPick {
        case let pick? where pick.sure: ("AI hrot", .green)
        case let pick? where pick.source == .model: ("AI hrot, nejistý", .yellow)
        case .some: ("Hrot z tvaru", .orange)
        case nil: ("AI hroty", .gray)
        }
        return HStack(spacing: 6) {
            Image(systemName: "sparkles").font(.system(size: 10, weight: .bold)).foregroundStyle(color)
            Text(text).font(AppFont.caption(12, weight: .bold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.black.opacity(0.55), in: Capsule())
        .accessibilityElement(children: .combine)
    }

    // MARK: Přiblížení

    private static let zoomStep = 0.25

    private func zoomControls(_ calibration: BoardCalibration) -> some View {
        let value = current(calibration).zoom ?? 1
        return VStack(spacing: 6) {
            zoomButton("plus.magnifyingglass", "Přiblížit", enabled: value < camera.maxZoom - 0.01) {
                setZoom(value + Self.zoomStep, calibration: calibration)
            }
            Text(value == value.rounded() ? "\(Int(value))×" : String(format: "%.2f×", value).replacingOccurrences(of: "0×", with: "×"))
                .font(AppFont.caption(12, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.black.opacity(0.55), in: Capsule())
            zoomButton("minus.magnifyingglass", "Oddálit", enabled: value > 1.01) {
                setZoom(value - Self.zoomStep, calibration: calibration)
            }
        }
    }

    private func zoomButton(_ symbol: String, _ label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 40, height: 40)
        }
        .buttonStyle(.glass)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    /// Digitální přiblížení ořízne obraz kolem středu: mapa terče se zvětší kolem středu obrazu stejně.
    /// Zpracování snímků si mapu přepočítá podle skutečného přiblížení každého snímku. Prázdný terč se vezme znovu.
    private func setZoom(_ next: Double, calibration: BoardCalibration) {
        let live = current(calibration)
        let old = max(1, live.zoom ?? 1)
        let target = min(max(1, (next / Self.zoomStep).rounded() * Self.zoomStep), camera.maxZoom)
        guard abs(target - old) > 0.001, let map = live.camera else { return }
        let k = target / old
        let scaled = PlaneFit.multiply([k, 0, 0.5 * (1 - k), 0, k, 0.5 * (1 - k), 0, 0, 1], map)
        zoom = target
        liveCamera = scaled
        camera.setZoom(target)
        watch.undo(steps: 0)
        // Uložit hned: po „Zpět“ se kamera v zápase vytvoří znovu a musí začít se stejným přiblížením.
        persist(calibration)
        store.feedback(announce: false)
    }

    /// Mapa, kterou kamera právě sleduje, i pro kreslení a převod na pole. Čísla polí drží z kalibrace.
    private func follow(_ map: [Double], base: BoardCalibration) {
        guard let saved = base.camera else { liveCamera = map; return }
        // Překreslit jen při znatelném posunu, ne kvůli chvění o zlomek pixelu.
        guard BoardRefiner.drift(from: saved, to: map) > 0.0015 else { return }
        liveCamera = map
    }
}

/// Jak šipky hráče v terči visí (odklon od kolmice, letkou nahoru). Drží se po celou dobu běhu aplikace.
@MainActor
enum DartDroop {
    static private(set) var value = BoardGrid.defaultDroop
    static func learn(_ angle: Double) { value += (angle - value) * 0.35 }
}

/// Hody z kamery v tomto kole. Klepnutím se otevře oprava, ze které se kamera učí.
struct CameraHitChips: View {
    var labels: [String]
    var ink: Color = .white
    var fill: Color = .black.opacity(0.55)
    var onCorrect: ((Int) -> Void)?

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                Button { onCorrect?(index) } label: {
                    HStack(spacing: 5) {
                        Text(label).font(AppFont.body(16, weight: .bold)).monospacedDigit()
                        if onCorrect != nil {
                            Image(systemName: "pencil").font(.system(size: 11, weight: .bold)).opacity(0.7)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .foregroundStyle(ink)
                    .background(fill, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(onCorrect == nil)
                .accessibilityLabel("\(index + 1). šipka \(label)")
                .accessibilityHint(onCorrect == nil ? "" : "Opravit pole")
            }
        }
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        CameraScoreView(calibration: nil, labels: [], dartCount: 0, onDart: { _ in false })
    }
    .dartiqoPreview()
}
#endif
