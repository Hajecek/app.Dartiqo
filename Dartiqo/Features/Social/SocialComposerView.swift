import SwiftUI
import PhotosUI

/// Stránka pro nový příspěvek. Otevře se jako další obrazovka v Social:
/// nahoře text pod tvým jménem, pod ním dlaždice příloh a výběr Momentu nebo zápasu
/// přímo na stránce, dole velké tlačítko Přidat.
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

    /// Který výběr je na stránce rozbalený.
    private enum Browser: Equatable {
        case moments, matches
    }

    @State private var text = ""
    @State private var attachment: Attachment?
    @State private var browser: Browser?
    @State private var photoItem: PhotosPickerItem?
    @State private var loadingPhoto = false
    @State private var sending = false
    @State private var failure: String?
    @State private var posted = 0
    @State private var confirmDiscard = false
    @State private var showAllMatches = false
    /// Stejné id i při opakovaném pokusu, server pak příspěvek nezdvojí.
    @State private var postID = UUID()
    @FocusState private var focused: Bool

    private static let limit = 2000

    private var finishedMatches: [Match] {
        // Jen opravdu dohrané: opuštěný zápas 0 : 0 nemá co ukázat.
        Array(store.matches.filter { $0.finished && $0.winner != nil && $0.states.contains { $0.legs > 0 || $0.sets > 0 } }.prefix(30))
    }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var dirty: Bool { !trimmed.isEmpty || attachment != nil }

    private var canSend: Bool {
        !sending && trimmed.count <= Self.limit && (attachment != nil || !trimmed.isEmpty)
    }

    private var spring: Animation? {
        reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    authorRow
                    editor
                    if loadingPhoto {
                        loadingCard
                    }
                    if let attachment {
                        preview(attachment)
                            .id("preview")
                            .transition(reduceMotion ? .opacity : .scale(scale: 0.94, anchor: .top).combined(with: .opacity))
                    }
                    attachmentSection
                    if let browser {
                        browserView(browser)
                            .id("browser")
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    if let failure {
                        Label(failure, systemImage: "exclamationmark.triangle.fill")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.orange)
                            .transition(.opacity)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 30)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: browser) { _, open in
                guard open != nil else { return }
                withAnimation(spring) { proxy.scrollTo("browser", anchor: .top) }
            }
        }
        .safeAreaInset(edge: .bottom) { publishBar }
        .background(alignment: .top) { backdrop }
        .navigationTitle("Nový příspěvek")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Zpět", systemImage: "chevron.left") {
                    if dirty { confirmDiscard = true } else { dismiss() }
                }
            }
        }
        .toolbarColorScheme(.dark, for: .navigationBar)
        .preferredColorScheme(.dark)
        .animation(spring, value: attachment)
        .animation(spring, value: browser)
        .animation(.easeOut(duration: 0.2), value: failure)
        .onChange(of: photoItem) { _, item in
            Task { await loadPhoto(item) }
        }
        .socialConfirm(
            isPresented: $confirmDiscard,
            icon: "trash.fill",
            title: "Zahodit příspěvek?",
            message: "Rozepsaný text i vybraná příloha se ztratí.",
            confirm: "Zahodit",
            cancel: "Psát dál"
        ) { dismiss() }
        .sensoryFeedback(.selection, trigger: attachment?.kind)
        .sensoryFeedback(.selection, trigger: browser)
        .sensoryFeedback(.success, trigger: posted)
    }

    // MARK: Autor a text

    private var authorRow: some View {
        HStack(spacing: 12) {
            if let user = account.user {
                SocialAvatar(author: SocialAuthor(publicId: user.publicId ?? "", username: user.username, first: user.first, last: user.last, photo: user.photo), size: 48)
                VStack(alignment: .leading, spacing: 5) {
                    Text(user.fullName.isEmpty ? user.username : user.fullName)
                        .font(.system(size: 17, weight: .bold))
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

    private var editor: some View {
        VStack(alignment: .trailing, spacing: 8) {
            TextField(placeholder, text: $text, axis: .vertical)
                .font(.system(size: 19))
                .lineLimit(4...)
                .focused($focused)
                .tint(Theme.brand)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            counter
        }
        .padding(16)
        .background(SocialCardBackground())
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Theme.brand.opacity(focused ? 0.6 : 0), lineWidth: 1.5)
        }
        .animation(.easeOut(duration: 0.2), value: focused)
        .contentShape(Rectangle())
        .onTapGesture { focused = true }
    }

    private var placeholder: String {
        switch attachment?.kind {
        case .photo: "Napiš něco k fotce…"
        case .moment: "Co se v tom kole stalo?"
        case .match: "Jak se hrálo?"
        default: "Co je nového u terče?"
        }
    }

    /// Počet znaků s kroužkem. Číslo se ukáže až těsně před limitem.
    private var counter: some View {
        let count = trimmed.count
        let progress = min(1, Double(count) / Double(Self.limit))
        let left = Self.limit - count
        return HStack(spacing: 6) {
            if left < 200 {
                Text("\(left)")
                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                    .foregroundStyle(left < 0 ? .red : .orange)
            }
            ZStack {
                Circle().stroke(.white.opacity(0.12), lineWidth: 2.5)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(left < 0 ? .red : (left < 200 ? .orange : Theme.brand), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 20, height: 20)
        }
        .opacity(count == 0 ? 0 : 1)
        .animation(.snappy, value: progress)
        .accessibilityLabel("Zbývá \(left) znaků")
    }

    // MARK: Přílohy

    private var attachmentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Přidat k příspěvku")
                .font(.system(size: 13, weight: .bold))
                .kerning(0.8)
                .textCase(.uppercase)
                .foregroundStyle(.white.opacity(0.5))
            HStack(spacing: 10) {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    tile("Fotka", icon: "photo.on.rectangle.angled", detail: "Z galerie", active: attachment?.kind == .photo)
                }
                .simultaneousGesture(TapGesture().onEnded { browser = nil })
                Button {
                    browser = browser == .moments ? nil : .moments
                } label: {
                    tile("Moment", icon: "video.fill", detail: count(moments.moments.count, "klip", "klipy", "klipů"), active: attachment?.kind == .moment || browser == .moments)
                }
                Button {
                    browser = browser == .matches ? nil : .matches
                } label: {
                    tile("Zápas", icon: "target", detail: count(finishedMatches.count, "zápas", "zápasy", "zápasů"), active: attachment?.kind == .match || browser == .matches)
                }
            }
            .buttonStyle(SocialTileStyle())
        }
    }

    private func tile(_ title: String, icon: String, detail: String, active: Bool) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(active ? .black : Theme.brand)
                .frame(width: 48, height: 48)
                .background(active ? Theme.brand : Theme.brand.opacity(0.14), in: Circle())
            VStack(spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(SocialCardBackground())
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Theme.brand.opacity(active ? 0.8 : 0), lineWidth: 1.5)
        }
        .animation(.snappy, value: active)
    }

    private func count(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
        "\(n) " + (n == 1 ? one : (2...4).contains(n) ? few : many)
    }

    @ViewBuilder
    private func preview(_ attachment: Attachment) -> some View {
        switch attachment {
        case .photo(let data):
            if let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(alignment: .topTrailing) { removeButton }
            }
        case .moment(let id):
            if let moment = moments.moments.first(where: { $0.id == id }) {
                momentCard(moment)
                    .overlay(alignment: .topTrailing) { removeButton }
            }
        case .match(let id):
            if let match = finishedMatches.first(where: { $0.id == id }) {
                SocialMatchCardView(match: SocialMatchCard(match: match))
                    .padding(.top, 6)
                    .overlay(alignment: .topTrailing) {
                        // Křížek sedí na rohu karty, ať nepřekryje skóre.
                        removeButton.offset(x: 22, y: -16)
                    }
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
                .background(.black.opacity(0.7), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.2)))
        }
        .padding(10)
        .accessibilityLabel("Odebrat přílohu")
    }

    private var loadingCard: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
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
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: Výběr Momentu a zápasu přímo na stránce

    @ViewBuilder
    private func browserView(_ browser: Browser) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(browser == .moments ? "Tvoje Moments" : "Dohrané zápasy")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button("Zavřít", systemImage: "chevron.up") { self.browser = nil }
                    .labelStyle(.iconOnly)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 32, height: 32)
                    .background(.white.opacity(0.08), in: Circle())
            }
            switch browser {
            case .moments:
                if moments.moments.isEmpty {
                    emptyHint("Zatím nemáš žádný Moment. Vznikají samy při zápase přes kameru.")
                } else {
                    ScrollView(.horizontal) {
                        LazyHStack(spacing: 12) {
                            ForEach(moments.moments) { moment in
                                Button {
                                    attachment = .moment(moment.id)
                                    self.browser = nil
                                } label: {
                                    momentTile(moment, selected: attachment == .moment(moment.id))
                                }
                                .buttonStyle(SocialTileStyle())
                            }
                        }
                        .scrollTargetLayout()
                    }
                    .scrollTargetBehavior(.viewAligned)
                    .scrollIndicators(.hidden)
                    .contentMargins(.horizontal, 20, for: .scrollContent)
                    .padding(.horizontal, -20)
                }
            case .matches:
                if finishedMatches.isEmpty {
                    emptyHint("Zatím nemáš dohraný zápas. Po zápase ho tu najdeš.")
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(showAllMatches ? finishedMatches : Array(finishedMatches.prefix(5))) { match in
                            Button {
                                attachment = .match(match.id)
                                self.browser = nil
                            } label: {
                                matchRow(match, selected: attachment == .match(match.id))
                            }
                            .buttonStyle(SocialTileStyle())
                        }
                        if !showAllMatches && finishedMatches.count > 5 {
                            Button("Zobrazit další (\(finishedMatches.count - 5))") {
                                withAnimation(spring) { showAllMatches = true }
                            }
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.brand)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                        }
                    }
                }
            }
        }
    }

    private func momentTile(_ moment: Moment, selected: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Color.white.opacity(0.06)
                .frame(width: 170, height: 120)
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
        .frame(width: 170)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func matchRow(_ match: Match, selected: Bool) -> some View {
        let card = SocialMatchCard(match: match)
        let winner = card.players.first(where: \.winner)?.name
        return HStack(spacing: 12) {
            Image(systemName: "target")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(selected ? .black : Theme.brand)
                .frame(width: 40, height: 40)
                .background(selected ? Theme.brand : Theme.brand.opacity(0.14), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(card.title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text([card.mode, card.scoreLabel, winner.map { "vyhrál \($0)" }].compactMap { $0 }.joined(separator: " · "))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Text((match.completedAt ?? match.createdAt).formatted(.dateTime.day().month(.abbreviated)))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.45))
        }
        .padding(12)
        .background(SocialCardBackground())
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Theme.brand, lineWidth: selected ? 1.5 : 0)
        }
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

    // MARK: Odeslání

    private var publishBar: some View {
        Button {
            Task { await send() }
        } label: {
            HStack(spacing: 8) {
                if sending {
                    ProgressView().tint(.black)
                    Text(attachment?.kind == .moment ? "Nahrávám Moment…" : "Přidávám…")
                } else {
                    Image(systemName: "paperplane.fill")
                    Text("Přidat příspěvek")
                }
            }
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(canSend || sending ? .black : .white.opacity(0.4))
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(canSend || sending ? Theme.brand : .white.opacity(0.08), in: Capsule())
            .shadow(color: Theme.brand.opacity(canSend ? 0.3 : 0), radius: 16, y: 4)
        }
        .buttonStyle(SocialTileStyle())
        .disabled(!canSend)
        .animation(.snappy, value: canSend)
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background {
            LinearGradient(colors: [.black.opacity(0), .black], startPoint: .top, endPoint: .center)
                .ignoresSafeArea()
        }
    }

    private var backdrop: some View {
        ZStack(alignment: .top) {
            Color.black
            Circle()
                .fill(Theme.brand.opacity(0.14))
                .frame(width: 360, height: 280)
                .blur(radius: 100)
                .offset(y: -170)
        }
        .ignoresSafeArea()
    }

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

/// Lehké zmáčknutí dlaždice: zmenší se a ztmavne, ať je klepnutí cítit.
struct SocialTileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
