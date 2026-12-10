import SwiftUI
import PhotosUI

/// Nový příspěvek. Píše se rovnou pod svou fotkou, přílohy (fotka, Moment, zápas)
/// se přidávají z lišty nad klávesnicí a ukážou se hned jako náhled, který jde odebrat nebo vyměnit.
struct SocialComposerView: View {
    var onPosted: (SocialPost) -> Void

    @EnvironmentObject private var store: AppStore
    @ObservedObject private var account = DartiqoAccount.shared
    @ObservedObject private var moments = MomentStore.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Jedna příloha příspěvku. Bez přílohy je příspěvek textový.
    enum Attachment: Equatable {
        case photo(Data)
        case moment(UUID)
        case match(UUID)

        var kind: SocialPostKind {
            switch self {
            case .photo: .photo
            case .moment: .moment
            case .match: .match
            }
        }
    }

    private enum Picker: String, Identifiable {
        case moment, match
        var id: String { rawValue }
    }

    @State private var text = ""
    @State private var attachment: Attachment?
    @State private var photoItem: PhotosPickerItem?
    @State private var picker: Picker?
    @State private var loadingPhoto = false
    @State private var sending = false
    @State private var failure: String?
    @State private var posted = 0
    /// Stejné id i při opakovaném pokusu, server pak příspěvek nezdvojí.
    @State private var postID = UUID()
    @FocusState private var focused: Bool

    private static let limit = 2000

    private var finishedMatches: [Match] {
        // Jen opravdu dohrané: opuštěný zápas 0 : 0 nemá co ukázat.
        Array(store.matches.filter { $0.finished && $0.winner != nil && $0.states.contains { $0.legs > 0 || $0.sets > 0 } }.prefix(30))
    }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var canSend: Bool {
        !sending && trimmed.count <= Self.limit && (attachment != nil || !trimmed.isEmpty)
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    authorRow
                    TextField(placeholder, text: $text, axis: .vertical)
                        .font(.system(size: 20, weight: .regular))
                        .lineLimit(2...)
                        .focused($focused)
                        .tint(Theme.brand)
                        .foregroundStyle(.white)
                    if loadingPhoto {
                        placeholderCard
                    }
                    if let attachment {
                        preview(attachment)
                            .transition(reduceMotion ? .opacity : .scale(scale: 0.92, anchor: .bottom).combined(with: .opacity))
                    }
                    if let failure {
                        Label(failure, systemImage: "exclamationmark.triangle.fill")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.orange)
                            .transition(.opacity)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .contentShape(Rectangle())
            .onTapGesture { focused = true }
        }
        .safeAreaInset(edge: .bottom) { toolbar }
        .background(alignment: .top) { backdrop }
        .preferredColorScheme(.dark)
        .animation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86), value: attachment)
        .animation(.easeOut(duration: 0.2), value: failure)
        .onChange(of: photoItem) { _, item in
            Task { await loadPhoto(item) }
        }
        .onAppear { focused = true }
        .sheet(item: $picker) { kind in
            pickerSheet(kind)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(.ultraThinMaterial)
        }
        .sensoryFeedback(.selection, trigger: attachment?.kind)
        .sensoryFeedback(.success, trigger: posted)
        .interactiveDismissDisabled(sending || !trimmed.isEmpty || attachment != nil)
    }

    // MARK: Horní lišta

    private var topBar: some View {
        HStack {
            Button("Zrušit", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .glassEffect(.regular.interactive(), in: .circle)
            Spacer()
            Text("Nový příspěvek")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
            Spacer()
            Button {
                Task { await send() }
            } label: {
                HStack(spacing: 6) {
                    if sending {
                        ProgressView().tint(.black).controlSize(.small)
                    } else {
                        Image(systemName: "paperplane.fill")
                    }
                    Text("Přidat")
                }
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(canSend || sending ? .black : .white.opacity(0.4))
                .padding(.horizontal, 16)
                .frame(height: 40)
                .background(canSend || sending ? Theme.brand : .white.opacity(0.1), in: Capsule())
            }
            .disabled(!canSend)
            .animation(.snappy, value: canSend)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 6)
    }

    private var authorRow: some View {
        HStack(spacing: 12) {
            if let user = account.user {
                SocialAvatar(author: SocialAuthor(publicId: user.publicId ?? "", username: user.username, first: user.first, last: user.last, photo: user.photo), size: 44)
                VStack(alignment: .leading, spacing: 4) {
                    Text(user.fullName.isEmpty ? user.username : user.fullName)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                    Label("Uvidí všichni hráči", systemImage: "globe.europe.africa.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.brand)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Theme.brand.opacity(0.14), in: Capsule())
                }
            }
            Spacer()
        }
    }

    private var placeholder: String {
        switch attachment?.kind {
        case .photo: "Napiš něco k fotce…"
        case .moment: "Co se v tom kole stalo?"
        case .match: "Jak se hrálo?"
        default: "Co je nového u terče?"
        }
    }

    // MARK: Náhledy příloh

    @ViewBuilder
    private func preview(_ attachment: Attachment) -> some View {
        switch attachment {
        case .photo(let data):
            if let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(alignment: .topTrailing) { removeButton }
                    .overlay(alignment: .bottomLeading) {
                        PhotosPicker(selection: $photoItem, matching: .images) {
                            chip("Vyměnit", icon: "arrow.triangle.2.circlepath")
                        }
                        .padding(10)
                    }
            }
        case .moment(let id):
            if let moment = moments.moments.first(where: { $0.id == id }) {
                momentCard(moment)
                    .overlay(alignment: .topTrailing) { removeButton }
                    .overlay(alignment: .bottomTrailing) {
                        Button { picker = .moment } label: { chip("Vyměnit", icon: "arrow.triangle.2.circlepath") }
                            .padding(10)
                    }
            }
        case .match(let id):
            if let match = finishedMatches.first(where: { $0.id == id }) {
                SocialMatchCardView(match: SocialMatchCard(match: match))
                    .overlay(alignment: .topTrailing) {
                        // Křížek sedí na rohu karty, ať nepřekryje skóre.
                        removeButton.offset(x: 22, y: -22)
                    }
                    .padding(.top, 6)
                    .onTapGesture { picker = .match }
            }
        }
    }

    private var removeButton: some View {
        Button {
            attachment = nil
            photoItem = nil
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(.black.opacity(0.65), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.2)))
        }
        .padding(10)
        .accessibilityLabel("Odebrat přílohu")
    }

    private func chip(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.black.opacity(0.6), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.15)))
    }

    private var placeholderCard: some View {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(.white.opacity(0.06))
            .frame(height: 220)
            .overlay { ProgressView().tint(.white) }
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

    // MARK: Lišta s přílohami

    private var toolbar: some View {
        HStack(spacing: 10) {
            PhotosPicker(selection: $photoItem, matching: .images) {
                toolLabel("Fotka", icon: "photo.on.rectangle.angled", active: attachment?.kind == .photo)
            }
            Button { picker = .moment } label: {
                toolLabel("Moment", icon: "video.fill", active: attachment?.kind == .moment)
            }
            Button { picker = .match } label: {
                toolLabel("Zápas", icon: "target", active: attachment?.kind == .match)
            }
            Spacer(minLength: 0)
            counter
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(alignment: .top) {
            Rectangle().fill(.white.opacity(0.08)).frame(height: 1)
        }
        .background(.black.opacity(0.85))
    }

    private func toolLabel(_ title: String, icon: String, active: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 13, weight: .bold))
        .foregroundStyle(active ? .black : .white)
        .padding(.horizontal, 12)
        .frame(height: 38)
        .background {
            if active {
                Capsule().fill(Theme.brand)
            }
        }
        .glassEffect(active ? .identity : .regular.interactive(), in: .capsule)
        .contentShape(Capsule())
        .animation(.snappy, value: active)
    }

    /// Kroužek se zbývajícími znaky. Ukáže číslo až těsně před limitem.
    private var counter: some View {
        let count = trimmed.count
        let progress = min(1, Double(count) / Double(Self.limit))
        let left = Self.limit - count
        return ZStack {
            Circle().stroke(.white.opacity(0.12), lineWidth: 3)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(left < 0 ? .red : (left < 100 ? .orange : Theme.brand), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if left < 100 {
                Text("\(left)")
                    .font(.system(size: 10, weight: .bold).monospacedDigit())
                    .foregroundStyle(left < 0 ? .red : .orange)
            }
        }
        .frame(width: 30, height: 30)
        .opacity(count == 0 ? 0 : 1)
        .animation(.snappy, value: progress)
        .accessibilityLabel("Zbývá \(left) znaků")
    }

    private var backdrop: some View {
        ZStack(alignment: .top) {
            Color.black
            Circle()
                .fill(Theme.brand.opacity(0.12))
                .frame(width: 340, height: 260)
                .blur(radius: 90)
                .offset(y: -150)
        }
        .ignoresSafeArea()
    }

    // MARK: Výběr Momentu a zápasu

    @ViewBuilder
    private func pickerSheet(_ kind: Picker) -> some View {
        NavigationStack {
            ScrollView {
                switch kind {
                case .moment:
                    if moments.moments.isEmpty {
                        ContentUnavailableView("Zatím žádný Moment", systemImage: "video.slash", description: Text("Moments vznikají samy při zápase přes kameru."))
                            .padding(.top, 30)
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            ForEach(moments.moments) { moment in
                                Button {
                                    attachment = .moment(moment.id)
                                    picker = nil
                                } label: {
                                    momentTile(moment, selected: attachment == .moment(moment.id))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(16)
                    }
                case .match:
                    if finishedMatches.isEmpty {
                        ContentUnavailableView("Zatím žádný dohraný zápas", systemImage: "target", description: Text("Po zápase ho tu najdeš a můžeš ho sdílet."))
                            .padding(.top, 30)
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(finishedMatches) { match in
                                Button {
                                    attachment = .match(match.id)
                                    picker = nil
                                } label: {
                                    SocialMatchCardView(match: SocialMatchCard(match: match))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .strokeBorder(Theme.brand, lineWidth: attachment == .match(match.id) ? 2 : 0)
                                        }
                                        .overlay(alignment: .bottomTrailing) {
                                            Text((match.completedAt ?? match.createdAt).formatted(date: .abbreviated, time: .shortened))
                                                .font(.system(size: 11, weight: .medium))
                                                .foregroundStyle(.white.opacity(0.4))
                                                .padding(10)
                                        }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle(kind == .moment ? "Vyber Moment" : "Vyber zápas")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }

    private func momentTile(_ moment: Moment, selected: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Color.white.opacity(0.06)
                .aspectRatio(4 / 3, contentMode: .fit)
                .overlay {
                    if let image = moments.thumbnail(moment) {
                        Image(uiImage: image).resizable().scaledToFill()
                    }
                }
                .overlay(alignment: .topLeading) { MomentBadge(kind: moment.kind).padding(6) }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Theme.brand, lineWidth: selected ? 3 : 0)
                }
            Text(moment.matchTitle)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))
                .lineLimit(1)
            Text(moment.createdAt.formatted(date: .abbreviated, time: .shortened))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Odeslání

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
            attachment = .photo(jpeg)
        }
    }

    private func send() async {
        guard canSend, let api = SocialAPI() else {
            failure = "Přihlas se k účtu Dartiqo."
            return
        }
        focused = false
        sending = true
        failure = nil
        defer { sending = false }
        var draft = SocialDraft(kind: attachment?.kind ?? .text, body: trimmed)
        do {
            switch attachment {
            case nil:
                break
            case .photo(let data):
                draft.photo = data
            case .moment(let id):
                guard let moment = moments.moments.first(where: { $0.id == id }) else { return }
                try await uploadMoment(moment)
                draft.momentID = moment.id
            case .match(let id):
                guard let match = finishedMatches.first(where: { $0.id == id }) else { return }
                draft.match = SocialMatchCard(match: match)
            }
            let post = try await api.create(id: postID, draft: draft)
            posted += 1
            onPosted(post)
            dismiss()
        } catch {
            failure = error.localizedDescription
        }
    }

    /// Server sdílí jen Moment, který má u sebe. Když tam ještě není, pošle se teď.
    private func uploadMoment(_ moment: Moment) async throws {
        guard let api = account.api else { throw APIError.unauthorized("Přihlas se k účtu Dartiqo.") }
        if let accountID = account.user?.id, let owner = store.profile?.accountID, owner != accountID {
            throw APIError.server("Moment patří jinému účtu, než ke kterému jsi přihlášený.")
        }
        let remote = try await api.moments().first { $0.uuid == moment.id }
        if remote == nil {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            try await api.saveMoment(id: moment.id, body: try encoder.encode(moment))
        }
        if remote?.hasVideo != true {
            try await api.uploadMomentMedia(id: moment.id, video: moments.videoURL(moment), thumbnail: moments.thumbnailURL(moment))
        }
    }
}
