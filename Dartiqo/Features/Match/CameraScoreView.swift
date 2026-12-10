import SwiftUI
import os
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
    /// Síť si hrotem nebyla jistá, nebo hrot zbyl jen z tvaru skvrny.
    var unsure = false

    /// Hod stojí za kontrolu: kamera si nebyla jistá a hráč ho ještě neopravil.
    var needsCheck: Bool { unsure && !corrected }
}

/// Značka zapsaného hodu v obrazu kamery.
struct CameraMark: Equatable {
    /// Kolikátý hod v kole to je.
    var index: Int
    /// Hrot na desce.
    var board: SIMD2<Double>
    var label: String
    /// Kamera si hrotem není jistá: značka je oranžová.
    var unsure = false
}

/// Hod, který kamera nezapsala a hráč ho doplňuje ze slotu nad ní.
enum CameraRequest: Equatable {
    /// Šipka skončila mimo terč.
    case miss
    /// Hráč vybral pole sám (S, D, T a číslo).
    case dart(Dart)
    /// Šipka v terči je: hráč označí její hrot na fotce.
    case mark
    /// Přiblížení o krok z lišty pod kamerou.
    case zoomIn, zoomOut
}

/// Přiblížení kamery, jak ho ukazuje lišta pod ní.
struct CameraZoom: Equatable {
    var value: Double
    var max: Double

    var canZoomIn: Bool { value < max - 0.01 }
    var canZoomOut: Bool { value > 1.01 }
    var label: String {
        value == value.rounded() ? "\(Int(value))×" : String(format: "%.2f×", value).replacingOccurrences(of: "0×", with: "×")
    }
}

/// Přiblížení kamery ve spodní liště: v řádku nad obrazem by bralo místo kameře.
struct CameraZoomControl: View {
    var zoom: CameraZoom
    var onZoom: (_ closer: Bool) -> Void

    var body: some View {
        HStack(spacing: 0) {
            step("minus", "Oddálit", enabled: zoom.canZoomOut) { onZoom(false) }
            Text(zoom.label)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .frame(minWidth: 40)
                .contentTransition(.numericText())
                .accessibilityLabel("Přiblížení")
                .accessibilityValue(String(format: "%.2f krát", zoom.value))
            step("plus", "Přiblížit", enabled: zoom.canZoomIn) { onZoom(true) }
        }
        .padding(.horizontal, 4)
        .frame(height: 52)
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
        .foregroundStyle(enabled ? Color.primary : Color.secondary.opacity(0.5))
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}

/// Živá kamera v zápase. Uloženou mapu terče přepočítá na velikost tohoto náhledu a novou šipku zapíše, jakmile chvíli drží na místě.
/// V zápase zůstává zapnutá i mezi koly (`active` false): spuštění kamery a prázdný terč trvají přes vteřinu
/// a šipka hozená dřív, než jsou hotové, by se nezapsala. Šipky, které hráč hodí, zatímco hází bot nebo se
/// ukazuje dohrané kolo, si podrží a zapíše je, jakmile hráč přijde na řadu.
/// V obraze leží jen mapa terče a značky hodů. Stav je v řádku nad ním (přiblížení tamtéž, nebo ve spodní liště), hody se ovládají
/// ve slotech aktuálního hodu, které má obrazovka nad kamerou.
struct CameraScoreView: View {
    var calibration: BoardCalibration?
    var dartCount: Int
    /// Hody tohoto kola, které mají v obrazu kamery značku. Nil = kamera si značky vede sama podle toho,
    /// co zapsala (trénink, kde se hody z kamery neopravují).
    var marks: [CameraMark]? = nil
    /// Ruční doplnění hodu ze slotu nad kamerou. Kamera ho vyřídí a hodnotu vrátí na nil.
    var request: Binding<CameraRequest?> = .constant(nil)
    var onDart: (CameraHit) -> Bool
    /// Klepnutí na hod z kamery otevře opravu.
    var onCorrect: ((Int) -> Void)? = nil
    /// Přiblížení, které ukazuje lišta pod kamerou. Nil = ovládá se v řádku nad obrazem.
    var zoomState: Binding<CameraZoom?>? = nil
    /// Hráč je na řadě a kamera zapisuje. Jinak (hází bot, ukazuje se dohrané kolo) šipky jen hlídá
    /// a zapíše je, jakmile hráč na řadu přijde.
    var active = true
    /// Do terče se teď hází mimo hru (rozhoz na střed). Co v něm přibude, se po návratu do hry nezapíše.
    var offGame = false

    @EnvironmentObject private var store: AppStore
    @StateObject private var camera = CameraSession()
    /// Co obrazovka z hlídání terče ukazuje. Hlídání samo (`feed.watch`) se mění s každým snímkem.
    @State private var glance = Glance()
    /// Mapa dorovnaná podle živého obrazu, když se telefon trochu pohne.
    @State private var liveCamera: [Double]?
    /// Přiblížení nastavené v zápase. Nil = podle kalibrace.
    @State private var zoom: Double?
    @State private var calibrating = false
    /// Barevný obraz prázdného terče pro síť. Bere se ze stejného snímku jako prázdný terč ve `watch`.
    @State private var board = BoardReference()
    /// Hráč přidává šipku, kterou kamera nezaznamenala: čeká se na nejbližší snímek.
    @State private var wantsShot = false
    /// Snímek, na kterém hráč označuje hrot přidávané šipky. Dokud je otevřený, hlídání terče stojí.
    @State private var adding: DartShot?
    @State private var feed = Feed()
    /// Kamera mezitím viděla házení mimo hru: až začne zapisovat, vezme si nový prázdný terč.
    @State private var sawOffGame = false
    /// Šipky hozené mimo hráčův tah. Zapíšou se, jakmile na řadu přijde.
    @State private var queued: [CameraHit] = []

    /// Co se mění, zatímco kamera běží. Zpracování snímků si drží obrazovku z chvíle, kdy se kamera spustila,
    /// a kamera teď běží přes celý zápas: aktuální hodnoty proto čte odsud.
    ///
    /// Je tu i hlídání terče. Mění se s každým snímkem (třicetkrát za vteřinu): kdyby bylo stavem obrazovky,
    /// celá by se pokaždé překreslovala a snímky by na ni čekaly. Obrazovka z něj vidí jen `Glance`.
    @MainActor private final class Feed {
        var calibration: BoardCalibration?
        var dartCount = 0
        var active = true
        /// Mimo hráčův tah se šipky hlídají a podrží. Při rozhozu na střed ne: ty se do hry nepočítají.
        var queues = true
        var onDart: (CameraHit) -> Bool = { _ in false }
        var watch = DartWatch()
        /// Posledních pár snímků: 2 = mapa dorovnaná podle drátů a bullu, 1 = jen hrubě z barev, 0 = terč nenalezen.
        var mapHistory: [Int] = []
    }

    /// Co z hlídání terče obrazovka ukazuje. Překreslí se, jen když se něco z toho změní.
    private struct Glance: Equatable {
        var settling = true
        var disturbed = false
        var idle = false
        var status = ""
        /// Hroty zapsaných šipek (mřížka jasu): značky při tréninku.
        var known: [NormPoint] = []
        var map = MapState.starting
    }

    private static let log = Logger(subsystem: "com.hajecek.dartiqo", category: "camera")

    /// Přepíše do stavu obrazovky to, co se v hlídání terče změnilo.
    private func publish() {
        let watch = feed.watch
        var map = MapState.starting
        let history = feed.mapHistory
        if !history.isEmpty {
            let tracked = history.filter { $0 == 2 }.count
            let rough = history.filter { $0 == 1 }.count
            map = tracked * 2 >= history.count ? .tracked : (rough > 0 || tracked > 0 ? .rough : .lost)
        }
        let next = Glance(
            settling: watch.phaseIsSettling, disturbed: watch.disturbed, idle: watch.isIdle,
            status: watch.status, known: watch.known, map: map
        )
        if next != glance { glance = next }
    }

    private func refreshFeed() {
        feed.calibration = usable
        feed.dartCount = dartCount
        feed.active = active
        feed.queues = !offGame && !sawOffGame
        feed.onDart = onDart
    }

    private var usable: BoardCalibration? {
        guard let calibration, calibration.isCalibrated, calibration.isCameraMapped else { return nil }
        return calibration
    }

    /// Šipku jde označit na fotce jen se sítí na hroty: bez ní kamera snímky nedrží.
    static var canMarkOnPhoto: Bool { DartTipModel.shared.isAvailable }

    var body: some View {
        let _ = refreshFeed()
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
            if open {
                camera.setMomentTap(nil)
                MomentRecorder.shared.end()
                camera.stop()
            }
        }
        .onChange(of: dartCount) { old, new in
            // Hráč vrátil šipku (Zpět). Konec kola sem nepatří: ten vyřídí `endVisit`.
            guard new < old, active else { return }
            let extra = feed.watch.known.count - new
            if extra > 0 {
                feed.watch.undo(steps: extra)
                publish()
            }
        }
        .onChange(of: active) { _, watching in
            if watching {
                if sawOffGame {
                    sawOffGame = false
                    queued = []
                    feed.watch.rebase()
                    publish()
                    return
                }
                // Šipky hozené před tahem se zapíšou v pořadí, v jakém dopadly.
                let waiting = queued
                queued = []
                for hit in waiting where !onDart(hit) { break }
            } else {
                // Kolo skončilo: jeho šipky už se do dalšího nepočítají. V terči zůstávají a prázdný terč s nimi
                // platí dál, takže další šipka se pozná hned.
                wantsShot = false
                queued = []
                feed.watch.endVisit()
                publish()
            }
        }
        .onChange(of: offGame, initial: true) { _, off in
            if off {
                sawOffGame = true
                queued = []
            }
        }
        .onChange(of: glance.settling) { _, settling in
            camera.holdExposure(!settling)
        }
        .onChange(of: request.wrappedValue) { _, asked in
            guard let asked else { return }
            request.wrappedValue = nil
            handle(asked)
        }
    }

    private func live(calibration: BoardCalibration) -> some View {
        VStack(spacing: 6) {
            statusRow(calibration)
            picture(calibration)
        }
        .onChange(of: zoomShown(calibration), initial: true) { _, shown in
            zoomState?.wrappedValue = shown
        }
        .task {
            camera.noteMode(.score)
            camera.setScoringWindow(nil)
            camera.setBoardAnchor(current(calibration).camera, zoom: current(calibration).zoom ?? 1)
            camera.onPacket = { packet in consume(packet, calibration: feed.calibration ?? calibration) }
            await camera.prepare()
            if let moments = MomentRecorder.shared.begin() {
                camera.setMomentTap(moments)
                await camera.enableMomentAudio()
            }
            camera.setZoom(current(calibration).zoom ?? 1)
            zoomState?.wrappedValue = zoomShown(calibration)
        }
        .onDisappear {
            zoomState?.wrappedValue = nil
            camera.setMomentTap(nil)
            MomentRecorder.shared.end()
            camera.stop()
            persist(calibration)
        }
    }

    /// Obraz kamery. Leží v něm jen mapa terče a značky hodů: texty a tlačítka by zakrývaly terč.
    private func picture(_ calibration: BoardCalibration) -> some View {
        GeometryReader { proxy in
            let fitted = current(calibration).fitted(previewWidth: proxy.size.width, previewHeight: proxy.size.height)
            let frame = VisionFrame(
                bufferWidth: calibration.cameraAspect ?? 1, bufferHeight: 1,
                previewWidth: proxy.size.width, previewHeight: proxy.size.height
            )
            ZStack {
                // Než kamera naběhne (nebo když je zakázaná), drží obraz svůj rám.
                Color.black
                CameraPreview(
                    session: camera.session,
                    device: camera.device,
                    onLayout: { camera.notePreviewSize($0) },
                    onCaptureAngle: { camera.setCaptureRotation($0) }
                )
                // Dráty a čísla polí podle mapy: musí ležet přesně na drátech a nápisech terče, jinak mapa nesedí.
                BoardFitCanvas(calibration: fitted, readiness: .aligned, showsTwenty: false, showsWires: true)
                ForEach(spots(calibration, fitted: fitted, frame: frame), id: \.index) { spot in
                    pin(spot).position(x: spot.point.x * proxy.size.width, y: spot.point.y * proxy.size.height)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Obraz kamery")
    }

    /// Značka hodu v obraze.
    private struct Spot {
        var index: Int
        var point: NormPoint
        var label: String
        var unsure: Bool
    }

    /// Tečka přesně na hrotu a nad ní číslo hodu, stejné jako u slotu nahoře. Klepnutí otevře opravu.
    @ViewBuilder
    private func pin(_ spot: Spot) -> some View {
        let color: Color = spot.unsure ? ScoringChrome.amber : .white
        let face = ZStack {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
                .overlay(Circle().stroke(.black, lineWidth: 1.5))
            Text("\(spot.index + 1)")
                .font(.system(size: 12, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(.black)
                .frame(width: 19, height: 19)
                .background(color, in: Circle())
                .overlay(Circle().stroke(.black.opacity(0.75), lineWidth: 1))
                .offset(y: -17)
        }
        .frame(width: 44, height: 44)
        .contentShape(Circle())
        let name = spot.unsure ? "\(spot.index + 1). šipka \(spot.label), kamera si není jistá" : "\(spot.index + 1). šipka \(spot.label)"
        // Šipky čekající na zápis zatím opravit nejde: ve hře ještě nejsou.
        if let onCorrect, active || queued.isEmpty {
            Button { onCorrect(spot.index) } label: { face }
                .buttonStyle(.plain)
                .accessibilityLabel(name)
                .accessibilityHint("Opravit na fotce")
        } else {
            face
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(name)
        }
    }

    /// Značky hodů v náhledu (0…1): hrot z desky přes živou mapu, s polem, které je za hod zapsané.
    private func spots(_ calibration: BoardCalibration, fitted: BoardCalibration, frame: VisionFrame) -> [Spot] {
        guard let map = current(calibration).camera else { return [] }
        func preview(_ board: SIMD2<Double>) -> NormPoint? {
            PlaneFit.project(map, board).map { frame.previewPoint(NormPoint(x: $0.x, y: $0.y)) }
        }
        if !active, !queued.isEmpty {
            return queued.enumerated().compactMap { index, hit in
                hit.tip.flatMap(preview).map { Spot(index: index, point: $0, label: hit.dart.label, unsure: hit.needsCheck) }
            }
        }
        if let marks {
            return marks.compactMap { mark in
                preview(mark.board).map { Spot(index: mark.index, point: $0, label: mark.label, unsure: mark.unsure) }
            }
        }
        let mapper = BoardMapper(calibration: fitted)
        return glance.known.enumerated().compactMap { index, grid in
            preview(BoardGrid.board(grid)).map { Spot(index: index, point: $0, label: mapper.dart(at: $0).label, unsure: false) }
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
        defer { publish() }
        guard let map = packet.lumaBoard, packet.lumaWidth == BoardGrid.size, packet.lumaHeight == BoardGrid.size else { return }
        follow(map, base: current(calibration))
        // Hráč přidává šipku sám: vezme se k tomu tenhle snímek a hlídání terče stojí, ať ji nezapíše podruhé.
        let active = feed.active
        if wantsShot, active {
            capture(packet, map: map, calibration: calibration)
            return
        }
        guard adding == nil else { return }
        let live = current(calibration)
        guard let space = live.cameraSpace, BoardMapper(calibration: space).isReady else { return }
        let aspect = live.cameraAspect ?? 0.5625
        // Terč se sleduje pořád, i když je kolo plné nebo hráč není na řadě: hlídání tak ví, co se s terčem
        // mezitím stalo (vytažené šipky), a na první šipku dalšího kola je připravené.
        // Přiblížení podle skutečného snímku, ne podle tlačítek: kamera ho mění až o chvilku později.
        let found = feed.watch.ingest(
            luma: packet.luma,
            width: packet.lumaWidth,
            height: packet.lumaHeight,
            center: NormPoint(x: 0.5, y: 0.5),
            region: BoardGrid.mask,
            tolerant: true,
            toward: BoardGrid.towardTip(camera: map, aspect: aspect, zoom: packet.zoom, droop: DartDroop.value),
            hiddenTip: BoardGrid.hiddenTip(camera: map, aspect: aspect, zoom: packet.zoom),
            map: map,
            watching: active ? feed.dartCount < 3 : feed.queues,
            // Mimo hráčův tah se z terče vytahují šipky: u něj bývá ruka.
            patient: !active,
            time: packet.time,
            accept: { simd_length(BoardGrid.board($0)) <= BoardGrid.watched }
        )
        let serial = feed.watch.referenceSerial
        let reference = board
        // Prázdný terč se změnil: ze stejného snímku se narovná barevný obraz pro síť.
        if !reference.isRequested(serial), packet.frame != nil {
            reference.request(serial)
            Task.detached(priority: .userInitiated) {
                if let frame = packet.frame { reference.render(frame, camera: map, serial: serial) }
            }
        }
        guard let grid = found else { return }
        let shape = BoardGrid.board(grid)
        let zoom = packet.zoom
        let seenAt = CFAbsoluteTimeGetCurrent()
        guard packet.frame != nil, DartTipModel.shared.isAvailable, reference.isRequested(serial) else {
            record(
                DartFusion.Pick(board: shape, source: .shape, confidence: 0), waiting: grid, map: map, calibration: calibration,
                zoom: zoom, shot: nil, asked: false, seenAt: seenAt
            )
            return
        }
        let cells = Double(BoardGrid.size)
        let blob = feed.watch.latchedMembers.map { cell in
            BoardGrid.board(NormPoint(x: (Double(cell % BoardGrid.size) + 0.5) / cells, y: (Double(cell / BoardGrid.size) + 0.5) / cells))
        }
        // Síť počítá mimo hlavní vlákno. Šipka mezitím čeká zamčená v hlídání, další snímky ji nezapíšou znovu.
        Task.detached(priority: .userInitiated) {
            // Narovnaný terč se šipkou: v něm síť hledá hrot a na něm pak hráč může hod opravit.
            let image = packet.frame.flatMap { BoardImage.pixelBuffer(from: $0, camera: map) }
            // Obraz „před“ se po změně prázdného terče ještě může narovnávat: chvilku se na něj počká.
            // Bez něj by zbyl jen odhad z tvaru skvrny, a ten bývá o pole vedle.
            let before = reference.image(for: serial, wait: 0.5)
            var candidates: [TipCandidate] = []
            var asked = false
            if let image, let before, let tips = DartTipModel.shared.tips(inBoardImage: image, reference: before) {
                candidates = tips
                asked = true
            }
            let pick = DartFusion.pick(shape: shape, blob: blob, candidates: candidates)
            let shot = image.map { DartShot(image: $0, reference: before, camera: map, found: pick, zoom: zoom) }
            await MainActor.run {
                record(pick, waiting: grid, map: map, calibration: calibration, zoom: zoom, shot: shot, asked: asked, seenAt: seenAt)
            }
        }
    }

    /// Zapíše šipku s hrotem `pick`. `waiting` je šipka, která v hlídání čekala, když se hrot začal hledat.
    /// `asked` říká, že síť hrot hledala (měla oba obrazy); `seenAt` kdy hlídání šipku ohlásilo.
    private func record(
        _ pick: DartFusion.Pick, waiting grid: NormPoint, map: [Double], calibration: BoardCalibration, zoom: Double,
        shot: DartShot?, asked: Bool, seenAt: CFAbsoluteTime
    ) {
        // Hráč mezitím hod vrátil nebo se terč bral znovu: tahle šipka už nečeká.
        guard feed.watch.latched == grid else { return }
        defer { publish() }
        let took = Int(((CFAbsoluteTimeGetCurrent() - seenAt) * 1000).rounded())
        /// Šipka se nezapíše, v terči ale je: hlídání ji vstřebá do prázdného terče a síť dostane obraz s ní.
        func dismiss(_ why: String, dart: Bool = true) {
            feed.watch.reject(dart: dart)
            if let image = shot?.image { board.store(image, serial: feed.watch.referenceSerial) }
            Self.log.debug("kamera: nezapsáno (\(why, privacy: .public)), \(took) ms")
        }
        // U terče mohla být ruka (hráč není na řadě, v terči vězí šipky z minulého kola, před terčem zrovna
        // někdo byl). Šipka tehdy platí, jen když síť našla její hrot: ruka ani stín hrot nemají.
        if feed.watch.latchedPatient, asked, pick.source == .shape {
            dismiss("síť hrot nenašla", dart: false)
            return
        }
        let live = current(calibration)
        // Mimo hráčův tah se šipka podrží a zapíše, až na řadu přijde.
        let holds = !feed.active
        let room = holds ? feed.queues && queued.count < 3 : feed.dartCount < 3
        guard room, let space = live.cameraSpace, let seen = PlaneFit.project(map, pick.board) else {
            dismiss("není kam")
            return
        }
        // Bod v obrazu kamery podle stejné mapy, podle které je mřížka. Mapper k němu přidá naučenou korekci.
        let dart = BoardMapper(calibration: space).dart(at: NormPoint(x: seen.x, y: seen.y))
        var shot = shot
        shot?.learned = space.learned
        // Mapa se z oprav učí jen na hrotech, kterými si je síť jistá. Odhad z tvaru bývá vedle o centimetry
        // a oprava takového hodu o mapě nic neříká.
        // Nejistý hrot se hráči ukáže, ať hod zkontroluje. Bez sítě na hroty je z tvaru každý hod, tam by to jen rušilo.
        let hit = CameraHit(
            dart: dart, point: pick.sure ? SIMD2(seen.x, seen.y) : nil, tip: pick.board, shot: shot,
            unsure: Self.canMarkOnPhoto && !pick.sure
        )
        if holds {
            queued.append(hit)
        } else if !feed.onDart(hit) {
            dismiss("hra hod nevzala")
            return
        }
        let axis = feed.watch.latchedAxis
        let tip = BoardGrid.grid(pick.board)
        feed.watch.confirm(at: tip)
        // Prázdným terčem je teď snímek s touhle šipkou. Jeho narovnaný obraz už je hotový (dostala ho síť):
        // další šipka se bude hledat proti němu a nečeká se na nové narovnání.
        if let image = shot?.image { board.store(image, serial: feed.watch.referenceSerial) }
        let source = pick.source == .model ? "síť" : "tvar"
        Self.log.debug("kamera: \(dart.label, privacy: .public), hrot \(source, privacy: .public) \(pick.confidence, format: .fixed(precision: 2)), \(took) ms od rozpoznání\(holds ? ", čeká na tah" : "", privacy: .public)")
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

    /// Hráč doplňuje hod ze slotu nad kamerou.
    private func handle(_ asked: CameraRequest) {
        guard let usable, !calibrating else { return }
        switch asked {
        case .zoomIn, .zoomOut:
            let value = current(usable).zoom ?? 1
            setZoom(value + (asked == .zoomIn ? Self.zoomStep : -Self.zoomStep), calibration: usable)
            return
        default:
            break
        }
        guard active, dartCount < 3 else { return }
        defer { publish() }
        switch asked {
        case .miss:
            // Šipka mimo může trčet v okraji terče: po zápisu ji hlídání vstřebá do prázdného terče.
            if onDart(CameraHit(dart: .miss)) { feed.watch.rebase() }
        case .dart(let dart):
            // Hráč pole vybral sám. Šipka v terči je: dostane značku uprostřed pole a hlídání ji vstřebá do prázdného terče.
            let spot = BoardGeometry.marker(for: Dart(dart.segment, dart.multiplier)).map { SIMD2($0.x, $0.y) }
            guard onDart(CameraHit(dart: dart, corrected: true, tip: spot)) else { return }
            if let spot { feed.watch.add(at: BoardGrid.grid(spot)) } else { feed.watch.rebase() }
        case .mark:
            requestShot()
        case .zoomIn, .zoomOut:
            break
        }
    }

    private func requestShot() {
        // Šipka, která právě čeká na zápis, se zapíše sama.
        guard feed.watch.latched == nil, adding == nil else { return }
        wantsShot = true
    }

    /// Narovná aktuální snímek a otevře na něm označení hrotu.
    private func capture(_ packet: VisionPacket, map: [Double], calibration: BoardCalibration) {
        wantsShot = false
        guard let frame = packet.frame else { return }
        let learned = current(calibration).learned
        let reference = board, serial = feed.watch.referenceSerial, zoom = packet.zoom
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
        // Šipka v terči už je: hlídání ji vstřebá do prázdného terče.
        if let spot { feed.watch.add(at: BoardGrid.grid(spot)) } else { feed.watch.rebase() }
        publish()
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
        feed.mapHistory.append(state)
        if feed.mapHistory.count > 30 { feed.mapHistory.removeFirst(feed.mapHistory.count - 30) }
    }

    /// Jak drží mapa terče: dorovnaná podle drátů a bullu (přesná), jen hrubě, nebo vůbec.
    private enum MapState {
        case off, starting, tracked, rough, lost

        var color: Color {
            switch self {
            case .starting: .gray
            case .tracked: .green
            case .rough: .orange
            case .off, .lost: .red
            }
        }

        var spoken: String {
            switch self {
            case .off: "kamera neběží"
            case .starting: "kamera se spouští"
            case .tracked: "mapa terče sedí"
            case .rough: "mapa terče sedí jen hrubě"
            case .lost: "terč není vidět"
            }
        }
    }

    private var mapState: MapState {
        if camera.status == .denied || camera.status == .unavailable { return .off }
        return glance.map
    }

    /// Jedna věta o tom, co kamera právě dělá. To nejdůležitější vyhrává: bez terče se nezapíše nic.
    private var statusText: String {
        switch mapState {
        case .off:
            return camera.status == .denied ? "Kamera je vypnutá. Povol ji v Nastavení." : "Kamera není dostupná."
        case .starting: return "Spouštím kameru…"
        case .lost: return "Hledám terč."
        case .tracked, .rough:
            if !active {
                if !queued.isEmpty {
                    return "Zapíšu, až budeš na řadě: " + queued.map(\.dart.label).joined(separator: " · ")
                }
                if glance.disturbed { return glance.status }
                return offGame ? "Rozhoz na střed se nezapisuje." : "Můžeš házet. Zapíšu to, až budeš na řadě."
            }
            // Terč je v klidu a některý hod stojí za kontrolu: řekne, kde ho opravit.
            if glance.idle, onCorrect != nil, marks?.contains(where: \.unsure) == true {
                return "Nejistý hod. Klepnutím ho zkontroluješ."
            }
            return glance.status
        }
    }

    /// Řádek nad obrazem: tečka podle mapy terče, stav a přiblížení. V obraze by zakrýval terč.
    private func statusRow(_ calibration: BoardCalibration) -> some View {
        let state = mapState
        return HStack(spacing: 10) {
            HStack(spacing: 8) {
                Circle().fill(state.color).frame(width: 8, height: 8)
                Text(statusText)
                    .font(AppFont.caption(13, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .multilineTextAlignment(.leading)
                    .contentTransition(.opacity)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Kamera, \(statusText)")
            .accessibilityValue(state.spoken)
            Spacer(minLength: 4)
            if zoomState == nil { zoomControls(calibration) }
        }
        .padding(.leading, 6)
        .frame(minHeight: zoomState == nil ? 36 : 22)
    }

    // MARK: Přiblížení

    private static let zoomStep = 0.25

    private func zoomShown(_ calibration: BoardCalibration) -> CameraZoom {
        CameraZoom(value: current(calibration).zoom ?? 1, max: camera.maxZoom)
    }

    private func zoomControls(_ calibration: BoardCalibration) -> some View {
        let value = current(calibration).zoom ?? 1
        return HStack(spacing: 2) {
            zoomButton("minus", "Oddálit", enabled: value > 1.01) {
                setZoom(value - Self.zoomStep, calibration: calibration)
            }
            Text(value == value.rounded() ? "\(Int(value))×" : String(format: "%.2f×", value).replacingOccurrences(of: "0×", with: "×"))
                .font(AppFont.caption(12, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .frame(minWidth: 40)
                .accessibilityLabel("Přiblížení")
                .accessibilityValue(String(format: "%.2f krát", value))
            zoomButton("plus", "Přiblížit", enabled: value < camera.maxZoom - 0.01) {
                setZoom(value + Self.zoomStep, calibration: calibration)
            }
        }
    }

    private func zoomButton(_ symbol: String, _ label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .glassEffect(.regular.interactive(), in: Circle())
                .frame(width: 40, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
        .accessibilityLabel(label)
    }

    /// Digitální přiblížení ořízne obraz kolem středu: mapa terče se zvětší kolem středu obrazu stejně.
    /// Zpracování snímků si mapu přepočítá podle skutečného přiblížení každého snímku. Prázdný terč se vezme znovu:
    /// mřížka jasu po přiblížení čte jiné pixely.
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
        feed.watch.retake()
        publish()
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
        CameraScoreView(calibration: nil, dartCount: 0, onDart: { _ in false })
    }
    .dartiqoPreview()
}
#endif
