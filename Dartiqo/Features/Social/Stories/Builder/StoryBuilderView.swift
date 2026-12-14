import PhotosUI
import SwiftUI

/// Tvorba Story: pozadí (přechod, fotka, video), vrstvy a sdílení do řady.
struct StoryBuilderView: View {
    var stories: SocialStoriesModel

    @State private var model = StoryBuilderModel()
    @State private var pickerItem: PhotosPickerItem?
    @State private var showCamera = false
    /// Panel „Pozadí“ (styl, paleta, animace, galerie).
    @State private var showBackground = false
    /// Nabídka nálepek.
    @State private var showStickers = false
    /// Počet přidaných nálepek: spouští haptiku (sheet nabídky se v tu chvíli zavírá, tam by nezazněla).
    @State private var stickersAdded = 0
    @State private var confirmClose = false
    @State private var sharing = false
    /// Rámeček „Sdílet“ v okně: odtud vyrazí vlna po sdílení.
    @State private var shareFrame = CGRect.zero
    @State private var audienceLoaded = false
    /// Posun a přiblížení fotky v běžícím gestu; po zrušení gesta se samo vynuluje.
    @GestureState private var photoPan = PhotoPan()
    /// Poslední hodnoty gesta pro uložení v `onEnded`.
    @State private var lastPan = PhotoPan()
    /// Posun, zvětšení a otočení vrstvy v běžícím gestu; po puštění nebo zrušení se samo vynuluje.
    @GestureState private var layerPan = LayerPan()
    /// Poslední hodnoty gesta vrstvy pro uložení v `onEnded`.
    @State private var lastLayerPan = LayerPan()
    /// Střed koše v souřadnicích builderu.
    @State private var trashCenter: CGPoint = .zero
    /// Měřítko plátna pro editor textu.
    @State private var canvasK: CGFloat = 1
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(stories: SocialStoriesModel) {
        self.stories = stories
    }

    var body: some View {
        Group {
            // Zákaz zveřejňování: místo tvorby story celá stránka s omezením.
            if let block = SafetyCenter.shared.activePublishBlock {
                SafetyPublishBlockedScreen(block: block, subject: "story", newSubject: "novou story") { dismiss() }
                    .transition(.opacity)
            } else {
                builder
            }
        }
        .animation(.snappy, value: SafetyCenter.shared.activePublishBlock)
        .task { await SafetyCenter.shared.refreshPublishBlock() }
    }

    private var builder: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            canvas
            StoryScrims()
                .opacity(layerPan.active || model.editingID != nil ? 0 : 1)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: layerPan.active)
            if let editingID = model.editingID {
                // `k` z plátna: editor sám se klávesnici přizpůsobí, plátno ne.
                StoryTextEditor(model: model, id: editingID, k: canvasK)
                    .transition(.opacity)
            } else {
                // Během gesta vrstvy lišty zmizí, aby nepřekážely.
                chrome
                    .opacity(layerPan.active ? 0 : 1)
                    .allowsHitTesting(!layerPan.active)
                    .accessibilityHidden(layerPan.active)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: layerPan.active)
                trash
            }
        }
        .coordinateSpace(.named(Self.space))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: model.editingID)
        .onChange(of: layerPan.active) { _, active in
            guard !active else { return }
            // Konec i zrušení gesta: výběr se zruší, jinak by zůstalo vypnuté gesto fotky.
            lastLayerPan = LayerPan()
            if let id = model.selectedID, id != model.editingID { model.selectedID = nil }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: stickersAdded)
        .preferredColorScheme(.dark)
        .statusBarHidden()
        .task { await loadDefaultAudience() }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            pickerItem = nil
            Task { await load(item) }
        }
        .sheet(isPresented: $showBackground) {
            StoryBackgroundPicker(model: model, pickerItem: $pickerItem)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                // Plátno nad panelem se neztmaví, aby byla změna pozadí hned vidět.
                .presentationBackgroundInteraction(.enabled(upThrough: .medium))
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $showStickers) {
            StoryStickerTray(model: model, onAdded: { stickersAdded += 1 }) { showStickers = false }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color(white: 0.06))
                .preferredColorScheme(.dark)
        }
        .fullScreenCover(isPresented: $showCamera) {
            StoryCameraPicker { picked in
                switch picked {
                case .photo(let image):
                    Task {
                        model.importing = true
                        let smaller = await StoryMediaPrep.downsampled(image)
                        model.importing = false
                        if !model.discarded { model.setPhoto(smaller) }
                    }
                case .video(let url): Task { await model.setVideo(url) }
                case .failed: model.problem = "Video se nepodařilo připravit."
                }
            }
            .ignoresSafeArea()
        }
        .socialConfirm(
            isPresented: $confirmClose,
            icon: "trash",
            title: "Zahodit Story?",
            message: "Rozdělaná Story se neuloží.",
            confirm: "Zahodit"
        ) {
            model.discard()
            dismiss()
        }
    }

    /// Lišty builderu; při úpravě textu je nahradí editor.
    private var chrome: some View {
        VStack(spacing: 0) {
            topBar
            if let problem = model.problem {
                problemBanner(problem)
            }
            Spacer()
            if let blocked = uploadBlock {
                Text(blocked)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.black.opacity(0.55), in: Capsule())
                    .padding(.horizontal, 16)
                    .padding(.bottom, 10)
            }
            if photoGestureEnabled, !photoPan.active {
                photoTools
                    .padding(.bottom, 10)
                    .transition(.opacity)
            }
            bottomBar
        }
    }

    // MARK: - Úprava fotky

    /// Vyplnit / Celá fotka / Otočit o 90°. Posun, přiblížení a otočení prsty jdou vždy.
    private var photoTools: some View {
        let fills: Bool = {
            guard case .photo(let image, let framing) = model.background else { return true }
            return framing.fills(imageSize: image.size)
        }()
        return HStack(spacing: 4) {
            photoTool("Vyplnit", icon: "arrow.up.left.and.arrow.down.right", selected: fills) {
                reframe { $0.filled(imageSize: $1) }
            }
            photoTool("Celá fotka", icon: "arrow.down.right.and.arrow.up.left", selected: !fills) {
                reframe { $0.fitted(imageSize: $1) }
            }
            photoTool("Otočit", icon: "rotate.right", selected: false) {
                reframe { $0.rotatedQuarter(imageSize: $1) }
            }
        }
        .padding(4)
        .background(.black.opacity(0.5), in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.12)))
        .sensoryFeedback(.selection, trigger: fills)
    }

    private func photoTool(_ title: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(selected ? .black : .white)
                .padding(.horizontal, 12)
                .frame(minHeight: 36)
                .background(selected ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.clear), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func reframe(_ change: (StoryPhotoFraming, CGSize) -> StoryPhotoFraming) {
        guard case .photo(let image, let framing) = model.background else { return }
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.38, dampingFraction: 0.85)) {
            model.setFraming(change(framing, image.size))
        }
    }

    // MARK: - Plátno

    private var canvas: some View {
        GeometryReader { proxy in
            let geometry = StoryCanvasGeometry(container: proxy.size)
            ZStack {
                StoryCanvas(background: .local(displayedBackground(k: geometry.k)), layers: [])
                ZStack {
                    // Upravovaná vrstva se schová, místo ní je pole editoru.
                    ForEach(model.layers.sorted { $0.z < $1.z }.filter { $0.id != model.editingID }) { layer in
                        let shown = liveLayer(layer, canvas: geometry.frame.size)
                        StoryLayerView(layer: shown, k: geometry.k, onTap: layerTap(layer))
                            // Gesto před umístěním, aby chytalo jen vrstvu, ne celé plátno.
                            .gesture(layerGesture(layer.id, canvas: geometry.frame.size))
                            .storyPlacement(shown, in: geometry)
                    }
                    centerGuides(liveSnap(canvas: geometry.frame.size))
                    safeZoneGuides(k: geometry.k)
                }
                .frame(width: geometry.frame.width, height: geometry.frame.height)
                .clipped()
                .position(x: geometry.frame.midX, y: geometry.frame.midY)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
            .contentShape(Rectangle())
            .gesture(photoGesture(k: geometry.k), isEnabled: photoGestureEnabled)
            .sensoryFeedback(.impact(weight: .light), trigger: liveSnap(canvas: geometry.frame.size)) { old, new in
                (new.x && !old.x) || (new.y && !old.y)
            }
            // `k` stejné geometrie, ve které leží vrstvy (celá obrazovka).
            .onChange(of: geometry.k, initial: true) { _, k in canvasK = k }
        }
        // Plátno vyplní celou obrazovku jako v přehrávači; lišty zůstávají v safe area.
        // Klávesnice plátno nezmenší, jinak by se pozadí a vrstvy při psaní posunuly.
        // Posun vrstvy se dělí velikostí plátna a koš i prst se měří v `space`,
        // takže záporný počátek plátna (přečnívá do stran) gesta neovlivní.
        .ignoresSafeArea()
    }

    /// Klepnutí na hotový text ho otevře k úpravě, na nálepku přepne variantu (vrstvy leží nad gestem fotky, takže ho dostanou dřív).
    /// Obsluha je u každé vrstvy, jinak by vrstva nechytala dotyky ani pro gesta.
    private func layerTap(_ layer: SocialStoryLayer) -> (() -> Void)? {
        { model.tapLayer(layer.id) }
    }

    // MARK: - Gesta vrstev

    private static let space = "storyBuilder"

    /// Vrstva na plátně: během gesta s živou úpravou, do modelu se uloží až po puštění.
    private func liveLayer(_ layer: SocialStoryLayer, canvas: CGSize) -> SocialStoryLayer {
        guard layerPan.id == layer.id else { return layer }
        return layerPan.applied(to: layer, canvas: canvas).layer
    }

    /// Přitažení ke středu u právě tažené vrstvy.
    private func liveSnap(canvas: CGSize) -> CenterSnap {
        guard let id = layerPan.id, let layer = model.layers.first(where: { $0.id == id }) else { return CenterSnap() }
        return layerPan.applied(to: layer, canvas: canvas).snap
    }

    private var overTrash: Bool {
        guard layerPan.active, let location = layerPan.location else { return false }
        return StoryLayerTransform.isOverTrash(location, trashCenter: trashCenter)
    }

    /// Posun, zvětšení a otočení vrstvy najednou z jednoho stavu, vždy od stavu na začátku gesta.
    private func layerGesture(_ id: String, canvas: CGSize) -> some Gesture {
        SimultaneousGesture(
            DragGesture(coordinateSpace: .named(Self.space)),
            SimultaneousGesture(MagnifyGesture(), RotateGesture())
        )
        .updating($layerPan) { value, state, _ in
            state = state.merged(value, id: id)
        }
        .onChanged { value in
            if lastLayerPan.id != id {
                // Začátek gesta: vrstva nahoru a vybraná (vypne gesto fotky).
                model.selectedID = id
                model.bringToFront(id)
            }
            lastLayerPan = lastLayerPan.merged(value, id: id)
        }
        .onEnded { value in
            let pan = lastLayerPan.merged(value, id: id)
            lastLayerPan = LayerPan()
            if let location = pan.location, StoryLayerTransform.isOverTrash(location, trashCenter: trashCenter) {
                model.remove(id)
                return
            }
            guard let layer = model.layers.first(where: { $0.id == id }) else { return }
            let moved = pan.applied(to: layer, canvas: canvas).layer
            model.transform(id) {
                $0.x = moved.x
                $0.y = moved.y
                $0.scale = moved.scale
                $0.rotation = moved.rotation
            }
        }
    }

    /// Svislé a vodorovné vodítko středu plátna při přitažení.
    @ViewBuilder private func centerGuides(_ snap: CenterSnap) -> some View {
        if snap.x {
            Rectangle()
                .fill(.white.opacity(0.6))
                .frame(width: 1)
                .allowsHitTesting(false)
        }
        if snap.y {
            Rectangle()
                .fill(.white.opacity(0.6))
                .frame(height: 1)
                .allowsHitTesting(false)
        }
    }

    /// Během tažení vrstvy jemně ukáže okraje části plátna, kterou vidí i nejužší iPhone:
    /// co je za nimi, může být na jiném telefonu oříznuté. Na nejužším telefonu leží na okraji obrazovky.
    private func safeZoneGuides(k: CGFloat) -> some View {
        let zone = StoryCanvasGeometry.safeZone
        return ZStack(alignment: .topLeading) {
            ForEach([zone.minX, zone.maxX], id: \.self) { x in
                Rectangle()
                    .fill(.white.opacity(0.35))
                    .frame(width: 1)
                    .frame(maxHeight: .infinity)
                    .offset(x: x * k - 0.5)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .opacity(layerPan.active ? 1 : 0)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: layerPan.active)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Koš dole uprostřed, viditelný jen během gesta vrstvy.
    private var trash: some View {
        let over = overTrash
        return VStack {
            Spacer()
            Image(systemName: "trash")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .onGeometryChange(for: CGPoint.self) { proxy in
                    let frame = proxy.frame(in: .named(Self.space))
                    return CGPoint(x: frame.midX, y: frame.midY)
                } action: { trashCenter = $0 }
                .background(over ? AnyShapeStyle(Theme.negative) : AnyShapeStyle(.black.opacity(0.5)), in: Circle())
                .overlay(Circle().strokeBorder(.white, lineWidth: 1.5))
                .scaleEffect(over ? 1.2 : 1)
                .padding(.bottom, 32)
        }
        .frame(maxWidth: .infinity)
        .opacity(layerPan.active ? 1 : 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.15), value: over)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: layerPan.active)
        .sensoryFeedback(.impact(weight: .medium), trigger: over) { old, new in new && !old }
    }

    private var photoGestureEnabled: Bool {
        guard model.selectedID == nil, case .photo = model.background else { return false }
        return true
    }

    /// Pozadí na plátně: během gesta s živým umístěním, uloží se až po puštění.
    private func displayedBackground(k: CGFloat) -> StoryLocalBackground {
        guard photoPan.active, case .photo(let image, let framing) = model.background else { return model.background }
        return .photo(image, photoPan.framing(from: framing, k: k, imageSize: image.size))
    }

    /// Jeden prst posouvá fotku, dva ji přibližují a otáčejí; vše se počítá najednou z jednoho stavu.
    private func photoGesture(k: CGFloat) -> some Gesture {
        SimultaneousGesture(DragGesture(minimumDistance: 0), SimultaneousGesture(MagnifyGesture(), RotateGesture()))
            .updating($photoPan) { value, state, _ in
                state = state.merged(value)
            }
            .onChanged { value in
                lastPan = photoPan.merged(value)
            }
            .onEnded { value in
                let pan = lastPan.merged(value)
                lastPan = PhotoPan()
                guard case .photo(let image, let framing) = model.background else { return }
                model.setFraming(pan.framing(from: framing, k: k, imageSize: image.size))
            }
    }

    // MARK: - Horní lišta

    private var topBar: some View {
        HStack(spacing: 10) {
            Button {
                if model.hasContent {
                    confirmClose = true
                } else {
                    model.discard()
                    dismiss()
                }
            } label: {
                circleIcon("xmark")
            }
            .disabled(sharing)
            .accessibilityLabel("Zavřít")
            Spacer()
            Button {
                model.addText()
            } label: {
                Text("Aa")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.black.opacity(0.4), in: Circle())
            }
            .disabled(sharing || model.layers.count >= StoryBuilderModel.maxLayers)
            .accessibilityLabel("Přidat text")
            Button {
                showStickers = true
            } label: {
                circleIcon("face.smiling")
            }
            .disabled(sharing)
            .accessibilityLabel("Přidat nálepku")
            Menu {
                Picker("Kdo uvidí", selection: audienceBinding) {
                    Text("Všichni").tag(SocialAudience.everyone)
                    Text("Přátelé").tag(SocialAudience.friends)
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: model.audience == .everyone ? "globe" : "person.2.fill")
                    Text(model.audience == .everyone ? "Všichni" : "Přátelé")
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(.black.opacity(0.4), in: Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var audienceBinding: Binding<SocialAudience> {
        Binding(
            get: { model.audience == .me ? .friends : model.audience },
            set: { model.chooseAudience($0) }
        )
    }

    private func problemBanner(_ text: String) -> some View {
        Button {
            model.problem = nil
        } label: {
            Text(text)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Theme.negative, in: Capsule())
        }
        .padding(.top, 10)
        .accessibilityHint("Klepnutím skryješ")
    }

    // MARK: - Spodní lišta

    private var bottomBar: some View {
        HStack(spacing: 12) {
            Button {
                showBackground = true
            } label: {
                HStack(spacing: 8) {
                    // Náhled v poměru 9:16 (shader počítá s plátnem), kruh z něj vykrojí střed.
                    StoryBackgroundDesignView(design: model.design, k: 24 / StoryCanvasGeometry.size.width, animated: false)
                        .frame(width: 24, height: 24 * StoryCanvasGeometry.size.height / StoryCanvasGeometry.size.width)
                        .frame(width: 24, height: 24)
                        .clipShape(Circle())
                        .overlay(Circle().strokeBorder(.white, lineWidth: 1.5))
                    Text("Pozadí")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .padding(.leading, 10)
                .padding(.trailing, 14)
                .frame(height: 44)
                .background(.black.opacity(0.4), in: Capsule())
            }
            .accessibilityLabel("Pozadí")
            PhotosPicker(selection: $pickerItem, matching: .any(of: [.images, .videos]), photoLibrary: .shared()) {
                circleIcon("photo.on.rectangle")
            }
            .accessibilityLabel("Galerie")
            if StoryCameraPicker.isAvailable {
                Button {
                    showCamera = true
                } label: {
                    circleIcon("camera.fill")
                }
                .accessibilityLabel("Kamera")
            }
            Spacer()
            shareButton
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    @ViewBuilder private var shareButton: some View {
        if model.preparing || model.importing || sharing {
            ProgressView()
                .tint(.white)
                .frame(width: 96, height: 44)
        } else {
            Button {
                Task { await share() }
            } label: {
                Text("Sdílet")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 22)
                    .frame(height: 44)
                    .background(Theme.brand, in: Capsule())
            }
            .disabled(!model.canShare || uploadBlock != nil)
            .opacity(uploadBlock == nil ? 1 : 0.4)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { shareFrame = $0 }
        }
    }

    private func circleIcon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .background(.black.opacity(0.4), in: Circle())
    }

    // MARK: - Akce

    /// Sdílení jde jen bez čekajícího nahrávání (běžícího i neúspěšného).
    private var uploadBlock: String? {
        switch stories.upload {
        case .sending: "Počkej, až se nahraje předchozí Story."
        case .failed: "Předchozí Story se nenahrála. Zkus ji znovu nebo ji zahoď v řadě."
        case nil: nil
        }
    }

    private func share() async {
        guard model.canShare, uploadBlock == nil, !sharing else { return }
        sharing = true
        defer { sharing = false }
        let draft = await model.makeDraft()
        // Builder se mezitím zavřel: nic neposílat (video už je smazané).
        guard !model.discarded else { return }
        guard let draft else {
            model.problem = "Story se nepodařilo připravit."
            return
        }
        guard stories.upload == nil else { return }
        model.markShared()
        stories.share(draft)
        // Stejná vlna jako po přidání příspěvku: přikryje builder, ten pod ní hned zmizí.
        if shareFrame != .zero { SocialSentWave.play(from: shareFrame, kind: .story) }
        dismiss()
    }

    /// Přenos z galerie: během něj točí kolečko místo „Sdílet“. Video, které dorazí po sdílení
    /// nebo zavření, `setVideo` rovnou smaže.
    private func load(_ item: PhotosPickerItem) async {
        model.problem = nil
        model.importing = true
        if item.supportedContentTypes.contains(where: { $0.conforms(to: .movie) }) {
            let movie = try? await item.loadTransferable(type: SocialPickedMovie.self)
            model.importing = false
            guard let movie else {
                if !model.discarded { model.problem = "Video se nepodařilo načíst." }
                return
            }
            await model.setVideo(movie.url)
        } else {
            let data = try? await item.loadTransferable(type: Data.self)
            let image = if let data { await StoryMediaPrep.downsampledPhoto(data) } else { UIImage?.none }
            model.importing = false
            guard let image else {
                if !model.discarded { model.problem = "Fotku se nepodařilo načíst." }
                return
            }
            guard !model.discarded else { return }
            model.setPhoto(image)
        }
    }

    /// Výchozí publikum z nastavení soukromí (jako v composeru). Do té doby, a když se nenačte,
    /// zůstává bezpečné „Přátelé“.
    private func loadDefaultAudience() async {
        guard !audienceLoaded else { return }
        audienceLoaded = true
        await model.loadDefaultAudience {
            guard let api = SocialAPI() else { throw APIError.unauthorized("Přihlas se k účtu Dartiqo.") }
            return try await api.privacySettings().audience
        }
    }
}

/// Posun (body obrazovky), přiblížení a otočení fotky v jednom gestu.
private struct PhotoPan: Equatable {
    typealias Value = SimultaneousGesture<DragGesture, SimultaneousGesture<MagnifyGesture, RotateGesture>>.Value

    var translation: CGSize = .zero
    var magnification: Double = 1
    var rotation: Double = 0
    var active = false

    /// Doplní hodnoty z gesta; chybějící část (prst už pustil) si nechá poslední hodnotu.
    func merged(_ value: Value) -> PhotoPan {
        PhotoPan(
            translation: value.first?.translation ?? translation,
            magnification: value.second?.first.map { Double($0.magnification) } ?? magnification,
            rotation: value.second?.second.map { $0.rotation.degrees } ?? rotation,
            active: true
        )
    }

    func framing(from start: StoryPhotoFraming, k: CGFloat, imageSize: CGSize) -> StoryPhotoFraming {
        .gestured(from: start, translation: translation, magnification: magnification, rotation: rotation, k: k, imageSize: imageSize)
    }
}

/// Posun (body obrazovky), zvětšení a otočení vrstvy v jednom gestu.
private struct LayerPan: Equatable {
    typealias Value = SimultaneousGesture<DragGesture, SimultaneousGesture<MagnifyGesture, RotateGesture>>.Value

    var id: String?
    var translation: CGSize = .zero
    /// Poloha prstu v souřadnicích builderu (pro koš).
    var location: CGPoint?
    var magnification: Double = 1
    var rotation: Double = 0

    var active: Bool { id != nil }

    /// Doplní hodnoty z gesta; chybějící část (prst už pustil) si nechá poslední hodnotu.
    /// Gesto jiné vrstvy začíná od nuly.
    func merged(_ value: Value, id: String) -> LayerPan {
        let base = self.id == id ? self : LayerPan()
        return LayerPan(
            id: id,
            translation: value.first?.translation ?? base.translation,
            location: value.first?.location ?? base.location,
            magnification: value.second?.first.map { Double($0.magnification) } ?? base.magnification,
            rotation: value.second?.second.map { $0.rotation.radians } ?? base.rotation
        )
    }

    /// Vrstva po gestu, počítaná od jejího stavu na začátku gesta.
    func applied(to layer: SocialStoryLayer, canvas: CGSize) -> (layer: SocialStoryLayer, snap: CenterSnap) {
        let moved = StoryLayerTransform.moved(x: layer.x, y: layer.y, by: translation, canvas: canvas)
        var result = layer
        result.x = moved.x
        result.y = moved.y
        result.scale = StoryLayerTransform.scaled(layer.scale, by: magnification)
        result.rotation = StoryLayerTransform.rotated(layer.rotation, by: rotation)
        return (result, CenterSnap(x: moved.snapX, y: moved.snapY))
    }
}

/// Vrstva přitažená na svislý (`x`) nebo vodorovný (`y`) střed plátna.
private struct CenterSnap: Equatable {
    var x = false
    var y = false
}

#Preview {
    StoryBuilderView(stories: SocialStoriesModel(authors: []))
}
