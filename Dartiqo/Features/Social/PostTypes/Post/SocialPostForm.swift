import SwiftUI
import PhotosUI

/// Formulář druhu Příspěvek: text (v kostře) a pás až 10 médií (fotky, videa, Moments).
/// Média jdou jako `media` v pořadí z pásu.
struct SocialPostForm: SocialPostTypeForm {
    @Binding var draft: SocialDraft
    /// Akce z doku, formulář ji vyřídí a vynuluje.
    @Binding var action: SocialComposerAction?
    @Binding var failure: String?

    @ObservedObject private var moments = MomentStore.shared

    /// Stálá id položek `draft.media` ve stejném pořadí (pro pás, přetahování a animace).
    @State private var ids: [UUID] = []
    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var photoPicking = false
    @State private var momentPicking = false
    /// Kolik vybraných médií se ještě načítá.
    @State private var loading = 0
    @State private var videoProblem: String?
    /// Neořezané fotky a jejich úpravy podle id v pásu (jen v téhle relaci editoru).
    @State private var photoSources: [UUID: UIImage] = [:]
    @State private var photoEdits: [UUID: SocialPhotoEdit] = [:]
    @State private var photoFormat: SocialPhotoFormat = .original
    @State private var editing: PhotoEditSession?

    /// Otevřený editor fotek: které fotky a na které začít.
    private struct PhotoEditSession: Identifiable {
        let id = UUID()
        let photos: [SocialEditablePhoto]
        let start: UUID
    }

    /// Server bere nejvýš 10 médií. Moment se počítá taky.
    static let maxMedia = 10
    /// Fotky, videa a náhledy smí mít dohromady nejvýš 35 MB (server to hlídá taky,
    /// větší tělo požadavku by navíc přerostlo limit PHP).
    static let maxTotalBytes = 35 * 1024 * 1024
    static let tooBigMessage = "Fotky a videa můžou mít dohromady nejvýš 35 MB."

    /// Kolik bajtů média zaberou v nahrávaném příspěvku (JPEG fotky, soubor videa a jeho náhled; Moment nic).
    static func mediaBytes(_ media: [SocialDraftMedia]) -> Int {
        media.reduce(0) { total, item in
            switch item {
            case .photo(let data): total + data.count
            case .video(let url, _, let poster): total + fileSize(url) + poster.count
            case .moment: total
            }
        }
    }

    private static func fileSize(_ url: URL) -> Int {
        ((try? FileManager.default.attributesOfItem(atPath: url.path)[.size]) as? NSNumber)?.intValue ?? 0
    }

    init(draft: Binding<SocialDraft>, action: Binding<SocialComposerAction?>, failure: Binding<String?>) {
        _draft = draft
        _action = action
        _failure = failure
    }

    static let dockItems: [SocialComposerDockItem] = [
        SocialComposerDockItem(action: .photo, icon: "photo.on.rectangle.angled", title: "Fotky a videa", isActive: { draft in
            draft.media.contains { if case .moment = $0 { false } else { true } }
        }, isEnabled: { $0.media.count < maxMedia }),
        SocialComposerDockItem(action: .moment, icon: "video.fill", title: "Moment") { draft in
            draft.media.contains { if case .moment = $0 { true } else { false } }
        }
    ]

    static func isValid(_ draft: SocialDraft) -> Bool {
        (!draft.trimmedBody.isEmpty || !draft.media.isEmpty) && draft.media.count <= maxMedia
            && mediaBytes(draft.media) <= maxTotalBytes
    }

    static func placeholder(_ draft: SocialDraft) -> String {
        switch draft.media.first {
        case .photo: draft.media.count > 1 ? "Napiš něco k fotkám…" : "Napiš něco k fotce…"
        case .video: "Napiš něco k videu…"
        case .moment: "Co se v tom kole stalo?"
        default: "Co je nového u terče?"
        }
    }

    static func hasContent(_ draft: SocialDraft) -> Bool { !draft.media.isEmpty }

    private var items: [SocialStripItem] {
        zip(ids, draft.media).map { SocialStripItem(id: $0, media: $1) }
    }

    private var free: Int { max(0, Self.maxMedia - draft.media.count - loading) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !draft.media.isEmpty || loading > 0 {
                SocialMediaStrip(
                    items: items,
                    loading: loading,
                    canAdd: free > 0,
                    onAdd: { photoPicking = true },
                    onRemove: remove,
                    onMove: move,
                    onEdit: { openEditor(at: $0) }
                )
                Text("\(draft.media.count) z \(Self.maxMedia) · přetažením změníš pořadí")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.4))
            }
        }
        .onChange(of: action) { _, new in handle(new) }
        .onAppear {
            syncIDs()
            handle(action)
        }
        .onChange(of: draft.media.count) { _, _ in syncIDs() }
        .photosPicker(
            isPresented: $photoPicking,
            selection: $pickerItems,
            maxSelectionCount: max(1, free),
            selectionBehavior: .ordered,
            matching: .any(of: [.images, .videos])
        )
        .onChange(of: pickerItems) { _, picked in
            guard !picked.isEmpty else { return }
            pickerItems = []
            Task { await load(picked) }
        }
        .fullScreenCover(item: $editing) { session in
            SocialPhotoEditor(
                photos: session.photos,
                format: photoFormat,
                selection: session.start,
                onDone: { photos, format, rendered in
                    applyEdits(photos, format: format, rendered: rendered)
                    editing = nil
                },
                onCancel: { editing = nil }
            )
        }
        .sheet(isPresented: $momentPicking) {
            SocialComposerPickerSheet(title: "Tvoje Moments", onClose: { momentPicking = false }) {
                momentList
            }
        }
        .alert(videoProblem ?? "", isPresented: Binding(get: { videoProblem != nil }, set: { if !$0 { videoProblem = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }

    private func handle(_ action: SocialComposerAction?) {
        guard let action else { return }
        switch action {
        case .photo:
            self.action = nil
            if free > 0 { photoPicking = true }
        case .moment:
            self.action = nil
            momentPicking = true
        default:
            // Společné akce (zmínka, tag, místo…) vyřizuje kostra.
            break
        }
    }

    // MARK: Pás médií

    /// Id doplní nebo zahodí, když se média změnila zvenku (např. při novém draftu).
    private func syncIDs() {
        if ids.count != draft.media.count {
            ids = draft.media.map { _ in UUID() }
        }
    }

    /// Přidá médium na konec pásu. Vrátí false, když by se nevešlo (počet nebo 35 MB dohromady).
    @discardableResult
    private func append(_ media: SocialDraftMedia) -> Bool {
        guard draft.media.count < Self.maxMedia, Self.mediaBytes(draft.media + [media]) <= Self.maxTotalBytes else {
            SocialMediaPrep.deleteFiles([media])
            return false
        }
        ids.append(UUID())
        draft.media.append(media)
        return true
    }

    private func remove(_ id: UUID) {
        guard let index = ids.firstIndex(of: id), index < draft.media.count else { return }
        let removed = draft.media[index]
        ids.remove(at: index)
        draft.media.remove(at: index)
        photoSources[id] = nil
        photoEdits[id] = nil
        SocialMediaPrep.deleteFiles([removed])
    }

    private func move(_ id: UUID, before target: UUID) {
        guard let from = ids.firstIndex(of: id), let to = ids.firstIndex(of: target), from != to,
              ids.count == draft.media.count else { return }
        // Při přesunu doprava se položka dá za cíl, doleva před něj.
        let destination = to > from ? to + 1 : to
        ids.move(fromOffsets: IndexSet(integer: from), toOffset: destination)
        draft.media.move(fromOffsets: IndexSet(integer: from), toOffset: destination)
    }

    /// Načte vybrané fotky a videa v pořadí výběru.
    private func load(_ picked: [PhotosPickerItem]) async {
        let accepted = Array(picked.prefix(free))
        guard !accepted.isEmpty else { return }
        loading += accepted.count
        var problems: [String] = []
        var added: [UUID] = []
        for item in accepted {
            defer { loading -= 1 }
            if item.supportedContentTypes.contains(where: { $0.conforms(to: .movie) }) {
                guard let movie = try? await item.loadTransferable(type: SocialPickedMovie.self) else {
                    problems.append("Video se nepodařilo načíst.")
                    continue
                }
                do {
                    if !append(try await SocialMediaPrep.video(movie.url)) {
                        problems.append(Self.tooBigMessage)
                    }
                } catch .tooLong {
                    problems.append("Video může mít nejvýš 60 sekund.")
                } catch .tooBig {
                    problems.append("Video je moc velké (max. 30 MB).")
                } catch {
                    problems.append("Video se nepodařilo připravit.")
                }
            } else {
                guard let data = try? await item.loadTransferable(type: Data.self), let jpeg = await SocialMediaPrep.photo(data),
                      let source = UIImage(data: jpeg) else {
                    problems.append("Fotku se nepodařilo načíst.")
                    continue
                }
                // Hned v aktuálním formátu (vycentrovaný výřez); editor se otevře po načtení všech.
                let ratio = photoFormat.ratio(for: firstPhotoSize ?? source.size)
                let cropped = SocialPhotoGeometry.render(source, edit: SocialPhotoGeometry.clamped(SocialPhotoEdit(), image: source.size, ratio: ratio), ratio: ratio) ?? jpeg
                if append(.photo(cropped)), let id = ids.last {
                    photoSources[id] = source
                    added.append(id)
                } else {
                    problems.append(Self.tooBigMessage)
                }
            }
        }
        if let first = problems.first {
            videoProblem = first
        } else {
            failure = nil
            if let start = added.first { openEditor(at: start) }
        }
    }

    // MARK: Úprava fotek

    /// Rozměr první fotky příspěvku (z něj bere poměr formát Originál).
    private var firstPhotoSize: CGSize? {
        for (id, media) in zip(ids, draft.media) {
            if case .photo(let data) = media { return (photoSources[id] ?? UIImage(data: data))?.size }
        }
        return nil
    }

    /// Otevře editor se všemi fotkami příspěvku (formát je společný), na fotce `id`.
    private func openEditor(at id: UUID) {
        var photos: [SocialEditablePhoto] = []
        for (itemID, media) in zip(ids, draft.media) {
            guard case .photo(let data) = media else { continue }
            // Koncept obnovený z úložiště zdroj nemá: upravuje se už oříznutá fotka.
            if photoSources[itemID] == nil { photoSources[itemID] = UIImage(data: data) }
            guard let source = photoSources[itemID] else { continue }
            photos.append(SocialEditablePhoto(id: itemID, source: source, edit: photoEdits[itemID] ?? SocialPhotoEdit()))
        }
        guard photos.contains(where: { $0.id == id }) else { return }
        editing = PhotoEditSession(photos: photos, start: id)
    }

    /// Nahradí fotky v pásu upravenými výřezy.
    private func applyEdits(_ photos: [SocialEditablePhoto], format: SocialPhotoFormat, rendered: [UUID: Data]) {
        photoFormat = format
        for photo in photos {
            photoEdits[photo.id] = photo.edit
            guard let data = rendered[photo.id], let index = ids.firstIndex(of: photo.id), index < draft.media.count else { continue }
            draft.media[index] = .photo(data)
        }
    }

    // MARK: Výběr Momentu

    @ViewBuilder
    private var momentList: some View {
        if moments.moments.isEmpty {
            SocialComposerEmptyHint(text: "Zatím nemáš žádný Moment. Vznikají samy při zápase přes kameru.")
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 14) {
                ForEach(moments.moments) { moment in
                    Button {
                        toggle(moment)
                    } label: {
                        momentTile(moment, selected: isSelected(moment))
                    }
                    .buttonStyle(SocialTileStyle())
                }
            }
        }
    }

    /// Klepnutí Moment přidá (a zavře výběr), u vybraného ho odebere.
    private func toggle(_ moment: Moment) {
        if let index = draft.media.firstIndex(of: .moment(moment.id)) {
            remove(ids[index])
        } else if draft.media.count < Self.maxMedia {
            append(.moment(moment.id))
            momentPicking = false
        }
    }

    private func isSelected(_ moment: Moment) -> Bool {
        draft.media.contains { if case .moment(let id) = $0 { id == moment.id } else { false } }
    }

    private func momentTile(_ moment: Moment, selected: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Color.white.opacity(0.06)
                .frame(height: 120)
                .frame(maxWidth: .infinity)
                .overlay {
                    if let image = moments.thumbnail(moment) {
                        Image(uiImage: image).resizable().scaledToFill()
                    }
                }
                .overlay(alignment: .topLeading) { MomentBadge(kind: moment.kind).padding(8) }
                .overlay(alignment: .bottomLeading) {
                    Text("\(moment.credited)")
                        .font(.system(size: 20, weight: .black))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.6), radius: 4)
                        .padding(8)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Theme.brand, lineWidth: selected ? 3 : 0)
                }
            Text(moment.matchTitle)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)
            Text(moment.createdAt.formatted(date: .abbreviated, time: .shortened))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
