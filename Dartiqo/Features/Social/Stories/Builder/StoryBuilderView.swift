import PhotosUI
import SwiftUI

/// Tvorba Story: pozadí (přechod, fotka, video), vrstvy a sdílení do řady.
struct StoryBuilderView: View {
    var stories: SocialStoriesModel

    @State private var model = StoryBuilderModel()
    @State private var pickerItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var confirmClose = false
    @State private var sharing = false
    @State private var audienceTouched = false
    @State private var audienceLoaded = false
    /// Posun a přiblížení fotky v běžícím gestu; po zrušení gesta se samo vynuluje.
    @GestureState private var photoPan = PhotoPan()
    /// Poslední hodnoty gesta pro uložení v `onEnded`.
    @State private var lastPan = PhotoPan()
    /// Měřítko plátna pro editor textu.
    @State private var canvasK: CGFloat = 1
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(stories: SocialStoriesModel) {
        self.stories = stories
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            canvas
            if let editingID = model.editingID {
                // `k` z plátna: editor sám se klávesnici přizpůsobí, plátno ne.
                StoryTextEditor(model: model, id: editingID, k: canvasK)
                    .transition(.opacity)
            } else {
                chrome
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: model.editingID)
        .preferredColorScheme(.dark)
        .statusBarHidden()
        .task { await loadDefaultAudience() }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            pickerItem = nil
            Task { await load(item) }
        }
        .fullScreenCover(isPresented: $showCamera) {
            StoryCameraPicker { picked in
                switch picked {
                case .photo(let image): model.setPhoto(image)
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
            bottomBar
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
                        StoryLayerView(layer: layer, k: geometry.k, onTap: layerTap(layer))
                            .storyPlacement(layer, in: geometry)
                    }
                }
                .frame(width: geometry.frame.width, height: geometry.frame.height)
                .clipped()
                .position(x: geometry.frame.midX, y: geometry.frame.midY)
            }
            .contentShape(Rectangle())
            .gesture(photoGesture(k: geometry.k), isEnabled: photoGestureEnabled)
        }
        // Klávesnice plátno nezmenší, jinak by se pozadí a vrstvy při psaní posunuly.
        .ignoresSafeArea(.keyboard)
        .onGeometryChange(for: CGFloat.self) { StoryCanvasGeometry(container: $0.size).k } action: { canvasK = $0 }
    }

    /// Klepnutí na hotový text ho otevře k úpravě (vrstvy leží nad gestem fotky, takže ho dostanou dřív).
    private func layerTap(_ layer: SocialStoryLayer) -> (() -> Void)? {
        guard case .text = layer.content else { return nil }
        return { model.beginEditing(layer.id) }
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

    /// Jeden prst posouvá fotku, dva ji přibližují; obojí se počítá najednou z jednoho stavu.
    private func photoGesture(k: CGFloat) -> some Gesture {
        SimultaneousGesture(DragGesture(minimumDistance: 0), MagnifyGesture())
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
            set: {
                audienceTouched = true
                model.audience = $0
            }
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
        VStack(spacing: 14) {
            gradientStrip
            HStack(spacing: 12) {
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
        }
        .padding(.bottom, 12)
    }

    private var gradientStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(StoryBuilderModel.gradientKeys, id: \.self) { key in
                    let selected = model.background == .gradient(key)
                    Button {
                        if reduceMotion {
                            model.setGradient(key)
                        } else {
                            withAnimation(.easeInOut(duration: 0.2)) { model.setGradient(key) }
                        }
                    } label: {
                        Circle()
                            .fill(LinearGradient(colors: Theme.storyGradients[key] ?? [.black], startPoint: .top, endPoint: .bottom))
                            .frame(width: 36, height: 36)
                            .overlay(Circle().strokeBorder(.white, lineWidth: selected ? 3 : 1.5))
                    }
                    .accessibilityLabel("Přechod \(key)")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
        .sensoryFeedback(.selection, trigger: model.background) { old, new in
            if case .gradient = new { return old != new }
            return false
        }
    }

    @ViewBuilder private var shareButton: some View {
        if model.preparing || sharing {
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
        dismiss()
    }

    private func load(_ item: PhotosPickerItem) async {
        model.problem = nil
        if item.supportedContentTypes.contains(where: { $0.conforms(to: .movie) }) {
            guard let movie = try? await item.loadTransferable(type: SocialPickedMovie.self) else {
                model.problem = "Video se nepodařilo načíst."
                return
            }
            await model.setVideo(movie.url)
        } else {
            guard let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else {
                model.problem = "Fotku se nepodařilo načíst."
                return
            }
            model.setPhoto(image)
        }
    }

    /// Výchozí publikum z nastavení soukromí (jako v composeru); `.me` je u Stories `.friends`.
    private func loadDefaultAudience() async {
        guard !audienceLoaded, !audienceTouched else { return }
        audienceLoaded = true
        guard let api = SocialAPI(), let settings = try? await api.privacySettings(), !audienceTouched else { return }
        model.audience = settings.audience == .me ? .friends : settings.audience
    }
}

/// Posun (body obrazovky) a přiblížení fotky v jednom gestu.
private struct PhotoPan: Equatable {
    var translation: CGSize = .zero
    var magnification: Double = 1
    var active = false

    /// Doplní hodnoty z gesta; chybějící polovina (prst už pustil) si nechá poslední hodnotu.
    func merged(_ value: SimultaneousGesture<DragGesture, MagnifyGesture>.Value) -> PhotoPan {
        PhotoPan(
            translation: value.first?.translation ?? translation,
            magnification: value.second.map { Double($0.magnification) } ?? magnification,
            active: true
        )
    }

    func framing(from start: StoryPhotoFraming, k: CGFloat, imageSize: CGSize) -> StoryPhotoFraming {
        .gestured(from: start, translation: translation, magnification: magnification, k: k, imageSize: imageSize)
    }
}

#Preview {
    StoryBuilderView(stories: SocialStoriesModel(authors: []))
}
