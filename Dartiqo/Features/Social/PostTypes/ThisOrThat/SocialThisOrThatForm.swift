import PhotosUI
import SwiftUI

/// Texty formuláře This or That na jednom místě.
enum SocialThisOrThatFormCopy {
    static let composerTitle = "This or That"
    static let placeholder = "Co je lepší?"
    static let questionLabel = "Otázka This or That"
    static let options = "Možnosti"
    static let option = ["Možnost A", "Možnost B"]
    static let addPhoto = "Přidat fotku"
    static let removePhoto = "Odebrat fotku"
    static let preparing = "Připravuji fotku…"
    static let photoFailed = "Fotku se nepodařilo načíst."
    static let duplicate = "Obě možnosti jsou stejné."
    static let duration = "Délka"
    static let dockTitle = "This or That"
    static let icon = "rectangle.split.2x1.fill"
}

/// Formulář druhu This or That: otázka je text v kostře, pod ní dvě karty vedle sebe
/// (popisek do 80 znaků a volitelná fotka) a délka (výchozí bez konce).
/// `draft.thisOrThat` vznikne až první úpravou formuláře, prázdný composer jde zavřít bez dotazu.
struct SocialThisOrThatForm: SocialPostTypeForm {
    @Binding var draft: SocialDraft
    @Binding var action: SocialComposerAction?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var focus: Int?
    /// Vybraná položka z galerie pro každou možnost (po načtení se vynuluje).
    @State private var picked: [PhotosPickerItem?] = [nil, nil]
    /// Možnosti, jejichž fotka se právě připravuje.
    @State private var preparing: Set<Int> = []
    /// Zmenšené fotky možností pro formulář, dekódované jednou při příchodu fotky (ne v body).
    @State private var thumbnails: [UIImage?] = [nil, nil]
    @State private var photoError: String?
    /// Zvýší se při přidání nebo odebrání fotky (haptika).
    @State private var photoChanges = 0

    /// Otázka má nejvýš 300 znaků (kostra podle toho hlídá text).
    static let questionLimit = 300

    init(draft: Binding<SocialDraft>, action: Binding<SocialComposerAction?>) {
        _draft = draft
        _action = action
    }

    static let dockItems: [SocialComposerDockItem] = [
        SocialComposerDockItem(action: .thisOrThat, icon: SocialThisOrThatFormCopy.icon, title: SocialThisOrThatFormCopy.dockTitle) { $0.thisOrThat != nil }
    ]

    static func isValid(_ draft: SocialDraft) -> Bool {
        !draft.trimmedBody.isEmpty && draft.thisOrThat?.isValid == true
    }

    static func placeholder(_ draft: SocialDraft) -> String { SocialThisOrThatFormCopy.placeholder }

    static func hasContent(_ draft: SocialDraft) -> Bool { draft.thisOrThat != nil }

    /// This or That z draftu; první změna ho do draftu zapíše.
    private var value: SocialThisOrThatDraft { draft.thisOrThat ?? SocialThisOrThatDraft() }

    private func update(_ change: (inout SocialThisOrThatDraft) -> Void) {
        var new = value
        change(&new)
        draft.thisOrThat = new
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            optionsSection
            durationSection
        }
        .sensoryFeedback(.selection, trigger: photoChanges)
        .sensoryFeedback(.error, trigger: photoError) { _, new in new != nil }
        .onChange(of: picked) { _, items in
            for (index, item) in items.enumerated() {
                guard let item else { continue }
                picked[index] = nil
                Task { await load(item, into: index) }
            }
        }
        .onChange(of: action) { _, new in handle(new) }
        .onAppear { handle(action) }
        // Obnovený koncept: fotky už v draftu jsou, náhledy se dekódují jednou.
        .task { await restoreThumbnails() }
    }

    /// Poškozenou fotku z konceptu odebere s hláškou, ať kolečko netočí do nekonečna a jde vybrat jiná.
    private func restoreThumbnails() async {
        for (index, photo) in value.photos.enumerated() where index < 2 {
            guard let photo, thumbnails[index] == nil else { continue }
            if let thumbnail = await SocialThisOrThatThumbnail.make(photo) {
                thumbnails[index] = thumbnail
            } else {
                update { $0.photos[index] = nil }
                photoError = SocialThisOrThatFormCopy.photoFailed
            }
        }
    }

    /// Tlačítko This or That v doku skočí na první prázdný popisek.
    private func handle(_ action: SocialComposerAction?) {
        guard let action else { return }
        self.action = nil
        guard action == .thisOrThat else { return }
        focus = value.trimmed.firstIndex(where: \.isEmpty) ?? 0
    }

    // MARK: Možnosti

    private var optionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SocialThisOrThatFormCopy.options, icon: "rectangle.split.2x1")
            HStack(alignment: .top, spacing: 10) {
                optionCard(0)
                optionCard(1)
            }
            if let hint = hint {
                Label(hint, systemImage: "info.circle.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(hint == photoError ? Theme.negative : Theme.warning)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: hint)
    }

    private var hint: String? {
        if let photoError { return photoError }
        let list = value.trimmed
        if !list[0].isEmpty, list[0].lowercased() == list[1].lowercased() { return SocialThisOrThatFormCopy.duplicate }
        return nil
    }

    private func optionCard(_ index: Int) -> some View {
        let focused = focus == index
        let count = value.trimmed[index].count
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        let tint = SocialThisOrThatSide.tint(index)
        return VStack(alignment: .leading, spacing: 0) {
            photoArea(index)
            TextField(SocialThisOrThatFormCopy.option[index], text: Binding(
                get: { value.labels[index] },
                set: { text in
                    // Víceřádkové pole: Return vloží nový řádek, ten tu znamená „další“.
                    if text.contains("\n") { focus = index == 0 ? 1 : nil }
                    let clean = String(text.replacingOccurrences(of: "\n", with: "").prefix(SocialPollDraft.optionLimit))
                    guard clean != value.labels[index] else { return }
                    update { $0.labels[index] = clean }
                }
            ), axis: .vertical)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.white)
            .lineLimit(1...3)
            .focused($focus, equals: index)
            .submitLabel(index == 0 ? .next : .done)
            .padding(.horizontal, 12)
            .padding(.top, 12)
            .padding(.bottom, focused && count > SocialPollDraft.optionLimit - 20 ? 2 : 12)
            if focused && count > SocialPollDraft.optionLimit - 20 {
                Text("\(count)/\(SocialPollDraft.optionLimit)")
                    .font(.system(size: 11, weight: .bold).monospacedDigit())
                    .foregroundStyle(count >= SocialPollDraft.optionLimit ? Theme.negative : .white.opacity(0.45))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
            }
        }
        .frame(maxWidth: .infinity)
        .background(shape.fill(focused ? tint.opacity(0.10) : .white.opacity(0.05)))
        .clipShape(shape)
        .overlay { shape.strokeBorder(focused ? tint : .white.opacity(0.10), lineWidth: focused ? 1.5 : 1) }
        .contentShape(shape)
        .onTapGesture { focus = index }
        .animation(.easeOut(duration: 0.15), value: focused)
    }

    /// Fotka možnosti s ✕, kolečko při přípravě, nebo tlačítko „Přidat fotku“.
    private func photoArea(_ index: Int) -> some View {
        let tint = SocialThisOrThatSide.tint(index)
        let photo = value.photos.indices.contains(index) ? value.photos[index] : nil
        return ZStack {
            LinearGradient(colors: [tint.opacity(0.55), tint.opacity(0.2)], startPoint: .top, endPoint: .bottom)
            if preparing.contains(index) || (photo != nil && thumbnails[index] == nil) {
                ProgressView()
                    .tint(.white)
                    .accessibilityLabel(SocialThisOrThatFormCopy.preparing)
            } else if photo != nil, let image = thumbnails[index] {
                Color.clear
                    .overlay {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    }
                    .clipped()
                    .overlay(alignment: .topTrailing) {
                        Button(SocialThisOrThatFormCopy.removePhoto, systemImage: "xmark") { removePhoto(index) }
                            .labelStyle(.iconOnly)
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(.black.opacity(0.6), in: Circle())
                            .padding(6)
                    }
                    .transition(.opacity)
            } else {
                PhotosPicker(selection: $picked[index], matching: .images, photoLibrary: .shared()) {
                    VStack(spacing: 6) {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 22, weight: .semibold))
                        Text(SocialThisOrThatFormCopy.addPhoto)
                            .font(.system(size: 13, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(SocialTileStyle())
                .transition(.opacity)
            }
        }
        .frame(height: 150)
        .frame(maxWidth: .infinity)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: thumbnails[index] != nil)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: preparing)
    }

    /// Načte fotku z galerie a zmenší ji na JPEG (`SocialMediaPrep.photo`).
    private func load(_ item: PhotosPickerItem, into index: Int) async {
        photoError = nil
        preparing.insert(index)
        defer { preparing.remove(index) }
        guard let data = try? await item.loadTransferable(type: Data.self), let jpeg = await SocialMediaPrep.photo(data),
              let thumbnail = await SocialThisOrThatThumbnail.make(jpeg) else {
            photoError = SocialThisOrThatFormCopy.photoFailed
            return
        }
        thumbnails[index] = thumbnail
        update { $0.photos[index] = jpeg }
        photoChanges += 1
    }

    private func removePhoto(_ index: Int) {
        thumbnails[index] = nil
        update { $0.photos[index] = nil }
        photoChanges += 1
    }

    // MARK: Délka

    private var durationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SocialThisOrThatFormCopy.duration, icon: "clock.fill")
            SocialDurationPicker(hours: Binding(
                get: { value.hours },
                set: { hours in update { $0.hours = hours } }
            ))
        }
    }

    private func sectionTitle(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(.white.opacity(0.55))
    }
}

extension SocialThisOrThatDraft {
    /// This or That z formuláře jako hlasování pro kartu v náhledu: popisky s dočasnými id 1 a 2,
    /// bez hlasů (vzhled před hlasem). Fotky dodá karta z lokálních dat.
    var previewPoll: SocialPoll {
        let options = trimmed.enumerated().map { SocialPoll.Option(id: $0.offset + 1, label: $0.element, votes: 0) }
        let closesAt = hours.map { ISO8601DateFormatter().string(from: Date.now.addingTimeInterval(Double($0) * 3600)) }
        return SocialPoll(
            options: options, voters: 0, myVotes: [], multiple: false, anonymous: false, changeable: true,
            closesAt: closesAt, closed: false, mode: .thisOrThat
        )
    }
}

#Preview("Formulář This or That") {
    @Previewable @State var draft: SocialDraft = {
        var draft = SocialDraft(kind: .thisOrThat, body: "Steel, nebo soft?")
        draft.thisOrThat = SocialThisOrThatDraft(labels: ["Steel", "Soft tip"], photos: [nil, nil], hours: 24)
        return draft
    }()
    @Previewable @State var action: SocialComposerAction?
    ScrollView {
        VStack(alignment: .leading, spacing: 20) {
            SocialThisOrThatForm(draft: $draft, action: $action)
            if let value = draft.thisOrThat {
                SocialThisOrThatCard(postID: "preview", poll: value.previewPoll, onVote: { _ in }, localPhotos: value.photos)
            }
        }
        .padding()
    }
    .background(.black)
    .preferredColorScheme(.dark)
}
