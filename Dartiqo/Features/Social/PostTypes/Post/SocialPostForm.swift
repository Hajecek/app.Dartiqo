import SwiftUI
import PhotosUI

/// Formulář druhu Příspěvek: text (v kostře) a jedna fotka nebo Moment.
/// Příloha jde jako `media`. Task 10 nahradí jednu fotku pásem více médií.
struct SocialPostForm: SocialPostTypeForm {
    @Binding var draft: SocialDraft
    /// Akce z doku, formulář ji vyřídí a vynuluje.
    @Binding var action: SocialComposerAction?
    @Binding var failure: String?

    @ObservedObject private var moments = MomentStore.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var photoItem: PhotosPickerItem?
    @State private var photoPicking = false
    @State private var momentPicking = false
    @State private var loadingPhoto = false

    init(draft: Binding<SocialDraft>, action: Binding<SocialComposerAction?>, failure: Binding<String?>) {
        _draft = draft
        _action = action
        _failure = failure
    }

    static let dockItems: [SocialComposerDockItem] = [
        SocialComposerDockItem(action: .photo, icon: "photo.on.rectangle.angled", title: "Fotka") { draft in
            draft.media.contains { if case .photo = $0 { true } else { false } }
        },
        SocialComposerDockItem(action: .moment, icon: "video.fill", title: "Moment") { draft in
            draft.media.contains { if case .moment = $0 { true } else { false } }
        }
    ]

    static func isValid(_ draft: SocialDraft) -> Bool {
        !draft.trimmedBody.isEmpty || !draft.media.isEmpty
    }

    static func placeholder(_ draft: SocialDraft) -> String {
        switch draft.media.first {
        case .photo: "Napiš něco k fotce…"
        case .moment: "Co se v tom kole stalo?"
        default: "Co je nového u terče?"
        }
    }

    static func hasContent(_ draft: SocialDraft) -> Bool { !draft.media.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if loadingPhoto {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(.white.opacity(0.06))
                    .frame(height: 220)
                    .overlay { ProgressView().tint(.white) }
            }
            if let item = draft.media.first {
                preview(item)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.94, anchor: .top).combined(with: .opacity))
            }
        }
        .onChange(of: action) { _, new in handle(new) }
        .onAppear { handle(action) }
        .photosPicker(isPresented: $photoPicking, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, item in
            Task { await loadPhoto(item) }
        }
        .sheet(isPresented: $momentPicking) {
            SocialComposerPickerSheet(title: "Tvoje Moments", onClose: { momentPicking = false }) {
                momentList
            }
        }
    }

    private func handle(_ action: SocialComposerAction?) {
        guard let action else { return }
        self.action = nil
        switch action {
        case .photo: photoPicking = true
        case .moment: momentPicking = true
        case .match, .poll: break
        }
    }

    // MARK: Náhled přílohy

    @ViewBuilder
    private func preview(_ item: SocialDraftMedia) -> some View {
        switch item {
        case .photo(let data):
            if let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(alignment: .topTrailing) { SocialComposerRemoveButton(action: remove) }
            }
        case .moment(let id):
            if let moment = moments.moments.first(where: { $0.id == id }) {
                momentCard(moment)
                    .overlay(alignment: .topTrailing) { SocialComposerRemoveButton(action: remove) }
            }
        case .video:
            // Video přidá až pás médií v Tasku 10.
            EmptyView()
        }
    }

    private func remove() {
        draft.media = []
        photoItem = nil
    }

    private func momentCard(_ moment: Moment) -> some View {
        Color.white.opacity(0.05)
            .aspectRatio(16 / 10, contentMode: .fit)
            .overlay {
                if let image = moments.thumbnail(moment) {
                    Image(uiImage: image).resizable().scaledToFill()
                }
            }
            .overlay {
                LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .center, endPoint: .bottom)
            }
            .overlay(alignment: .topLeading) { MomentBadge(kind: moment.kind, large: true).padding(12) }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(moment.darts.joined(separator: " · "))
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                    Text(moment.matchTitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(1)
                }
                .foregroundStyle(.white)
                .padding(12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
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
                        photoItem = nil
                        draft.media = [.moment(moment.id)]
                        momentPicking = false
                    } label: {
                        momentTile(moment, selected: isSelected(moment))
                    }
                    .buttonStyle(SocialTileStyle())
                }
            }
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

    // MARK: Fotka

    /// Fotka zmenšená na nejvýše 2048 px a jako JPEG, ať nahrání netrvá.
    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        loadingPhoto = true
        defer { loadingPhoto = false }
        guard let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else {
            failure = "Fotku se nepodařilo načíst."
            return
        }
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, 2048 / max(longest, 1))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        if let jpeg = resized.jpegData(compressionQuality: 0.85) {
            failure = nil
            draft.media = [.photo(jpeg)]
        }
    }
}
