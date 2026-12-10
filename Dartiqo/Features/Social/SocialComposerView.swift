import SwiftUI
import PhotosUI

/// Nový příspěvek: text, fotka, Moment ze zápasu nebo karta dohraného zápasu.
struct SocialComposerView: View {
    var onPosted: (SocialPost) -> Void

    @EnvironmentObject private var store: AppStore
    @ObservedObject private var moments = MomentStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var kind: SocialPostKind = .text
    @State private var text = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var photo: Data?
    @State private var momentID: UUID?
    @State private var matchID: UUID?
    @State private var sending = false
    @State private var failure: String?
    /// Stejné id i při opakovaném pokusu, server pak příspěvek nezdvojí.
    @State private var postID = UUID()
    @FocusState private var focused: Bool

    private var finishedMatches: [Match] {
        // Jen opravdu dohrané: opuštěný zápas 0 : 0 nemá co ukázat.
        Array(store.matches.filter { $0.finished && $0.winner != nil && $0.states.contains { $0.legs > 0 || $0.sets > 0 } }.prefix(30))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Picker("Druh příspěvku", selection: $kind) {
                        ForEach(SocialPostKind.allCases) { item in
                            Label(item.title, systemImage: item.symbol).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    TextField(placeholder, text: $text, axis: .vertical)
                        .lineLimit(3...12)
                        .font(.system(size: 17))
                        .focused($focused)
                        .padding(14)
                        .background(SocialCardBackground())
                    HStack {
                        Spacer()
                        Text("\(text.count) / 2000")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(text.count > 2000 ? .red : .white.opacity(0.4))
                    }
                    .padding(.top, -12)

                    attachment

                    if let failure {
                        Label(failure, systemImage: "exclamationmark.triangle.fill")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.orange)
                    }
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Nový příspěvek")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zrušit", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if sending {
                        ProgressView()
                    } else {
                        Button("Přidat", systemImage: "paperplane.fill") { Task { await send() } }
                            .tint(Theme.brand)
                            .disabled(!canSend)
                    }
                }
            }
            .onChange(of: photoItem) { _, item in
                Task { await loadPhoto(item) }
            }
            .onAppear {
                momentID = momentID ?? moments.moments.first?.id
                matchID = matchID ?? finishedMatches.first?.id
                focused = kind == .text
            }
            .interactiveDismissDisabled(sending)
        }
        .preferredColorScheme(.dark)
    }

    private var placeholder: String {
        switch kind {
        case .text: "Co je nového u terče?"
        case .photo: "Popis k fotce (nepovinný)"
        case .moment: "Napiš něco k Momentu (nepovinné)"
        case .match: "Jak se hrálo? (nepovinné)"
        }
    }

    private var canSend: Bool {
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard body.count <= 2000 else { return false }
        switch kind {
        case .text: return !body.isEmpty
        case .photo: return photo != nil
        case .moment: return momentID != nil
        case .match: return matchID != nil
        }
    }

    @ViewBuilder
    private var attachment: some View {
        switch kind {
        case .text:
            EmptyView()
        case .photo:
            PhotosPicker(selection: $photoItem, matching: .images) {
                ZStack {
                    if let photo, let image = UIImage(data: photo) {
                        Image(uiImage: image).resizable().scaledToFill()
                            .frame(maxWidth: .infinity, minHeight: 220, maxHeight: 360)
                            .clipped()
                    } else {
                        VStack(spacing: 10) {
                            Image(systemName: "photo.badge.plus").font(.system(size: 34, weight: .semibold))
                            Text("Vybrat fotku").font(.system(size: 15, weight: .semibold))
                        }
                        .foregroundStyle(Theme.brand)
                        .frame(maxWidth: .infinity, minHeight: 200)
                    }
                }
                .background(SocialCardBackground())
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .accessibilityLabel(photo == nil ? "Vybrat fotku" : "Změnit fotku")
        case .moment:
            if moments.moments.isEmpty {
                emptyHint("Zatím nemáš žádný Moment. Vznikají samy při zápase přes kameru.")
            } else {
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 10) {
                        ForEach(moments.moments) { moment in
                            momentChoice(moment)
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
        case .match:
            if finishedMatches.isEmpty {
                emptyHint("Zatím nemáš dohraný zápas.")
            } else {
                VStack(spacing: 8) {
                    ForEach(finishedMatches) { match in
                        matchChoice(match)
                    }
                }
            }
        }
    }

    private func momentChoice(_ moment: Moment) -> some View {
        let selected = momentID == moment.id
        return Button {
            momentID = moment.id
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Color.white.opacity(0.06)
                    .frame(width: 150, height: 100)
                    .overlay {
                        if let image = moments.thumbnail(moment) {
                            Image(uiImage: image).resizable().scaledToFill()
                        }
                    }
                    .overlay(alignment: .topLeading) { MomentBadge(kind: moment.kind).padding(6) }
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(selected ? Theme.brand : .clear, lineWidth: 3)
                    }
                Text(moment.matchTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1)
                    .frame(width: 150, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func matchChoice(_ match: Match) -> some View {
        let selected = matchID == match.id
        let card = SocialMatchCard(match: match)
        return Button {
            matchID = match.id
        } label: {
            HStack(spacing: 12) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(selected ? Theme.brand : .white.opacity(0.3))
                VStack(alignment: .leading, spacing: 2) {
                    Text(card.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text("\(card.mode) · \(card.scoreLabel) · \((match.completedAt ?? match.createdAt).formatted(date: .abbreviated, time: .omitted))")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.5))
                }
                Spacer()
            }
            .padding(12)
            .background(SocialCardBackground())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func emptyHint(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(.white.opacity(0.55))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(SocialCardBackground())
    }

    /// Fotka zmenšená na nejvýše 2048 px a jako JPEG, ať nahrání netrvá.
    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item, let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else { return }
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, 2048 / max(longest, 1))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        photo = resized.jpegData(compressionQuality: 0.85)
    }

    private func send() async {
        guard canSend, let api = SocialAPI() else {
            failure = "Přihlas se k účtu Dartiqo."
            return
        }
        sending = true
        failure = nil
        defer { sending = false }
        var draft = SocialDraft(kind: kind, body: text.trimmingCharacters(in: .whitespacesAndNewlines))
        do {
            switch kind {
            case .text:
                break
            case .photo:
                draft.photo = photo
            case .moment:
                guard let moment = moments.moments.first(where: { $0.id == momentID }) else { return }
                try await uploadMoment(moment)
                draft.momentID = moment.id
            case .match:
                guard let match = finishedMatches.first(where: { $0.id == matchID }) else { return }
                draft.match = SocialMatchCard(match: match)
            }
            let post = try await api.create(id: postID, draft: draft)
            onPosted(post)
            dismiss()
        } catch {
            failure = error.localizedDescription
        }
    }

    /// Server sdílí jen Moment, který má u sebe. Když tam ještě není, pošle se teď.
    private func uploadMoment(_ moment: Moment) async throws {
        let account = DartiqoAccount.shared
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
