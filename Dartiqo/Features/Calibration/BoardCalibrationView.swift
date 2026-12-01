import SwiftUI

struct BoardFitCanvas: View {
    var calibration: BoardCalibration
    var rim: [NormPoint] = []
    var readiness: BoardReadiness
    var marks: [(point: NormPoint, label: String)] = []
    /// Malá 20 nad terčem, aby šlo poznat otočení. V zápase není potřeba.
    var showsTwenty = true
    /// Dráty mezi segmenty a čísla. Pomáhá ověřit, že mapa sedí.
    var showsWires = false
    /// Body na drátech, které kamera rozpoznala. Zelené sedí na mapě, oranžové ne.
    var detected: [DetectedPoint] = []
    /// Pět kalibračních bodů (bull a čtyři body na doublu) podle mapy.
    var showsKeyPoints = false
    /// Popisky kalibračních bodů. V automatice by se pletly s čísly.
    var labelsKeyPoints = false

    private let locked = Color(red: 0.28, green: 0.93, blue: 0.52)

    var body: some View {
        Canvas { context, size in
            guard readiness != .searching else { return }
            func point(_ normalized: NormPoint) -> CGPoint {
                CGPoint(x: normalized.x * size.width, y: normalized.y * size.height)
            }
            func outline(_ points: [NormPoint]) -> Path {
                var path = Path()
                guard let first = points.first else { return path }
                path.move(to: point(first))
                for next in points.dropFirst() { path.addLine(to: point(next)) }
                path.closeSubpath()
                return path
            }
            let mapper = BoardMapper(calibration: calibration)

            if readiness == .aligned, mapper.isReady {
                let red = Color(red: 0.95, green: 0.18, blue: 0.2)
                let green = Color(red: 0.2, green: 0.85, blue: 0.35)
                for (index, segment) in BoardGeometry.sectors.enumerated() {
                    let color = index.isMultiple(of: 2) ? red : green
                    for multiplier in [2, 3] {
                        guard let band = mapper.bandOutline(segment: segment, multiplier: multiplier) else { continue }
                        context.stroke(outline(band), with: .color(color.opacity(0.95)), lineWidth: 1.6)
                    }
                }
                if showsWires {
                    for index in 0..<20 {
                        guard let wire = mapper.wire(at: index) else { continue }
                        var path = Path()
                        path.move(to: point(wire.inner))
                        path.addLine(to: point(wire.outer))
                        context.stroke(path, with: .color(.white.opacity(0.75)), lineWidth: 1)
                    }
                    for spot in mapper.numberSpots() {
                        context.draw(
                            Text(spot.label).font(.system(size: max(9, calibration.radius * size.width * 0.06), weight: .heavy))
                                .foregroundColor(spot.label == "20" ? Theme.brand : .white),
                            at: point(spot.point)
                        )
                    }
                }
                context.stroke(outline(mapper.circle(radius: 1, samples: 120)), with: .color(Theme.brand), lineWidth: 2.4)
                context.stroke(outline(mapper.circle(radius: BoardRings.outerBull, samples: 40)), with: .color(green), lineWidth: 1.6)
                context.stroke(outline(mapper.circle(radius: BoardRings.innerBull, samples: 24)), with: .color(red), lineWidth: 1.6)
                if let bull = mapper.imagePoint(boardX: 0, boardY: 0) {
                    let center = point(bull)
                    let arm = max(8, calibration.radius * size.width * 0.07)
                    var cross = Path()
                    cross.move(to: CGPoint(x: center.x - arm, y: center.y))
                    cross.addLine(to: CGPoint(x: center.x + arm, y: center.y))
                    cross.move(to: CGPoint(x: center.x, y: center.y - arm))
                    cross.addLine(to: CGPoint(x: center.x, y: center.y + arm))
                    context.stroke(cross, with: .color(.white), lineWidth: 1.4)
                }
                if showsTwenty, !showsWires, let top = mapper.imagePoint(boardX: 0, boardY: -1.1) {
                    context.draw(
                        Text("20").font(.system(size: max(11, calibration.radius * size.width * 0.07), weight: .heavy))
                            .foregroundColor(Theme.brand),
                        at: point(top)
                    )
                }
                if showsKeyPoints {
                    for (index, board) in CalibrationPoints.board.enumerated() {
                        guard let spot = mapper.imagePoint(boardX: board.x, boardY: board.y) else { continue }
                        let center = point(spot)
                        let ring = Path(ellipseIn: CGRect(x: center.x - 7, y: center.y - 7, width: 14, height: 14))
                        context.stroke(ring, with: .color(.black.opacity(0.7)), lineWidth: 4)
                        context.stroke(ring, with: .color(Theme.brand), lineWidth: 2)
                        if labelsKeyPoints, index > 0 {
                            context.draw(
                                Text(CalibrationPoints.labels[index])
                                    .font(.system(size: 10, weight: .heavy))
                                    .foregroundColor(Theme.brand),
                                at: CGPoint(x: center.x, y: center.y - 15)
                            )
                        }
                    }
                }
            } else if rim.count > 8 {
                context.stroke(outline(rim), with: .color(locked), style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
            }

            for item in detected {
                let center = point(item.point)
                let dot = Path(ellipseIn: CGRect(x: center.x - 3, y: center.y - 3, width: 6, height: 6))
                context.fill(dot, with: .color(item.fits ? locked : Color.orange))
                context.stroke(dot, with: .color(.black.opacity(0.8)), lineWidth: 1)
            }

            for mark in marks {
                let point = CGPoint(x: mark.point.x * size.width, y: mark.point.y * size.height)
                let dot = Path(ellipseIn: CGRect(x: point.x - 5, y: point.y - 5, width: 10, height: 10))
                context.fill(dot, with: .color(Theme.brand))
                context.stroke(dot, with: .color(.black), lineWidth: 1.5)
                context.draw(
                    Text(mark.label)
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundColor(.white),
                    at: CGPoint(x: point.x, y: point.y - 14)
                )
            }
        }
        .allowsHitTesting(false)
    }
}

struct BoardCalibrationView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case auto = "Automaticky"
        case manual = "Ručně"
        case verify = "Ověřit"
        var id: Self { self }
    }

    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var camera = CameraSession()
    @State private var mode = Mode.auto
    @State private var track = BoardTrack()
    @State private var lastFrame: VisionFrame?
    @State private var zoom = 1.0
    @State private var showHelp = false
    /// Zastavený snímek z kamery pro ruční body. Když je, ukládá se ruční mapa.
    @State private var snapshot: SnapshotBox?
    @State private var points: [NormPoint] = []
    @State private var selected = 1
    @State private var grabbing = false
    /// Zkušební klepnutí v režimu Ověřit (náhled 0…1).
    @State private var probes: [NormPoint] = []
    @State private var viewfinderSize = CGSize(width: 1, height: 1)

    init(initial: BoardCalibration? = nil) {}

    private var usesManualMap: Bool { snapshot?.image != nil }

    private var canSave: Bool {
        usesManualMap ? ManualCheck(points: points).isReady : track.readiness == .aligned
    }

    var body: some View {
        TabView(selection: Binding(get: { mode }, set: { switchMode($0) })) {
            Tab(Mode.auto.rawValue, systemImage: "camera.viewfinder", value: Mode.auto) { page(.auto) }
            Tab(Mode.manual.rawValue, systemImage: "hand.point.up.left", value: Mode.manual) { page(.manual) }
            Tab(Mode.verify.rawValue, systemImage: "checkmark.seal", value: Mode.verify) { page(.verify) }
        }
        .navigationTitle("Kalibrace terče")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .tint(Theme.brand)
        .environment(\.colorScheme, .dark)
        .navigationBarBackButtonHidden()
        .toolbar { toolbar }
        .toolbar(.hidden, for: .tabBar)
        .sheet(isPresented: $showHelp) { help }
        .task {
            await camera.prepare()
            if let saved = store.boardCalibration?.zoom, saved > 1 {
                zoom = min(saved, camera.maxZoom)
                camera.setZoom(zoom)
            }
        }
        .onAppear {
            camera.noteMode(.calibrate)
            camera.onPacket = { packet in
                guard !usesManualMap, packet.previewWidth > 1, packet.previewHeight > 1 else { return }
                let frame = VisionFrame(
                    bufferWidth: packet.bufferWidth, bufferHeight: packet.bufferHeight,
                    previewWidth: packet.previewWidth, previewHeight: packet.previewHeight
                )
                if lastFrame != frame { lastFrame = frame }
                track.ingest(BoardVision.solve(packet.detection, frame: frame))
            }
        }
        .onDisappear { camera.stop() }
        .onChange(of: zoom) { _, value in
            camera.setZoom(value)
            track.reset()
            camera.resetVision()
            probes = []
        }
        .onChange(of: track.readiness) { old, new in
            if new == .aligned, old != .aligned { store.feedback() }
        }
    }

    /// Jedna záložka: obraz nahoře a pod ním sekce režimu.
    private func page(_ tab: Mode) -> some View {
        List {
            Section {
                // Obraz kamery jako zaoblená karta, stejně jako ostatní karty v aplikaci.
                viewfinder(tab)
                    .aspectRatio(1, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            } footer: {
                Text(footer(tab))
                    .foregroundStyle(.white.opacity(0.4))
            }
            Group {
                switch tab {
                case .auto: autoSections
                case .manual: manualSections
                case .verify: verifySections
                }
            }
            .listRowBackground(Color(white: 0.085))
            .listRowSeparatorTint(Color.white.opacity(0.08))
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(.compact)
        .scrollContentBackground(.hidden)
        .background(Color.black.ignoresSafeArea())
    }

    // MARK: Lišty

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Zrušit") { dismiss() }
        }
        ToolbarItem(placement: .primaryAction) { menu }
        ToolbarItem(placement: .confirmationAction) {
            Button("Uložit") { save() }
                .fontWeight(.bold)
                .buttonStyle(.glassProminent)
                .tint(Theme.brand)
                .disabled(!canSave)
        }
    }

    private var menu: some View {
        Menu {
            Picker(selection: $zoom) {
                ForEach(zoomOptions, id: \.self) { option in
                    Text(zoomLabel(option)).tag(option)
                }
            } label: {
                Label("Zoom", systemImage: "plus.magnifyingglass")
            }
            .pickerStyle(.menu)
            Section("Čísla na terči") {
                Button("Otočit doleva", systemImage: "arrow.counterclockwise") { track.rotate(by: -1); probes = [] }
                Button("Otočit doprava", systemImage: "arrow.clockwise") { track.rotate(by: 1); probes = [] }
            }
            .disabled(track.readiness != .aligned || usesManualMap)
            Section {
                Button("Začít znovu", systemImage: "arrow.counterclockwise.circle") { restart() }
                Button("Nápověda", systemImage: "questionmark.circle") { showHelp = true }
            }
        } label: {
            Label("Další možnosti", systemImage: "ellipsis")
        }
    }

    private func switchMode(_ next: Mode) {
        guard next != mode else { return }
        probes = []
        switch next {
        case .auto:
            snapshot = nil
            mode = .auto
        case .manual:
            if usesManualMap { mode = .manual } else { startManual() }
        case .verify:
            mode = .verify
        }
    }

    private func restart() {
        snapshot = nil
        probes = []
        mode = .auto
        track.reset()
        camera.resetVision()
    }

    private func footer(_ tab: Mode) -> String {
        switch tab {
        case .auto:
            return "Kamera hledá terč podle barev doublu a triplu. Zelené tečky jsou body na drátech, které sedí na mapě, oranžové ne."
        case .manual:
            return "Přetáhni body na obraze. Lupa ukazuje okolí vybraného bodu."
        case .verify:
            return "Klepni kamkoliv do obrazu. Ukáže se pole, které by kamera zapsala."
        }
    }

    // MARK: Obraz

    private func viewfinder(_ tab: Mode) -> some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                Color.black
                if let image = snapshot?.image {
                    if tab == .manual {
                        CalibrationPointEditor(image: image, points: $points, selected: $selected)
                    } else {
                        Image(decorative: image, scale: 1)
                            .resizable()
                            .scaledToFill()
                            .frame(width: size.width, height: size.height)
                            .clipped()
                        if let calibration = activeCalibration(in: size) {
                            BoardFitCanvas(calibration: calibration, readiness: .aligned, marks: probeMarks(calibration), showsTwenty: false, showsWires: true)
                        }
                    }
                } else {
                    cameraLayer
                    BoardFitCanvas(
                        calibration: track.calibration, rim: track.rim, readiness: track.readiness,
                        marks: tab == .verify ? probeMarks(track.calibration) : [],
                        showsWires: true, detected: tab == .auto ? track.points : [], showsKeyPoints: tab == .auto
                    )
                }
            }
            .frame(width: size.width, height: size.height)
            .clipped()
            .contentShape(Rectangle())
            .onTapGesture { location in
                guard tab == .verify, activeCalibration(in: size) != nil else { return }
                probes.append(NormPoint(x: location.x / size.width, y: location.y / size.height))
                if probes.count > 6 { probes.removeFirst() }
                store.feedback()
            }
            .onAppear { viewfinderSize = size }
            .onChange(of: size) { _, value in viewfinderSize = value }
        }
    }

    /// Mapa, která by se teď uložila, v souřadnicích obrazu na displeji.
    private func activeCalibration(in size: CGSize) -> BoardCalibration? {
        if let image = snapshot?.image {
            guard let camera = CalibrationPoints.camera(from: points), size.width > 1 else { return nil }
            let frame = VisionFrame(
                bufferWidth: Double(image.width), bufferHeight: Double(image.height),
                previewWidth: Double(size.width), previewHeight: Double(size.height)
            )
            return BoardCalibration(homography: PlaneFit.multiply(BoardVision.previewTransform(frame), camera), previewAspect: frame.previewAspect)
        }
        return track.readiness == .aligned ? track.calibration : nil
    }

    private func probeMarks(_ calibration: BoardCalibration) -> [(point: NormPoint, label: String)] {
        let mapper = BoardMapper(calibration: calibration)
        return probes.map { ($0, mapper.dart(at: $0).label) }
    }

    // MARK: Automaticky

    @ViewBuilder
    private var autoSections: some View {
        let recognition = track.recognition
        let advice = CalibrationGuide.advice(for: track)
        Section("Rozpoznání") {
            HStack(spacing: 16) {
                Gauge(value: recognition.overall) {
                    Text("Rozpoznání")
                } currentValueLabel: {
                    Text("\(recognition.percent)")
                        .monospacedDigit()
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .tint(tint(recognition.overall))
                .accessibilityLabel("Rozpoznání \(recognition.percent) procent")
                VStack(alignment: .leading, spacing: 4) {
                    Text(recognition.verdict)
                        .font(.headline)
                    Label(advice.text, systemImage: advice.symbol)
                        .font(.subheadline)
                        .foregroundStyle(advice.isDone ? Theme.brand : .secondary)
                }
            }
            .padding(.vertical, 4)
            LabeledContent("Okraj terče", value: percent(recognition.edge))
            LabeledContent("Hranice segmentů", value: "\(min(recognition.boundaries, 20)) z 20")
            LabeledContent("Body na drátech", value: recognition.pointsFound == 0 ? "–" : "\(recognition.pointsFitting) z \(recognition.pointsFound)")
            LabeledContent("Přesnost mapy", value: percent(recognition.fit))
            LabeledContent("Stabilita", value: percent(recognition.stability))
        }
        Section {
            Picker("Zoom", selection: $zoom) {
                ForEach(zoomOptions, id: \.self) { option in
                    Text(zoomLabel(option)).tag(option)
                }
            }
            if track.readiness == .aligned {
                LabeledContent("Čísla na terči") {
                    HStack(spacing: 8) {
                        Button("Otočit doleva", systemImage: "arrow.counterclockwise") { track.rotate(by: -1) }
                        Button("Otočit doprava", systemImage: "arrow.clockwise") { track.rotate(by: 1) }
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.bordered)
                }
            }
        } header: {
            Text("Kamera")
        } footer: {
            Text(track.readiness == .aligned
                 ? "Žlutá 20 musí být nad segmentem 20. Jinak čísla otoč."
                 : "Celý terč i s čísly má být ve čtverci. Telefon dej na stativ co nejvíc čelně.")
        }
    }

    // MARK: Ručně

    @ViewBuilder
    private var manualSections: some View {
        let check = ManualCheck(points: points)
        let quality = CalibrationPoints.quality(points)
        Section("Shoda bodů") {
            HStack(spacing: 16) {
                Gauge(value: quality ?? 0) {
                    Text("Shoda")
                } currentValueLabel: {
                    Text("\(Int(((quality ?? 0) * 100).rounded()))")
                        .monospacedDigit()
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .tint(tint(quality ?? 0))
                Label(check.message, systemImage: check.isReady ? (check.isWarning ? "exclamationmark.triangle.fill" : "checkmark.circle.fill") : "xmark.octagon.fill")
                    .font(.subheadline)
                    .foregroundStyle(check.isReady ? (check.isWarning ? Color.orange : Theme.brand) : Color(red: 1, green: 0.36, blue: 0.33))
            }
            .padding(.vertical, 4)
        }
        Section {
            Picker("Bod", selection: $selected) {
                ForEach(CalibrationPoints.labels.indices, id: \.self) { index in
                    Text(CalibrationPoints.labels[index].replacingOccurrences(of: " ", with: "")).tag(index)
                }
            }
            .pickerStyle(.segmented)
            LabeledContent("Posunout") {
                HStack(spacing: 6) {
                    nudgeButton("chevron.left", "Doleva") { nudge(dx: -1, dy: 0) }
                    nudgeButton("chevron.up", "Nahoru") { nudge(dx: 0, dy: -1) }
                    nudgeButton("chevron.down", "Dolů") { nudge(dx: 0, dy: 1) }
                    nudgeButton("chevron.right", "Doprava") { nudge(dx: 1, dy: 0) }
                }
            }
        } header: {
            Text("Vybraný bod")
        } footer: {
            Text(selected == 0
                 ? "Bull dej přesně do středu terče."
                 : "Bod patří na vnější drát doublu, kde ho kříží drát mezi \(CalibrationPoints.labels[selected].replacingOccurrences(of: " | ", with: " a ")).")
        }
    }

    private func nudgeButton(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(label, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .buttonStyle(.bordered)
            .buttonRepeatBehavior(.enabled)
    }

    /// Posun vybraného bodu o jeden bod displeje.
    private func nudge(dx: Double, dy: Double) {
        guard let image = snapshot?.image, points.indices.contains(selected) else { return }
        let step = 1.0 / max(viewfinderSize.width, 1)
        let aspect = Double(image.width) / Double(max(image.height, 1))
        // V obrazu kamery: x je podíl šířky, y podíl výšky. Krok drží na displeji stejnou délku.
        let scaleX = aspect >= 1 ? 1 / aspect : 1
        let scaleY = aspect >= 1 ? 1 : aspect
        points[selected].x = min(1, max(0, points[selected].x + dx * step * scaleX))
        points[selected].y = min(1, max(0, points[selected].y + dy * step * scaleY))
    }

    private func startManual() {
        guard !grabbing else { return }
        grabbing = true
        Task {
            let box = await camera.snapshot()
            grabbing = false
            guard let image = box.image else { return }
            points = seedPoints(aspect: Double(image.width) / Double(max(image.height, 1)))
            selected = 1
            snapshot = box
            mode = .manual
            store.feedback()
        }
    }

    /// Výchozí body: z automatické mapy, z uložené kalibrace, z nalezeného okraje, nebo kruh uprostřed.
    private func seedPoints(aspect: Double) -> [NormPoint] {
        if track.readiness == .aligned, let frame = lastFrame, let matrix = track.calibration.homography,
           let back = PlaneFit.invert(BoardVision.previewTransform(frame)),
           let seeded = CalibrationPoints.points(camera: PlaneFit.multiply(back, matrix)) {
            return seeded
        }
        if let saved = store.boardCalibration, let matrix = saved.camera, let savedAspect = saved.cameraAspect,
           abs(savedAspect - aspect) < 0.01, abs((saved.zoom ?? 1) - zoom) < 0.05,
           let seeded = saved.points ?? CalibrationPoints.points(camera: matrix) {
            return seeded
        }
        if track.rim.count > 8, let frame = lastFrame {
            let rim = track.rim.map(frame.bufferPoint)
            let center = NormPoint(x: rim.map(\.x).reduce(0, +) / Double(rim.count), y: rim.map(\.y).reduce(0, +) / Double(rim.count))
            let radius = rim.map { hypot($0.x - center.x, ($0.y - center.y) / aspect) }.reduce(0, +) / Double(rim.count)
            return CalibrationPoints.circle(center: center, radius: radius, aspect: aspect)
        }
        return CalibrationPoints.circle(center: NormPoint(x: 0.5, y: 0.5), radius: aspect >= 1 ? 0.3 / aspect : 0.3, aspect: aspect)
    }

    // MARK: Ověřit

    @ViewBuilder
    private var verifySections: some View {
        let calibration = activeCalibration(in: viewfinderSize)
        Section {
            if let calibration {
                if probes.isEmpty {
                    Label("Klepni do obrazu, třeba do triplu 20 nebo do bullu.", systemImage: "hand.tap")
                        .foregroundStyle(.secondary)
                } else {
                    let mapper = BoardMapper(calibration: calibration)
                    ForEach(Array(probes.enumerated()), id: \.offset) { index, probe in
                        let dart = mapper.dart(at: probe)
                        LabeledContent("\(index + 1). klepnutí") {
                            Text(dart.label)
                                .font(.body.monospacedDigit().weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                    }
                    Button("Smazat klepnutí", systemImage: "trash", role: .destructive) { probes = [] }
                }
            } else {
                Label("Mapa ještě nesedí. Nech kameru najít terč, nebo ho nastav ručně.", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text(usesManualMap ? "Zkouška ruční mapy" : "Zkouška automatické mapy")
        } footer: {
            Text("Když pole sedí, ulož kalibraci. Když ne, dolaď body v režimu Ručně.")
        }
    }

    // MARK: Pomocné

    private func percent(_ value: Double) -> String { "\(Int((value * 100).rounded())) %" }

    private func tint(_ value: Double) -> Color {
        value >= 0.75 ? Theme.brand : value >= 0.5 ? .orange : Color(red: 1, green: 0.36, blue: 0.33)
    }

    private var zoomOptions: [Double] {
        let limit = camera.maxZoom
        var options = [1.0, 1.5, 2, 3].filter { $0 <= limit + 0.01 }
        if !options.contains(where: { abs($0 - zoom) < 0.05 }) { options.append(zoom) }
        return options.sorted()
    }

    private func zoomLabel(_ value: Double) -> String {
        value == value.rounded() ? "\(Int(value))×" : String(format: "%.1f×", value).replacingOccurrences(of: ".", with: ",")
    }

    private var help: some View {
        NavigationStack {
            List {
                Section("Postavení telefonu") {
                    Label("Telefon dej na stativ před terč, ideálně ve výšce bullu a co nejvíc čelně.", systemImage: "iphone")
                    Label("Celý terč s čísly má být ve čtverci. Pomůže zoom v menu.", systemImage: "viewfinder")
                    Label("Terč osvětli rovnoměrně, bez ostrých stínů.", systemImage: "lightbulb")
                }
                Section("Automaticky") {
                    Label { Text("Zelené tečky jsou body na drátech, které sedí na mapě.") } icon: { Circle().fill(Theme.positive).frame(width: 10, height: 10) }
                    Label { Text("Oranžové tečky kamera našla, ale do mapy nepasují.") } icon: { Circle().fill(.orange).frame(width: 10, height: 10) }
                    Label("Nad 75 % je mapa spolehlivá.", systemImage: "gauge.with.dots.needle.67percent")
                }
                Section("Ručně") {
                    Label("Bull dej přesně do středu terče.", systemImage: "scope")
                    Label("Bod 20 | 1 patří na vnější drát doublu, kde ho kříží drát mezi 20 a 1. Stejně 6 | 10, 3 | 19 a 11 | 14.", systemImage: "smallcircle.filled.circle")
                }
                Section("Ověřit") {
                    Label("Klepni do obrazu a zkontroluj, že pole sedí. Až pak ulož.", systemImage: "hand.tap")
                }
                Section("Učení") {
                    Label("V zápase klepni na hod z kamery a oprav ho. Mapa se z oprav doučí.", systemImage: "brain")
                }
            }
            .navigationTitle("Nápověda")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Hotovo") { showHelp = false } }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var cameraLayer: some View {
        Group {
            switch camera.status {
            case .ready, .idle, .requesting:
                #if DEBUG
                if let demo = camera.demoImage {
                    GeometryReader { proxy in
                        Image(decorative: demo, scale: 1).resizable().scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .clipped()
                            .onAppear { camera.notePreviewSize(proxy.size) }
                    }
                } else {
                    CameraPreview(session: camera.session, device: camera.device, onLayout: { camera.notePreviewSize($0) }, onCaptureAngle: { camera.setCaptureRotation($0) })
                }
                #else
                CameraPreview(session: camera.session, device: camera.device, onLayout: { camera.notePreviewSize($0) }, onCaptureAngle: { camera.setCaptureRotation($0) })
                #endif
                if camera.status != .ready || grabbing {
                    ProgressView(grabbing ? "Beru snímek…" : "Zapínám kameru…").tint(.white)
                }
            case .denied:
                ContentUnavailableView {
                    Label("Kamera je vypnutá", systemImage: "camera.fill")
                } description: {
                    Text("Kalibrace potřebuje kameru. Povol ji v Nastavení.")
                } actions: {
                    Button("Otevřít Nastavení") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                }
            case .unavailable:
                ContentUnavailableView("Kamera není dostupná", systemImage: "camera.fill")
            }
        }
    }

    // MARK: Uložení

    private func save() {
        if usesManualMap { persistManual() } else { persist() }
        store.feedback()
        dismiss()
    }

    private func persist() {
        guard let frame = lastFrame, let matrix = track.calibration.sanitized().homography,
              let back = PlaneFit.invert(BoardVision.previewTransform(frame)),
              var ready = BoardCalibration.make(
                camera: PlaneFit.multiply(back, matrix),
                cameraAspect: frame.bufferAspect,
                zoom: zoom > 1.01 ? zoom : nil,
                calibratedAt: Date()
              ) else { return }
        ready.quality = track.recognition.overall
        ready.isManual = false
        store.saveBoardCalibration(ready)
        track.markSaved()
    }

    private func persistManual() {
        guard let image = snapshot?.image, let matrix = CalibrationPoints.camera(from: points),
              var ready = BoardCalibration.make(
                camera: matrix,
                cameraAspect: Double(image.width) / Double(max(image.height, 1)),
                zoom: zoom > 1.01 ? zoom : nil,
                calibratedAt: Date()
              ) else { return }
        ready.points = points
        ready.quality = CalibrationPoints.quality(points)
        ready.isManual = true
        store.saveBoardCalibration(ready)
    }
}

/// Kontrola ručních bodů před uložením.
struct ManualCheck {
    var isReady: Bool
    var isWarning: Bool
    var message: String

    init(points: [NormPoint]) {
        guard CalibrationPoints.camera(from: points) != nil else {
            isReady = false
            isWarning = false
            message = "Body netvoří terč. Zkontroluj, že 20 | 1 je nahoře a pořadí jde po směru hodin."
            return
        }
        let mismatch = CalibrationPoints.bullMismatch(points) ?? 1
        isReady = true
        if mismatch > 0.06 {
            isWarning = true
            message = "Bull nesedí s body na doublu. Zkontroluj střed i body na drátu."
        } else {
            isWarning = false
            message = "Mapa sedí. Zkontroluj dráty a ulož."
        }
    }
}

/// Zastavený snímek z kamery s přetahovacími body a lupou.
struct CalibrationPointEditor: View {
    var image: CGImage
    @Binding var points: [NormPoint]
    @Binding var selected: Int
    @State private var dragStart: NormPoint?

    private let loupeSize: CGFloat = 116
    private let loupeZoom: CGFloat = 4

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let frame = VisionFrame(
                bufferWidth: Double(image.width), bufferHeight: Double(image.height),
                previewWidth: Double(size.width), previewHeight: Double(size.height)
            )
            ZStack(alignment: .topLeading) {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size.width, height: size.height)
                    .clipped()
                if let calibration = previewCalibration(frame) {
                    BoardFitCanvas(calibration: calibration, readiness: .aligned, showsWires: true)
                }
                ForEach(points.indices, id: \.self) { index in
                    handle(index, frame: frame, size: size)
                }
                if points.indices.contains(selected) {
                    loupe(frame: frame, size: size)
                }
            }
            .coordinateSpace(name: "editor")
        }
    }

    private func previewCalibration(_ frame: VisionFrame) -> BoardCalibration? {
        guard let camera = CalibrationPoints.camera(from: points) else { return nil }
        return BoardCalibration(homography: PlaneFit.multiply(BoardVision.previewTransform(frame), camera), previewAspect: frame.previewAspect)
    }

    private func handle(_ index: Int, frame: VisionFrame, size: CGSize) -> some View {
        let shown = frame.previewPoint(points[index])
        let active = index == selected
        let color = active ? Theme.brand : Color.white
        return ZStack {
            Circle().stroke(.black.opacity(0.7), lineWidth: 4).frame(width: 18, height: 18)
            Circle().stroke(color, lineWidth: 2).frame(width: 18, height: 18)
            Circle().fill(color).frame(width: 3, height: 3)
            Text(CalibrationPoints.labels[index])
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(active ? .black : .white)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(active ? Theme.brand : .black.opacity(0.6), in: Capsule())
                .offset(y: -20)
                .fixedSize()
        }
        .frame(width: 48, height: 48)
        .contentShape(Circle())
        .position(x: shown.x * size.width, y: shown.y * size.height)
        .highPriorityGesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("editor"))
                .onChanged { value in
                    if dragStart == nil {
                        selected = index
                        dragStart = shown
                    }
                    guard let start = dragStart else { return }
                    let moved = NormPoint(
                        x: min(1, max(0, start.x + value.translation.width / size.width)),
                        y: min(1, max(0, start.y + value.translation.height / size.height))
                    )
                    points[index] = frame.bufferPoint(moved)
                }
                .onEnded { _ in dragStart = nil }
        )
        .accessibilityLabel("Bod \(CalibrationPoints.labels[index])")
    }

    /// Zvětšené okolí vybraného bodu. Leží v rohu naproti bodu, ať ho nezakrývá prst.
    private func loupe(frame: VisionFrame, size: CGSize) -> some View {
        let shown = frame.previewPoint(points[selected])
        let scale = max(size.width / CGFloat(image.width), size.height / CGFloat(image.height))
        let drawn = CGSize(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
        let origin = CGPoint(x: (size.width - drawn.width) / 2, y: (size.height - drawn.height) / 2)
        let inImage = CGPoint(x: shown.x * size.width - origin.x, y: shown.y * size.height - origin.y)
        let left = shown.x > 0.5
        // Pod tlačítky v hlavičce, v rohu naproti bodu.
        let top = shown.y > 0.5 ? loupeSize / 2 + 64 : size.height - loupeSize / 2 - 12
        let corner = CGPoint(x: left ? loupeSize / 2 + 10 : size.width - loupeSize / 2 - 10, y: top)
        return ZStack {
            Image(decorative: image, scale: 1)
                .resizable()
                .frame(width: drawn.width * loupeZoom, height: drawn.height * loupeZoom)
                .position(
                    x: loupeSize / 2 - inImage.x * loupeZoom + drawn.width * loupeZoom / 2,
                    y: loupeSize / 2 - inImage.y * loupeZoom + drawn.height * loupeZoom / 2
                )
            Path { path in
                path.move(to: CGPoint(x: loupeSize / 2, y: 8))
                path.addLine(to: CGPoint(x: loupeSize / 2, y: loupeSize / 2 - 6))
                path.move(to: CGPoint(x: loupeSize / 2, y: loupeSize / 2 + 6))
                path.addLine(to: CGPoint(x: loupeSize / 2, y: loupeSize - 8))
                path.move(to: CGPoint(x: 8, y: loupeSize / 2))
                path.addLine(to: CGPoint(x: loupeSize / 2 - 6, y: loupeSize / 2))
                path.move(to: CGPoint(x: loupeSize / 2 + 6, y: loupeSize / 2))
                path.addLine(to: CGPoint(x: loupeSize - 8, y: loupeSize / 2))
            }
            .stroke(Theme.brand, lineWidth: 1.5)
        }
        .frame(width: loupeSize, height: loupeSize)
        .clipShape(Circle())
        .overlay(Circle().stroke(.white, lineWidth: 2))
        .shadow(radius: 6)
        .position(corner)
        .allowsHitTesting(false)
    }
}

#if DEBUG
#Preview {
    NavigationStack { BoardCalibrationView() }.dartiqoPreview()
}
#endif
